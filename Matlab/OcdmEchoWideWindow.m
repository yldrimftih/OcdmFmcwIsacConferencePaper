%% OCDM-FMCW ISAC Simulation -- echo scenario, widened estimation window
% Copy of OcdmPaperBasedDfntCombTypeFmcw.m. The ONLY change is the length of the
% delay-domain window used by the DFT-based channel estimator: the original kept
% the first 25 taps, so the echo of the 300 m target (tap 40) fell outside the
% estimate. The window is now the CP length, i.e. the largest delay the receiver
% is designed to handle.

clear; close; clc;

% Simulation parameters
M_list     = [4, 16]; % Modulation orders
SNR_dB     = 0:2:30;  % SNR range in dB
num_frames = 4000;   % frames per SNR point
N          = 512;     % OCDM block size
cp_len     = N/4;     % Cyclic prefix length
Bandwidth  = 20e6;    % System Bandwidth (20 MHz)
ZC_ROOT    = 25;      % Zadoff-Chu root index

% ISAC Parameters [Source: Section 4.2]
FMCW_Pilot_Idx   = 1;   % Index p=1 (1-based for MATLAB) [cite: 98]
FMCW_Pilot_Power = 10;  % High power for radar reach (Es) [cite: 99]

%% Channel Parameters                  
PathDelays        = [0, 200, 500, 1200]*(1e-9); 
PathPowerProfiles = [0, -4, -8, -12];           
DopplerShift      = 0;                          

% Calculate channel taps
channel_taps = ceil(max(PathDelays) * Bandwidth) + 1; 

% Set global seed
rng(22); 

rayleigh_chan = comm.RayleighChannel(...
    'SampleRate', Bandwidth, ...
    'PathDelays', PathDelays, ...
    'AveragePathGains', PathPowerProfiles, ...
    'MaximumDopplerShift', DopplerShift, ...
    'PathGainsOutputPort', true);

% --- 1. Communication Pilot Generation (Time Domain Zadoff-Chu) ---
% Note: This is for Channel Estimation, separate from the FMCW Radar Pilot
u              = 25; 
n_idx          = 0:N-1;
pilot_freq_ref = exp(-1j * pi * u * n_idx .* (n_idx+1) / N).'; 
pilot_time     = ifft(pilot_freq_ref) * sqrt(N);
pilot_freq_ref = fft(pilot_time); 

BER_results = zeros(length(M_list), length(SNR_dB));

%% Generate Zadoff-Chu Preamble (Sync)
zc_sequence = generate_zadoff_chu(N, ZC_ROOT);

Sensing = false; % sensing module not needed for the BER curve

