%OCDM with FMCW-TDM ISAC Simulation
% This code simulates an ISAC system using OCDM modulation combined with FMCW-TDM
% Block type FMCW

clear; close; clc;

% --- Simulation parameters ---
M_list      = [4, 16]; 
SNR_dB      = 0:2:30;  
num_frames  = 10000;    

% 1. DATA PARAMETERS
N           = 512;     % OCDM Data block size
cp_len      = 128;     % Data CP length (N/4 genelde)

% 2. FMCW (SENSING) PARAMETERS [YENİ]
FMCWLength  = 256;     % FMCW Chirp uzunluğu (N'den bağımsız, örneğin daha kısa)
CPFMCWLen   = 64;      % FMCW CP uzunluğu (Data CP'den bağımsız)

Bandwidth   = 20e6;    
ZC_ROOT     = 25;      

%% Channel Parameters                  
PathDelays        = [0, 200, 500, 1200]*(1e-9); 
PathPowerProfiles = [0, -4, -8, -12];           
DopplerShift      = 0;                          

% Kanal tap sayısını hesapla
channel_taps = ceil(max(PathDelays) * Bandwidth) + 1; 

rng(22); 
rayleigh_chan = comm.RayleighChannel(...
    'SampleRate', Bandwidth, ...
    'PathDelays', PathDelays, ...
    'AveragePathGains', PathPowerProfiles, ...
    'MaximumDopplerShift', DopplerShift, ...
    'PathGainsOutputPort', true); 

%% --- 1. FMCW Waveform Generation (Size: FMCWLength) ---
% Artık N yerine FMCWLength kullanıyoruz.
radar_idx = 1; 

pilot_fresnel = zeros(FMCWLength, 1);
% Enerji ölçeklemesi: Zaman alanında genlik ~1 olsun diye sqrt(Len)
pilot_fresnel(radar_idx) = sqrt(FMCWLength); 

% IDFnT (FMCWLength boyutunda çalışacak)
fmcw_pilot_time = idfnt(pilot_fresnel, FMCWLength);

% Kanal Kestirimi için Referans (Frekans alanında, Boyut: FMCWLength)
fmcw_pilot_freq_ref = fft(fmcw_pilot_time);

BER_results = zeros(length(M_list), length(SNR_dB));

%% Generate Zadoff-Chu Preamble (Size: N - Sync için)
zc_sequence = generate_zadoff_chu(N, ZC_ROOT);

% Main simulation loop
for mod_idx = 1:length(M_list)
    M = M_list(mod_idx);
    k = log2(M);
    fprintf('Simulating M-%d QAM with FMCW Len: %d...\n', M, FMCWLength);
    
    for snr_idx = 1:length(SNR_dB)
        bit_errors = 0;
        total_bits = 0;
        
        for frame = 1:num_frames
            try
                reset(rayleigh_chan);

                %% --- TRANSMITTER (Flexible TDM Architecture) ---
                % 1. Data Generation (Size: N)
                data_bits = randi([0 1], N*k, 1);
                data_symbols = bi2de(reshape(data_bits, k, [])', 'left-msb');
                mod_syms = qammod(data_symbols, M, 'UnitAveragePower', true);
                
                % 2. OCDM Modulation (Size: N)
                ocdm_data_time = idfnt(mod_syms, N);
                
                % 3. Frame Construction
                % Yapı: | Preamble(N) | CP_FMCW | FMCW_Body | CP_Data | Data_Body |
                
                % FMCW Block (Yeni değişkenlerle)
                fmcw_cp_block = [fmcw_pilot_time(end-CPFMCWLen+1:end); fmcw_pilot_time];
                
                % Data Block (Eski değişkenlerle)
                data_cp_block = [ocdm_data_time(end-cp_len+1:end); ocdm_data_time];
                
                % Total Frame
                tx_signal = [zc_sequence; fmcw_cp_block; data_cp_block];
                
                %% --- CHANNEL ---
                [tx_signal_faded, path_gains] = rayleigh_chan(tx_signal);

                % Debug için kanal (gerçek değer)
                h_channel = zeros(channel_taps + 50, 1); 
                delay_indices = round(PathDelays * Bandwidth) + 1;
                h_channel(delay_indices) = path_gains(1, :).'; 
                
                % Add Noise
                sig_power  = mean(abs(tx_signal_faded).^2);
                SNR_linear = 10^(SNR_dB(snr_idx)/10);
                noise_sigma = sqrt(sig_power/SNR_linear/2);
                rx_signal = tx_signal_faded + noise_sigma * (randn(size(tx_signal_faded)) + 1j*randn(size(tx_signal_faded)));
                
                %% --- RECEIVER ---
                
                % 1. SYNCHRONIZATION (via Zadoff-Chu)
                [acor, lag] = xcorr(rx_signal, zc_sequence);
                [~, I] = max(abs(acor));
                start_idx = lag(I) + 1;
                
                % Boundary Check (Updated for new lengths)
                frame_total_len = length(zc_sequence) + length(fmcw_cp_block) + length(data_cp_block);
                if start_idx < 1 || (start_idx + frame_total_len - length(zc_sequence)) > length(rx_signal)
                    continue; 
                end
                
                % 2. FRAME EXTRACTION (Flexible Indices)
                % ZC bitişi
                idx_ptr = start_idx + length(zc_sequence);
                
                % A) FMCW Extraction
                fmcw_start = idx_ptr; 
                % CP atla, Body al (Length: FMCWLength)
                rx_fmcw_chunk = rx_signal(fmcw_start + CPFMCWLen : fmcw_start + CPFMCWLen + FMCWLength - 1);
                
                % Pointer'ı ilerlet (Tüm FMCW bloğu kadar)
                idx_ptr = idx_ptr + length(fmcw_cp_block);
                
                % B) Data Extraction
                data_start = idx_ptr;
                % CP atla, Body al (Length: N)
                rx_data_chunk = rx_signal(data_start + cp_len : data_start + cp_len + N - 1);
                
                % 3. CHANNEL ESTIMATION (Size: FMCWLength -> Convert to N)
                rx_fmcw_freq = fft(rx_fmcw_chunk); % Size: FMCWLength
                
                % LS Estimation (FMCW grid üzerinde)
                H_est_fmcw_grid = rx_fmcw_freq ./ fmcw_pilot_freq_ref;
                
                % [KRITİK ADIM]: Boyut Dönüşümü (FMCWLength -> N)
                % Kanalı zaman alanına (Impulse Response) çevir
                h_imp = ifft(H_est_fmcw_grid); 
                
                % Zaman alanında "N" boyutuna oturt (Zero Padding veya Truncation)
                h_imp_data_grid = zeros(N, 1);
                
                % Mevcut tap'leri kopyala (Kanal boyunu aşmamaya dikkat et)
                copy_len = min([length(h_imp), N, channel_taps+10]); 
                h_imp_data_grid(1:copy_len) = h_imp(1:copy_len);
                
                % Tekrar Frekans alanına geç (Artık N boyutunda!)
                H_est_final = fft(h_imp_data_grid);
                
                % 4. EQUALIZATION (MMSE on Data Block)
                ocdm_est_time = fde_mmse(rx_data_chunk, H_est_final, N, SNR_linear);
            
                % 5. DEMODULATION (IDFnT Size: N)
                demod_syms = dfnt(ocdm_est_time, N);                
                
                % 6. BER Calc
                rx_syms = qamdemod(demod_syms, M, 'UnitAveragePower', true);
                rx_bits = de2bi(rx_syms, k, 'left-msb')';
                bit_errors = bit_errors + sum(data_bits ~= rx_bits(:));
                total_bits = total_bits + N*k;
                
            catch ME
                % disp(ME.message);
                continue;
            end
        end
        BER_results(mod_idx, snr_idx) = bit_errors / max(total_bits, 1);
        fprintf('  SNR = %d dB, BER = %.2e\n', SNR_dB(snr_idx), BER_results(mod_idx, snr_idx));
    end
end

%% Plot Results
colors = {'r', 'b', 'g', 'm', 'c', 'k'};
markers = {'o', 's', '^', 'd', 'v', '*'};

% 1. BER
figure;
for i = 1:length(M_list)
    semilogy(SNR_dB, BER_results(i,:), '-', 'Color', colors{i}, 'Marker', markers{i}, ...
             'LineWidth', 2, 'MarkerSize', 8, 'DisplayName', sprintf('%d-QAM', M_list(i)));
    hold on;
end
grid on; legend('QPSK','16-QAM'); title(['BER Performance (FMCWLen=' num2str(FMCWLength) ', DataLen=' num2str(N) ')']);
xlabel('SNR (dB)'); ylabel('BER');

% 2. Constellations
figure;
plot(real(mod_syms), imag(mod_syms), 'bo'); 
title('Tx Constellation'); axis equal; grid on;

figure;
plot(real(demod_syms), imag(demod_syms), 'go'); 
title('Rx Equalized Constellation'); axis equal;
xlim([-1.5 1.5]); ylim([-1.5 1.5]); grid on;

% 3. Channel Estimation Validation
figure;
f_data = linspace(-0.5, 0.5, N);
plot(f_data, fftshift(abs(fft(h_channel, N))), 'b-', 'LineWidth', 2); hold on;
plot(f_data, fftshift(abs(H_est_final)), 'g--', 'LineWidth', 2);
legend('True Channel', 'Resized FMCW Estimate'); title('Channel Est (Interpolated to Data Grid)'); grid on;

fprintf('\n========== ISAC SENSING MODULE STARTED (FMCW-TDM BASED) ==========\n');

%% 1. Sensing Parameters & Configuration
% Referans koddan alınan parametreler
CarrierFreq     = 3.5e9;              % 3.5 GHz
N_Rx_Sensing    = 8;                  % Alıcı Anten Sayısı (ULA)
d_lambda        = 0.5;                % Anten aralığı (lambda/2)
Sensing_SNR     = 20;                 % Sensing SNR (dB)
NumberOfTargets = 4;                  % Hedef Sayısı

% --- Zamanlama ve Çözünürlük Hesapları ---
% Frame Yapısı: [ZC | FMCW_CP | FMCW_Body | Data_CP | Data_Body]
% Radar PRF (Pulse Repetition Frequency) tüm frame süresine bağlıdır.
len_zc   = length(zc_sequence);
len_fmcw = CPFMCWLen + FMCWLength;
len_data = cp_len + N;

total_samples_frame = len_zc + len_fmcw + len_data;
T_sample = 1 / Bandwidth;
T_frame  = total_samples_frame * T_sample; % PRI (Pulse Repetition Interval)

SpeedOfLight = 3e8;
Lambda       = SpeedOfLight / CarrierFreq;
subcarrier_spacing = Bandwidth / FMCWLength; % Dikkat: FMCW boyutu üzerinden

% Sensing CPI (Coherent Processing Interval)
NUM_SENSING_FRAMES = 256; 

R_max_unamb = (SpeedOfLight * (1/subcarrier_spacing)) / 2; 
R_res       = SpeedOfLight / (2 * Bandwidth);              

v_max_unamb = Lambda / (2 * T_frame);                      
v_res       = Lambda / (2 * (NUM_SENSING_FRAMES * T_frame)); 

fprintf('Sensing Limits:\n');
fprintf('   Max Range:         %.2f m\n', R_max_unamb);
fprintf('   Range Res:         %.2f m\n', R_res);
fprintf('   Max Velocity:      %.2f m/s\n', v_max_unamb);
fprintf('   Velocity Res:      %.2f m/s\n', v_res);

%% 2. Generate Multiple Targets
min_sep_range = 20; 
min_sep_angle = 15; 
min_sep_vel   = 5;  

target_ranges     = zeros(1, NumberOfTargets);
target_velocities = zeros(1, NumberOfTargets);
target_angles     = zeros(1, NumberOfTargets);

rng(42); % Sabit seed

for t = 1:NumberOfTargets
    valid_target = false;
    attempts = 0;
    while ~valid_target && attempts < 5000
        c_range = 10 + rand * (R_max_unamb*0.8);    
        c_vel   = 5  + rand * 30;     
        c_angle = 10 + rand * 70;     
        
        too_close = false;
        if t > 1
            for p = 1:t-1
                d_rng = abs(c_range - target_ranges(p));
                d_ang = abs(c_angle - target_angles(p));
                if (d_rng < min_sep_range) || (d_ang < min_sep_angle)
                    too_close = true; break; 
                end
            end
        end
        if ~too_close
            valid_target = true;
            target_ranges(t)     = c_range;
            target_velocities(t) = c_vel;
            target_angles(t)     = c_angle;
        end
        attempts = attempts + 1;
    end
    if ~valid_target
        target_ranges(t)     = 30 + (t-1)*30; 
        target_velocities(t) = 10 + (t-1)*5;
        target_angles(t)     = 15 + (t-1)*20; 
    end
    fprintf(' Target %d -> Range: %.2fm | Vel: %.2fm/s | Ang: %.2fdeg\n', ...
        t, target_ranges(t), target_velocities(t), target_angles(t));
end

%% 3. Generate Sensing Signal (FMCW Echoes)
% Izgara Boyutu: [Frekans(FMCWLength) x Zaman(Frame) x Anten]
rx_sensing_grid = zeros(FMCWLength, NUM_SENSING_FRAMES, N_Rx_Sensing); 
noise_power_sensing = 10^(-Sensing_SNR/10);

fprintf('Generating Radar Echoes...\n');

for frame_idx = 1:NUM_SENSING_FRAMES
    for k_idx = 0:FMCWLength-1
        
        % Frekans (FMCWLength boyutuna göre)
        if k_idx < FMCWLength/2
            freq_hz = k_idx * subcarrier_spacing;
        else
            freq_hz = (k_idx - FMCWLength) * subcarrier_spacing;
        end
        
        % Gönderilen FMCW Pilot Değeri
        tx_val = fmcw_pilot_freq_ref(k_idx + 1); 
        
        sig_sum_vec = zeros(N_Rx_Sensing, 1);
        
        for t = 1:NumberOfTargets
            % Range Phase
            phase_range = exp(-1j * 2 * pi * freq_hz * (2 * target_ranges(t) / SpeedOfLight));
            % Doppler Phase (Frame Time üzerinden)
            phase_doppler = exp(1j * 2 * pi * (2 * target_velocities(t) / Lambda) * ((frame_idx-1) * T_frame));
            % Angle Phase
            sv_t = exp(-1j * 2 * pi * d_lambda * (0:N_Rx_Sensing-1)' * sind(target_angles(t)));
            
            sig_sum_vec = sig_sum_vec + (tx_val * phase_range * phase_doppler * sv_t);
        end
        
        noise = sqrt(noise_power_sensing/2) * (randn(N_Rx_Sensing, 1) + 1j*randn(N_Rx_Sensing, 1));
        rx_sensing_grid(k_idx + 1, frame_idx, :) = sig_sum_vec + noise;
    end
end

fprintf('\n========== ISAC SENSING MODULE STARTED (FMCW-TDM BASED) ==========\n');

%% 1. Sensing Parameters & Configuration
% Referans parametreler
CarrierFreq     = 3.5e9;              % 3.5 GHz
N_Rx_Sensing    = 8;                  % Alıcı Anten Sayısı (ULA)
d_lambda        = 0.5;                % Anten aralığı (lambda/2)
Sensing_SNR     = 20;                 % Sensing SNR (dB)
NumberOfTargets = 3;                  % Hedef Sayısı

% --- Zamanlama ve Çözünürlük Hesapları ---
% Frame Yapısı: [ZC | FMCW_CP | FMCW_Body | Data_CP | Data_Body]
len_zc   = length(zc_sequence);
len_fmcw = CPFMCWLen + FMCWLength;
len_data = cp_len + N;

total_samples_frame = len_zc + len_fmcw + len_data;
T_sample = 1 / Bandwidth;
T_frame  = total_samples_frame * T_sample; % PRI (Pulse Repetition Interval)

SpeedOfLight = 3e8;
Lambda       = SpeedOfLight / CarrierFreq;
subcarrier_spacing = Bandwidth / FMCWLength; 

% Sensing CPI (Coherent Processing Interval)
NUM_SENSING_FRAMES = 256; 

R_max_unamb = (SpeedOfLight * (1/subcarrier_spacing)) / 2; 
R_res       = SpeedOfLight / (2 * Bandwidth);              

% [DUZELTME BURADA]: Payda 2*T_frame değil, 4*T_frame olmalı (Nyquist Limitinden dolayı)
v_max_unamb = Lambda / (4 * T_frame);                      
v_res       = Lambda / (2 * (NUM_SENSING_FRAMES * T_frame)); 

fprintf('Sensing Limits:\n');
fprintf('   Max Range:         %.2f m\n', R_max_unamb);
fprintf('   Range Res:         %.2f m\n', R_res);
fprintf('   Max Velocity:      %.2f m/s\n', v_max_unamb);
fprintf('   Velocity Res:      %.2f m/s\n', v_res);

%% 2. Generate Multiple Targets
min_sep_range = 20; 
min_sep_angle = 15; 
min_sep_vel   = 5;  

target_ranges     = zeros(1, NumberOfTargets);
target_velocities = zeros(1, NumberOfTargets);
target_angles     = zeros(1, NumberOfTargets);

rng(42); 

for t = 1:NumberOfTargets
    valid_target = false;
    attempts = 0;
    while ~valid_target && attempts < 5000
        c_range = 10 + rand * (R_max_unamb*0.8);    
        c_vel   = 5  + rand * 30;     
        c_angle = 10 + rand * 70;     
        
        too_close = false;
        if t > 1
            for p = 1:t-1
                d_rng = abs(c_range - target_ranges(p));
                d_ang = abs(c_angle - target_angles(p));
                if (d_rng < min_sep_range) || (d_ang < min_sep_angle)
                    too_close = true; break; 
                end
            end
        end
        if ~too_close
            valid_target = true;
            target_ranges(t)     = c_range;
            target_velocities(t) = c_vel;
            target_angles(t)     = c_angle;
        end
        attempts = attempts + 1;
    end
    if ~valid_target
        target_ranges(t)     = 30 + (t-1)*30; 
        target_velocities(t) = 10 + (t-1)*5;
        target_angles(t)     = 15 + (t-1)*20; 
    end
    fprintf(' Target %d -> Range: %.2fm | Vel: %.2fm/s | Ang: %.2fdeg\n', ...
        t, target_ranges(t), target_velocities(t), target_angles(t));
end

%% 3. Generate Sensing Signal (FMCW Echoes)
rx_sensing_grid = zeros(FMCWLength, NUM_SENSING_FRAMES, N_Rx_Sensing); 
noise_power_sensing = 10^(-Sensing_SNR/10);

fprintf('Generating Radar Echoes...\n');

for frame_idx = 1:NUM_SENSING_FRAMES
    % Frame Zamanı (Slow Time)
    t_slow = (frame_idx-1) * T_frame;
    
    for k_idx = 0:FMCWLength-1
        if k_idx < FMCWLength/2
            freq_hz = k_idx * subcarrier_spacing;
        else
            freq_hz = (k_idx - FMCWLength) * subcarrier_spacing;
        end
        
        tx_val = fmcw_pilot_freq_ref(k_idx + 1); 
        sig_sum_vec = zeros(N_Rx_Sensing, 1);
        
        for t = 1:NumberOfTargets
            phase_range = exp(-1j * 2 * pi * freq_hz * (2 * target_ranges(t) / SpeedOfLight));
            phase_doppler = exp(1j * 2 * pi * (2 * target_velocities(t) / Lambda) * t_slow);
            sv_t = exp(-1j * 2 * pi * d_lambda * (0:N_Rx_Sensing-1)' * sind(target_angles(t)));
            
            sig_sum_vec = sig_sum_vec + (tx_val * phase_range * phase_doppler * sv_t);
        end
        
        noise = sqrt(noise_power_sensing/2) * (randn(N_Rx_Sensing, 1) + 1j*randn(N_Rx_Sensing, 1));
        rx_sensing_grid(k_idx + 1, frame_idx, :) = sig_sum_vec + noise;
    end
end

%% 4. Sensing Processing (2D Detection + 1D Angle Estimation)

% -- Yüksek Çözünürlük Parametreleri (Zero-Padding) --
N_Range_FFT   = 2048; 
N_Doppler_FFT = 1024; 
N_Angle_FFT   = 1024; % Sadece tespit edilen hedefler için kullanılacak

% A. Demodulation (Kanal Tahmini)
pilot_ref_mat = repmat(fmcw_pilot_freq_ref, [1, NUM_SENSING_FRAMES, N_Rx_Sensing]);
H_grid = rx_sensing_grid ./ pilot_ref_mat;

% B. Range Processing (IFFT over Frequency axis)
range_profile = ifft(H_grid, N_Range_FFT, 1); 

% C. Doppler Processing (FFT over Frame axis)
doppler_profile = fft(range_profile, N_Doppler_FFT, 2);
doppler_profile = fftshift(doppler_profile, 2); 

% BURASI KRİTİK: 3. Boyutta (Açı) devasa FFT almak yerine,
% Antenlerin enerjisini toplayıp 2 Boyutlu (Range-Doppler) harita çıkarıyoruz.
% Boyut: [2048 x 1024] -> Çok hafif (16 MB)
RD_Map = sum(abs(doppler_profile).^2, 3); 

%% 5. Detection & Plotting (Efficient Method)

est_ranges = zeros(1, NumberOfTargets);
est_vels   = zeros(1, NumberOfTargets);
est_angs   = zeros(1, NumberOfTargets);

% İşlem yapılacak geçici harita
temp_RD_Map = RD_Map; 

% Eksen Tanımları (High Res)
% Range Ekseni (Subcarrier spacing formülüne dikkat edilerek)
% R_max_unamb formülü: (c * 1/df) / 2. IFFT boyutu N_Range_FFT olduğu için scale edilir.
eff_bandwidth = Bandwidth; % TDM yapısında FMCW tüm bandı kullanır
R_max_calc = (SpeedOfLight * eff_bandwidth * (1/eff_bandwidth)) / 2 * (N_Range_FFT/FMCWLength); 
% Daha basit yaklaşım: Örnekleme aralığından
range_res_high = R_max_unamb / (N_Range_FFT/2); % Yaklaşık
rng_axis = linspace(0, R_max_unamb, N_Range_FFT);

vel_axis = linspace(-v_max_unamb, v_max_unamb, N_Doppler_FFT);
u_axis   = linspace(-1, 1, N_Angle_FFT);

fprintf('\n--- ESTIMATED TARGET PARAMETERS (Efficient 2D+1D) ---\n');

for t = 1:NumberOfTargets
    % 1. Range-Doppler Haritasında (2D) En Güçlü Noktayı Bul
    [max_val, max_idx_linear] = max(temp_RD_Map(:));
    [idx_rng, idx_vel] = ind2sub(size(temp_RD_Map), max_idx_linear);
    
    r_val = rng_axis(idx_rng);
    v_val = vel_axis(idx_vel);
    
    % 2. O Pikseldeki Anten Verisini Çek ve Açı Kestirimi Yap (1D FFT)
    % Sadece bu hedef için 1024'lük FFT alıyoruz. 32GB RAM gerekmez.
    ant_vec = squeeze(doppler_profile(idx_rng, idx_vel, :)); 
    ang_spec = fftshift(fft(ant_vec, N_Angle_FFT));
    [~, idx_ang] = max(abs(ang_spec));
    
    est_u = u_axis(idx_ang);
    if abs(est_u) > 1, est_u = sign(est_u); end
    a_val = abs(asind(est_u));
    
    % 3. Kaydet
    est_ranges(t) = r_val;
    est_vels(t)   = v_val;
    est_angs(t)   = a_val;
    
    fprintf(' Est Target %d -> Range: %.2fm | Vel: %.2fm/s | Ang: %.2fdeg\n', ...
        t, r_val, v_val, a_val);
    
    % 4. Masking (Sadece 2D haritada maskeleme yeterli)
    mask_win_rng = 8;
    mask_win_vel = 8;
    
    r_min = max(1, idx_rng - mask_win_rng); r_max = min(N_Range_FFT, idx_rng + mask_win_rng);
    v_min = max(1, idx_vel - mask_win_vel); v_max = min(N_Doppler_FFT, idx_vel + mask_win_vel);
    
    temp_RD_Map(r_min:r_max, v_min:v_max) = 0; 
end

% Plotting
figure('Position', [50, 50, 1500, 500], 'Name', 'OCDM-FMCW Radar Detection Results');

subplot(1, 3, 1);
plot(target_ranges, target_angles, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
plot(est_ranges, est_angs, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
grid on; xlabel('Range (m)'); ylabel('Angle (deg)'); title('Range vs Angle');
legend('Location', 'best'); xlim([0 max([target_ranges, est_ranges])+20]);

subplot(1, 3, 2);
plot(target_ranges, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
plot(est_ranges, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
grid on; xlabel('Range (m)'); ylabel('Velocity (m/s)'); title('Range vs Velocity');
legend('Location', 'best'); xlim([0 max([target_ranges, est_ranges])+20]); ylim([0 40]);

subplot(1, 3, 3);
plot(target_angles, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
plot(est_angs, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
grid on; xlabel('Angle (deg)'); ylabel('Velocity (m/s)'); title('Angle vs Velocity');
legend('Location', 'best'); ylim([0 40]);


fprintf('\n========== AMBIGUITY FUNCTION ANALYSIS (PULSE TRAIN) ==========\n');

% Parametreler
v_axis_kmh = linspace(-200, 200, 500); 
v_axis_ms  = v_axis_kmh / 3.6;

% 1. Doppler Cut (Zero Range) - PULSE TRAIN ANALIZI
% Tek bir chirp'in Doppler çözünürlüğü yoktur. Çözünürlük CPI süresinden gelir.
% Burada 256 frame'lik bir "Pulse Train" simüle ediyoruz.
ac_doppler = zeros(size(v_axis_ms));
t_slow_vec = (0:NUM_SENSING_FRAMES-1) * T_frame; % Slow time ekseni

for i = 1:length(v_axis_ms)
   v_curr = v_axis_ms(i);
   fd_curr = (2 * v_curr) / Lambda;
   
   % Pulse Train boyunca faz değişimi (Slow Time Doppler)
   phasor_train = exp(1j * 2 * pi * fd_curr * t_slow_vec);
   
   % Matched Filter (Sum over frames)
   % Mükemmel eşleşme (0 hız) ile kaymış sinyalin korelasyonu
   ac_doppler(i) = abs(sum(conj(phasor_train) .* ones(size(phasor_train)))); 
end
ac_doppler = 20*log10(ac_doppler / max(ac_doppler) + eps);


% 2. Range Cut (Zero Doppler) - SINGLE PULSE ANALIZI
% Menzil çözünürlüğü tek bir darbenin bant genişliğinden gelir.
s_ambiguity = fmcw_pilot_time; 
upsample_fac = 4;
s_amb_up = interp(s_ambiguity, upsample_fac);
[ac_range, lags_amb] = xcorr(s_amb_up, s_amb_up);

ac_range = abs(ac_range);
ac_range = 20*log10(ac_range / max(ac_range) + eps);

R_res_up = SpeedOfLight / (2 * Bandwidth * upsample_fac);
range_axis_amb = lags_amb * R_res_up;

% --- Görselleştirme ---
figure('Position', [50, 100, 1200, 500], 'Name', 'OCDM-FMCW Ambiguity Function');

% Doppler Cut Plot
subplot(1, 2, 1);
plot(v_axis_kmh, ac_doppler, 'b', 'LineWidth', 2);
grid on; title('Doppler Cut (Pulse Train / CPI)');
xlabel('Velocity (km/h)'); ylabel('Norm. Amplitude (dB)');
ylim([-60 0]); xlim([-200 200]);

% Range Cut Plot
subplot(1, 2, 2);
plot(range_axis_amb, ac_range, 'b', 'LineWidth', 2);
grid on; title(['Range Cut (Chirp Len: ' num2str(FMCWLength) ')']);
xlabel('Range (m)'); ylabel('Norm. Amplitude (dB)');
ylim([-60 0]); xlim([-600 600]);

fprintf('Ambiguity Function plotted (Doppler cut based on CPI).\n');

% Save the variables needed for the Ambiguity Function plots
save('simulation_results.mat', 'v_axis_kmh', 'ac_doppler', 'range_axis_amb', 'ac_range');

%% FUNCTIONS

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1).';
    if mod(N, 2) == 0
        zc_seq = exp(-1j * pi * u * (n.^2) / N);
    else
        zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
    end
end

% Discrete Fresnel Transform (Rx Demodulation)
% Input ve N parametresine göre çalışır, boyuttan bağımsızdır.
function output = dfnt(input, N)
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    x1 = input .* theta1;
    x2 = fft(x1) / sqrt(N);
    output = x2 .* theta2;
end

% Inverse Discrete Fresnel Transform (Tx Modulation)
function output = idfnt(input, N)
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    x1 = input .* conj(theta2);
    x2 = ifft(x1) * sqrt(N);
    output = x2 .* conj(theta1);
end

function output_time = fde_mmse(rx_time, H_est, N, SNR_linear)
    Y = fft(rx_time);
    H_mag_sq = abs(H_est).^2;
    W_mmse = conj(H_est) ./ (H_mag_sq + 1/SNR_linear);
    X_freq = Y .* W_mmse;
    output_time = ifft(X_freq);
end

function theta1 = generate_theta1(N)
    m = (0:N-1).';
    if mod(N, 2) == 0, theta1 = exp(-1j*pi/4) * exp(1j*pi/N * m.^2);
    else, theta1 = exp(-1j*pi/4) * exp(1j*pi/(4*N)) * exp(1j*pi/N * (m.^2 + m)); end
end

function theta2 = generate_theta2(N)
    n = (0:N-1).';
    if mod(N, 2) == 0, theta2 = exp(1j*pi/N * n.^2);
    else, theta2 = exp(1j*pi/N * (n.^2 - n)); end
end