% Main simulation loop
for mod_idx = 1:length(M_list)
    M = M_list(mod_idx);
    k = log2(M);
    fprintf('Simulating M-%d QAM...\n', M);
    
    for snr_idx = 1:length(SNR_dB)
        bit_errors = 0;
        total_bits = 0;
        
        for frame = 1:num_frames
            try
                reset(rayleigh_chan);

                %% --- TRANSMITTER (ISAC Modified) ---
                % We need N-1 data symbols because 1 is reserved for FMCW
                num_data_syms = N - 1; 
                data_bits = randi([0 1], num_data_syms*k, 1);
                data_symbols = bi2de(reshape(data_bits, k, [])', 'left-msb');
                mod_syms = qammod(data_symbols, M, 'UnitAveragePower', true);
                
                % OCDM Mod (With FMCW Superposition)
                [ocdm_data_time, tx_fmcw_chirp] = ocdm_isac_transmitter(mod_syms, N, FMCW_Pilot_Idx, FMCW_Pilot_Power);
                
                % Frame Construction: [ZC Preamble | Pilot CP | Pilot | Data CP | Data]
                pilot_cp  = [pilot_time(end-cp_len+1:end); pilot_time];
                data_cp   = [ocdm_data_time(end-cp_len+1:end); ocdm_data_time];
                
                % Prepend Zadoff-Chu Sequence
                tx_signal = [zc_sequence; pilot_cp; data_cp];
                
                %% --- CHANNEL Implementation ---
                % 1. Communication Multipath Channel (Existing)
                [tx_signal_faded, path_gains] = rayleigh_chan(tx_signal);

                % 2. SENSING INTERFERENCE (Radar Echoes) - NEW PART
                % Scenario 2: Static Channel with Echoes (4 Targets)
                
                % Hedef Parametreleri (Statik Senaryo)
                target_ranges = [30, 80, 150, 300];      % Metre cinsinden hedefler
                target_rcs_db = [-10, -5, -20, -15];     % dB cinsinden hedef gücü (zayıflama)
                c_light       = 3e8;                     % Işık hızı
                
                echo_signal_total = zeros(size(tx_signal_faded));
                
                for t_idx = 1:length(target_ranges)
                    % A. Gecikme Hesabı (Round Trip Delay)
                    % D = (2 * R) / c
                    tau_sec = 2 * target_ranges(t_idx) / c_light;
                    
                    % Gecikmeyi Sample cinsine çevir
                    tau_samples = round(tau_sec * Bandwidth);
                    
                    % B. Genlik (Alpha) ve Faz (Phi) Hesabı
                    % Statik olduğu için fazı rastgele veya mesafeye bağlı sabit alabiliriz.
                    alpha = 10^(target_rcs_db(t_idx)/20); % dB'den lineer voltaja
                    phi   = exp(-1j * 2 * pi * 3.5e9 * tau_sec); % fc = 3.5 GHz varsayımı ile faz
                    
                    % C. Sinyali Kaydır (x[n - D])
                    % Sinyalin başına 'tau_samples' kadar 0 ekle, sonundan kırp
                    if tau_samples < length(tx_signal)
                        x_delayed = [zeros(tau_samples, 1); tx_signal(1:end-tau_samples)];
                    else
                        x_delayed = zeros(size(tx_signal)); % Çok uzaksa sinyal gelmez
                    end
                    
                    % D. Toplama (Eq. 3'teki toplam sembolü)
                    echo_signal_total = echo_signal_total + (alpha * phi * x_delayed);
                end
                
                % 3. Total Received Signal
                % y[n] = Comm_Signal + Sensing_Interference + Noise
                % Gürültüyü henüz eklemedik, aşağıda eklenecek.
                rx_signal_no_noise = tx_signal_faded + echo_signal_total;

                % Add Noise (Existing Logic applied to the combined signal)
                sig_power  = mean(abs(rx_signal_no_noise).^2); % Gücü yeni sinyale göre ölç
                SNR_linear = 10^(SNR_dB(snr_idx)/10);
                noise_vec  = sqrt((sig_power/SNR_linear)/2) * (randn(size(rx_signal_no_noise)) + 1j*randn(size(rx_signal_no_noise)));
                
                rx_signal = rx_signal_no_noise + noise_vec;
                
                %% --- RECEIVER ---
                
                % 0. SYNCHRONIZATION
                [acor, lag] = xcorr(rx_signal, zc_sequence);
                [~, I] = max(abs(acor));
                lag_peak = lag(I);
                start_idx = lag_peak + 1;
                
                total_frame_len = length(zc_sequence) + length(pilot_cp) + length(data_cp);
                
                if start_idx < 1 || (start_idx + total_frame_len - length(zc_sequence)) > length(rx_signal)
                    continue; 
                end
                
                % Extract chunks
                pilot_start = start_idx + length(zc_sequence);
                pilot_end   = pilot_start + (N + cp_len) - 1;
                
                data_start  = pilot_end + 1;
                data_end    = data_start + (N + cp_len) - 1;

                rx_pilot_chunk = rx_signal(pilot_start : pilot_end);
                rx_data_chunk  = rx_signal(data_start : data_end);
                
                % 1. Channel Estimation (LS + Smoothing)
                rx_pilot_freq = fft(rx_pilot_chunk(cp_len+1 : end));
                H_est_raw     = rx_pilot_freq ./ pilot_freq_ref;
                
                % DFT Smoothing
                h_imp                               = ifft(H_est_raw);
                h_imp_clean                         = zeros(size(h_imp));
                est_window                          = cp_len;                 % was channel_taps (25)
                h_imp_clean(1:est_window)           = h_imp(1:est_window);
                H_est_final                         = fft(h_imp_clean);
                
                % 2. Equalization (Standard MMSE FDE)
                rx_data_no_cp = rx_data_chunk(cp_len+1 : end);
                ocdm_est_time = fde_mmse(rx_data_no_cp, H_est_final, N, SNR_linear);
            
                % 3. Demodulation (DFnT + FMCW Separation)
                % The receiver separates the Data vector from the FMCW index
                demod_syms = ocdm_isac_receiver(ocdm_est_time, N, FMCW_Pilot_Idx);
                
                % 4. Demod/BER
                rx_syms    = qamdemod(demod_syms, M, 'UnitAveragePower', true);
                rx_bits    = de2bi(rx_syms, k, 'left-msb')';
                bit_errors = bit_errors + sum(data_bits ~= rx_bits(:));
                total_bits = total_bits + num_data_syms*k;
                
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
grid on; legend('QPSK','16-QAM', '64-QAM'); title('BER Performance');
xlabel('SNR (dB)'); ylabel('BER');

% 2. Single Shot Diagnostics (Last Frame)
figure;
plot(real(mod_syms), imag(mod_syms), 'bo'); title('Tx Constellation (Data Only)'); axis equal;
xlim([-1.2 1.2]); ylim([-1.2 1.2]); grid on;

figure;
plot(real(demod_syms), imag(demod_syms), 'go'); title('Rx Equalized Constellation'); axis equal;
xlim([-1.2 1.2]); ylim([-1.2 1.2]);grid on;

% 3. FMCW Verification Plots (DEBUG) [New Request]
figure('Name', 'ISAC FMCW Verification');
subplot(2,1,1);
t = (0:N-1)/Bandwidth;
plot(t*1e6, real(tx_fmcw_chirp)); 
title('Extracted FMCW Pilot Component (Time Domain)');
xlabel('Time (us)'); ylabel('Amplitude'); grid on;

subplot(2,1,2);
% Spectrogram to verify Chirp behavior
spectrogram(tx_fmcw_chirp, 64, 60, 64, Bandwidth, 'yaxis');
title('Spectrogram of the FMCW Pilot Subcarrier');

save('../SimulationResultsMatFiles/echo_ocdm_widewin_ber.mat', 'BER_results', 'SNR_dB');
%% Sensing Simulation
% Start here

if Sensing 
    fprintf('\n========== ISAC SENSING MODULE STARTED (FMCW-BASED) ==========\n');

    %% 1. Sensing Parameters & Configuration
    N_Rx_Sensing    = 8;              % Alıcı Anten Sayısı (ULA)
    d_lambda        = 0.5;            % Anten aralığı (lambda/2)
    Sensing_SNR     = 20;             % Sensing SNR (dB)
    NumberOfTargets = 4;              % Hedef Sayısı

    % --- FMCW Signal Generation (Based on OCDM-FMCW Code) ---
    % Code 1'deki "Native Code-Domain Generation" yöntemini buraya uyguluyoruz.
    FMCW_Pilot_Idx   = 1;   % Code 1'den alındı
    FMCW_Pilot_Power = 10;  % Code 1'den alındı (Yüksek güç)

    % 1. Code Domain'de Pilot Atama
    x_code_domain = zeros(N, 1);
    x_code_domain(FMCW_Pilot_Idx) = sqrt(FMCW_Pilot_Power);

    % 2. IDFnT ile Zaman Alanında FMCW (Chirp) Sinyaline Dönüştürme
    % Bu 'tx_fmcw_time' artık bizim sensing sinyalimizdir.
    tx_fmcw_time = idfnt(x_code_domain, N); 

    % 3. Frekans Alanı Referansını Çıkarma (Sensing Simülasyonu için)
    % Simülasyonumuz frekans domaininde faz kaydırma mantığıyla çalıştığı için
    % bu sinyalin FFT'sini alıp referans olarak kullanacağız.
    fmcw_freq_ref = fft(tx_fmcw_time);

    % --- Zamanlama ve Çözünürlük Hesapları ---
    samples_per_frame = length(zc_sequence) + length(pilot_cp)*2 + length(ocdm_data_time)*2; 
    total_samples_frame = N + (N + cp_len) + (N + cp_len); % Basitleştirilmiş frame yapısı
    T_sample = 1 / Bandwidth;
    T_frame  = total_samples_frame * T_sample; 
    CarrierFreq = 3.5e9;
    SpeedOfLight = 3e8;
    Lambda       = SpeedOfLight / CarrierFreq;
    subcarrier_spacing = Bandwidth / N;

    % Coherent Processing Interval (CPI)
    NUM_SENSING_FRAMES = 256; 

    R_max_unamb = (SpeedOfLight * (1/subcarrier_spacing)) / 2; 
    R_res       = SpeedOfLight / (2 * Bandwidth);              
    v_max_unamb = Lambda / (2 * T_frame);                      
    v_res       = Lambda / (2 * (NUM_SENSING_FRAMES * T_frame)); 

    fprintf('Sensing Limits (FMCW Mode):\n');
    fprintf('   Max Range:          %.2f m\n', R_max_unamb);
    fprintf('   Range Res:          %.2f m\n', R_res);
    fprintf('   Max Velocity:       %.2f m/s\n', v_max_unamb);
    fprintf('   Velocity Res:       %.2f m/s\n', v_res);

    %% 2. Generate Multiple Targets (STRICT 3D SEPARATION)
    % Adil karşılaştırma için hedef üretim mantığı tamamen korunmuştur.
    min_sep_range = 30; 
    min_sep_angle = 15; 
    min_sep_vel   = 5;  

    target_ranges     = zeros(1, NumberOfTargets);
    target_velocities = zeros(1, NumberOfTargets);
    target_angles     = zeros(1, NumberOfTargets);

    fprintf('\n--- GENERATING STRICTLY SEPARATED TARGETS (3D) ---\n');
    rng(42); % Sabit seed (Diğer kodla aynı hedefleri üretmek için)

    for t = 1:NumberOfTargets
        valid_target = false;
        attempts = 0;

        while ~valid_target && attempts < 5000
            c_range = 20 + rand * 100;   
            c_vel   = 5  + rand * 30;    
            c_angle = 10 + rand * 70;    

            too_close = false;
            if t > 1
                for p = 1:t-1
                    d_rng = abs(c_range - target_ranges(p));
                    d_ang = abs(c_angle - target_angles(p));

                    if (d_rng < min_sep_range) || (d_ang < min_sep_angle)
                        too_close = true;
                        break; 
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
 
    %% 3. Generate Sensing Signal (FMCW BASED)
    % Grid Boyutu: [Frekans x Zaman(Frame) x Anten]
    rx_sensing_grid = zeros(N, NUM_SENSING_FRAMES, N_Rx_Sensing); 
    noise_power_sensing = 10^(-Sensing_SNR/10);

    fprintf('Generating Radar Echoes (Using FMCW Pilot)...\n');

    for frame_idx = 1:NUM_SENSING_FRAMES

        for k_idx = 0:N-1

            % Frekans Hesaplama
            if k_idx < N/2
                freq_hz = k_idx * subcarrier_spacing;
            else
                freq_hz = (k_idx - N) * subcarrier_spacing;
            end

            % --- KRİTİK DEĞİŞİKLİK ---
            % OCDM Pilotu yerine, ürettiğimiz FMCW sinyalinin frekans değerini kullanıyoruz.
            tx_val = fmcw_freq_ref(k_idx + 1); 
            % -------------------------

            % --- SIGNAL SUMMATION (MULTI-TARGET) ---
            sig_sum_vec = zeros(N_Rx_Sensing, 1);

            for t = 1:NumberOfTargets
                % 1. Range Phase
                phase_range = exp(-1j * 2 * pi * freq_hz * (2 * target_ranges(t) / SpeedOfLight));

                % 2. Doppler Phase
                phase_doppler = exp(1j * 2 * pi * (2 * target_velocities(t) / Lambda) * ((frame_idx-1) * T_frame));

                % 3. Steering Vector
                sv_t = exp(-1j * 2 * pi * d_lambda * (0:N_Rx_Sensing-1)' * sind(target_angles(t)));

                % Sinyal Birleştirme
                sig_sum_vec = sig_sum_vec + (tx_val * phase_range * phase_doppler * sv_t);
            end

            % Gürültü Ekleme
            noise = sqrt(noise_power_sensing/2) * (randn(N_Rx_Sensing, 1) + 1j*randn(N_Rx_Sensing, 1));

            rx_vec = sig_sum_vec + noise;

            rx_sensing_grid(k_idx + 1, frame_idx, :) = rx_vec;
        end
    end

    %% 4. Sensing Processing (3D-FFT)
    % A. Demodulation (Kanal Tahmini / Pulse Compression)
    % Bu sefer alınan sinyali FMCW referansına bölüyoruz.
    fmcw_ref_mat = repmat(fmcw_freq_ref, [1, NUM_SENSING_FRAMES, N_Rx_Sensing]);
    H_grid = rx_sensing_grid ./ fmcw_ref_mat;

    % B. Range Processing (IFFT over Frequency axis)
    range_profile = ifft(H_grid, N, 1); 

    % C. Doppler Processing (FFT over Frame/Time axis)
    doppler_profile = fft(range_profile, NUM_SENSING_FRAMES, 2);

    % D. Angle Processing (FFT over Antenna axis)
    N_Angle_FFT = 1024; 
    angle_profile = fft(doppler_profile, N_Angle_FFT, 3);
    angle_profile = fftshift(angle_profile, 3); 

    % Power Cube Calculation
    radar_cube = abs(angle_profile).^2;

    %% 5. Detection (ROBUST Range-Doppler Masking)
    est_ranges = zeros(1, NumberOfTargets);
    est_vels   = zeros(1, NumberOfTargets);
    est_angs   = zeros(1, NumberOfTargets);

    temp_cube = radar_cube; 
    u_axis = linspace(-1, 1, N_Angle_FFT);

    % Maskeleme Parametreleri
    rng_mask_bins = 2;   
    vel_mask_bins = 2;   

    fprintf('\n--- ESTIMATED TARGET PARAMETERS (FMCW) ---\n');
    for t = 1:NumberOfTargets
        % 1. Global maksimumu bul
        [max_val, max_idx_linear] = max(temp_cube(:));
        [idx_rng, idx_vel, idx_ang] = ind2sub(size(temp_cube), max_idx_linear);

        % 2. Fiziksel birimlere çevir
        r_val = (idx_rng - 1) * R_res;
        v_val = (idx_vel - 1) * v_res;

        est_u = u_axis(idx_ang);
        if abs(est_u) > 1, est_u = sign(est_u); end
        a_val = abs(asind(est_u)); 
        
        % 3. Sonuçları kaydet
        est_ranges(t) = r_val;
        est_vels(t)   = v_val;
        est_angs(t)   = a_val;
        
        fprintf(' Est Target %d -> Range: %.2fm | Vel: %.2fm/s | Ang: %.2fdeg\n', ...
            t, r_val, v_val, a_val);
        
        % 4. Masking
        r_min = max(1, idx_rng - rng_mask_bins);
        r_max = min(N, idx_rng + rng_mask_bins);
        
        v_min = max(1, idx_vel - vel_mask_bins);
        v_max = min(NUM_SENSING_FRAMES, idx_vel + vel_mask_bins);
        
        temp_cube(r_min:r_max, v_min:v_max, :) = 0; 
    end

    %% 6. Plotting (3 Subplots)
    figure('Position', [50, 50, 1500, 500], 'Name', 'FMCW-OCDM ISAC Multi-Target Verification');

    % 1. Range vs Angle
    subplot(1, 3, 1);
    plot(target_ranges, target_angles, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
    plot(est_ranges, est_angs, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
    grid on; xlabel('Range (m)', 'FontWeight', 'bold'); ylabel('Angle (deg)', 'FontWeight', 'bold');
    legend('Location', 'best'); title('Range vs Angle (FMCW)');
    xlim([0 max([target_ranges, est_ranges])+20]); ylim([0 max([target_angles, est_angs])+20]);

    % 2. Range vs Velocity
    subplot(1, 3, 2);
    plot(target_ranges, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
    plot(est_ranges, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
    grid on; xlabel('Range (m)', 'FontWeight', 'bold'); ylabel('Velocity (m/s)', 'FontWeight', 'bold');
    legend('Location', 'best'); title('Range vs Velocity (FMCW)');
    xlim([0 max([target_ranges, est_ranges])+20]); ylim([0 max([target_velocities, est_vels])+10]);

    % 3. Angle vs Velocity
    subplot(1, 3, 3);
    plot(target_angles, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
    plot(est_angs, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
    grid on; xlabel('Angle (deg)', 'FontWeight', 'bold'); ylabel('Velocity (m/s)', 'FontWeight', 'bold');
    legend('Location', 'best'); title('Angle vs Velocity (FMCW)');
    xlim([0 90]); ylim([0 max([target_velocities, est_vels])+10]);

    fprintf('\nFMCW-OCDM Sensing Module Complete.\n');
end

%% FUNCTIONS

% --- ISAC TRANSMITTER ---
function [output_time, fmcw_component] = ocdm_isac_transmitter(data_syms, N, pilot_idx, pilot_power)
    % Based on Section 5.3 of report: "Signal Generation and Superposition" [cite: 149]
    
    % 1. Initialize input vector x (Code Domain) [cite: 97]
    x = zeros(N, 1);
    
    % 2. Assign FMCW Pilot [cite: 99]
    % Strategy A: Code Domain Superposition
    x(pilot_idx) = sqrt(pilot_power); 
    
    % 3. Assign Data Symbols to remaining indices [cite: 100]
    data_indices = setdiff(1:N, pilot_idx);
    x(data_indices) = data_syms;
    
    % 4. Perform IDFnT (Generates OCDM waveform) [cite: 101]
    % IDFnT operation creates the superposition naturally
    output_time = idfnt(x, N);
    
    % Debug: Generate the FMCW component separately for verification
    % Extract the specific column of the IDFnT matrix corresponding to pilot
    x_debug = zeros(N,1);
    x_debug(pilot_idx) = sqrt(pilot_power);
    fmcw_component = idfnt(x_debug, N); 
end

% --- ISAC RECEIVER ---
function data_syms = ocdm_isac_receiver(input_time, N, pilot_idx)
    % 1. Demodulate to Code Domain (DFnT) [cite: 101]
    x_hat = dfnt(input_time, N);
    
    % 2. Separate Data from Sensing Pilot
    % We simply discard the symbol at 'pilot_idx' because it contains the radar pilot
    data_indices = setdiff(1:N, pilot_idx);
    data_syms = x_hat(data_indices);
end

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1)';
    zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
end

% Discrete Fresnel Transform (Rx Demodulation)
function output = dfnt(input, N)
    % DFnT = Theta2 * F * Theta1 [cite: 55]
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    
    % Step 1: Multiply by Theta1
    x1 = input .* theta1;
    
    % Step 2: Apply DFT (Note: fft in matlab is unscaled, so we divide by sqrt(N))
    x2 = fft(x1) / sqrt(N);
    
    % Step 3: Multiply by Theta2
    output = x2 .* theta2;
end

% Inverse Discrete Fresnel Transform (Tx Modulation)
function output = idfnt(input, N)
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    
    % Step 1: Multiply by conj(Theta2)
    x1 = input .* conj(theta2);
    
    % Step 2: Apply IDFT
    x2 = ifft(x1) * sqrt(N);
    
    % Step 3: Multiply by conj(Theta1)
    output = x2 .* conj(theta1);
end

% Standard MMSE Frequency Domain Equalizer
function output_time = fde_mmse(rx_time, H_est, N, SNR_linear)
    Y = fft(rx_time);
    
    % MMSE Weights
    H_mag_sq = abs(H_est).^2;
    W_mmse = conj(H_est) ./ (H_mag_sq + 1/SNR_linear);
    
    % Equalize in Frequency Domain
    X_freq = Y .* W_mmse;
    
    % Return to Time Domain
    output_time = ifft(X_freq);
end

% Helper Functions
function theta1 = generate_theta1(N)
    m = 0:N-1;
    if mod(N, 2) == 0, theta1 = exp(-1j*pi/4) * exp(1j*pi/N * m.^2);
    else, theta1 = exp(-1j*pi/4) * exp(1j*pi/(4*N)) * exp(1j*pi/N * (m.^2 + m)); end
    theta1 = theta1(:);
end

function theta2 = generate_theta2(N)
    n = 0:N-1;
    if mod(N, 2) == 0, theta2 = exp(1j*pi/N * n.^2);
    else, theta2 = exp(1j*pi/N * (n.^2 - n)); end
    theta2 = theta2(:);
end