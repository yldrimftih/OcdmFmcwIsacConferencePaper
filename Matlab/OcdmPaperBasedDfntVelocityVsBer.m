clear; close; clc;

%% --- SIMULATION SETUP ---
% Sabit Parametreler
FIXED_SNR_dB = 25;       % Yüksek SNR (Doppler etkisini izole etmek için)
M_list       = [4, 16];  % QPSK ve 16-QAM ile test yapılacak
N            = 512;      % Block Size
cp_len       = N/4;      
Bandwidth    = 20e6;     
CarrierFreq  = 3.5e9;    
num_frames   = 2000;     % İstatistiksel güvenilirlik için frame sayısı

% --- DEĞİŞKEN PARAMETRE (HIZ) ---
Velocity_List = 0:50:500; % 0'dan 500 km/h'ye

% Kanal Gecikme Profili (CP içinde)
PathDelays        = [0, 0.2e-6, 0.5e-6, 1.2e-6]; 
PathPowerProfiles = [0, -1, -2, -3]; % Zorlu kanal

% Sonuçları Saklamak İçin (Satır: Modülasyon, Sütun: Hız)
BER_results = zeros(length(M_list), length(Velocity_List));

% Ön Hazırlıklar (Pilotlar vb.)
rng(42);
u = 25; n_idx = 0:N-1;
pilot_freq_ref = exp(-1j * pi * u * n_idx .* (n_idx+1) / N).'; 
pilot_time     = ifft(pilot_freq_ref) * sqrt(N);
pilot_freq_ref = fft(pilot_time); 
zc_sequence    = exp(-1j * pi * 25 * (0:N-1)' .* ((0:N-1)' + 1) / N);

fprintf('========== MOBILITY ROBUSTNESS SIMULATION (MULTI-MODULATION) ==========\n');
fprintf('Fixed SNR: %d dB\n', FIXED_SNR_dB);
fprintf('Modulation Orders: %s\n', num2str(M_list));
fprintf('Speed Range: %d - %d km/h\n', min(Velocity_List), max(Velocity_List));

%% --- MAIN MODULATION LOOP ---
for mod_idx = 1:length(M_list)
    M = M_list(mod_idx);
    k = log2(M); % Bits per symbol
    
    fprintf('\n--- Testing %d-QAM ---\n', M);

    %% --- VELOCITY LOOP ---
    for v_idx = 1:length(Velocity_List)
        
        current_vel_kmh = Velocity_List(v_idx);
        
        % 1. Doppler Hesabı
        VelocityMs   = (current_vel_kmh * 1000) / 3600;
        DopplerShift = (CarrierFreq * VelocityMs) / 3e8;
        
        fprintf('  Speed: %3d km/h (Doppler: %.1f Hz)... ', current_vel_kmh, DopplerShift);
        
        % 2. Kanal Nesnesini Güncelle
        rayleigh_chan = comm.RayleighChannel(...
            'SampleRate', Bandwidth, ...
            'PathDelays', PathDelays, ...
            'AveragePathGains', PathPowerProfiles, ...
            'MaximumDopplerShift', DopplerShift, ... 
            'PathGainsOutputPort', true);
        
        bit_errors = 0;
        total_bits = 0;
        
        % --- FRAME LOOP ---
        for frame = 1:num_frames
            try
                reset(rayleigh_chan); 

                % --- TX ---
                data_bits = randi([0 1], N*k, 1);
                % Dinamik M ve k kullanımı:
                data_symbols = bi2de(reshape(data_bits, k, [])', 'left-msb');
                mod_syms  = qammod(data_symbols, M, 'UnitAveragePower', true);
                
                % OCDM Modulation
                ocdm_data_time = idfnt(mod_syms, N);
                
                % Frame Assembly
                pilot_cp  = [pilot_time(end-cp_len+1:end); pilot_time];
                data_cp   = [ocdm_data_time(end-cp_len+1:end); ocdm_data_time];
                tx_signal = [zc_sequence; pilot_cp; data_cp];
                
                % --- CHANNEL ---
                [tx_faded, path_gains] = rayleigh_chan(tx_signal);
                
                % Channel Estimation Params
                delay_indices = round(PathDelays * Bandwidth) + 1;
                channel_taps  = max(delay_indices) + 10;
                
                % Add Noise (Fixed SNR)
                sig_power  = mean(abs(tx_faded).^2);
                SNR_linear = 10^(FIXED_SNR_dB/10);
                noise      = sqrt((sig_power/SNR_linear)/2) * (randn(size(tx_faded)) + 1j*randn(size(tx_faded)));
                rx_signal  = tx_faded + noise;
                
                % --- RX ---
                % Sync
                [acor, lag] = xcorr(rx_signal, zc_sequence);
                [~, I] = max(abs(acor));
                start_idx = lag(I) + 1;
                
                total_len = length(zc_sequence) + length(pilot_cp) + length(data_cp);
                if start_idx < 1 || (start_idx + total_len - length(zc_sequence)) > length(rx_signal)
                    continue; 
                end
                
                % De-Frame
                p_start = start_idx + length(zc_sequence);
                p_end   = p_start + N + cp_len - 1;
                d_start = p_end + 1;
                d_end   = d_start + N + cp_len - 1;
                
                rx_pilot = rx_signal(p_start:p_end);
                rx_data  = rx_signal(d_start:d_end);
                
                % Channel Est
                H_raw = fft(rx_pilot(cp_len+1:end)) ./ pilot_freq_ref;
                
                % Smoothing
                h_time = ifft(H_raw);
                h_time_clean = zeros(size(h_time));
                h_time_clean(1:channel_taps) = h_time(1:channel_taps);
                H_final = fft(h_time_clean);
                
                % Equalization (MMSE)
                Y = fft(rx_data(cp_len+1:end));
                H_sq = abs(H_final).^2;
                W = conj(H_final) ./ (H_sq + 1/SNR_linear);
                X_eq_time = ifft(Y .* W);
                
                % OCDM Demod
                demod_syms = dfnt(X_eq_time, N);
                
                % BER Count (Dinamik M ve k kullanımı)
                rx_syms = qamdemod(demod_syms, M, 'UnitAveragePower', true);
                rx_bits = de2bi(rx_syms, k, 'left-msb')';
                
                % Hata hesabı
                bit_errors = bit_errors + sum(data_bits ~= rx_bits(:));
                total_bits = total_bits + N*k;
                
            catch
                continue;
            end
        end
        
        BER_results(mod_idx, v_idx) = bit_errors / max(total_bits, 1);
        fprintf('BER = %.2e\n', BER_results(mod_idx, v_idx));
    end
end

%% --- PLOTTING ---
figure('Name', 'Mobility Robustness Comparison');
colors = {'b-o', 'r-s', 'g-^'}; % Farklı modülasyonlar için renkler
legend_entries = {};

for i = 1:length(M_list)
    semilogy(Velocity_List, BER_results(i,:), colors{i}, 'LineWidth', 2, 'MarkerSize', 8);
    hold on;
    legend_entries{end+1} = sprintf('%d-QAM', M_list(i));
end

grid on;
title(sprintf('BER vs Velocity (Fixed SNR = %d dB)', FIXED_SNR_dB));
xlabel('Velocity (km/h)');
ylabel('Bit Error Rate (BER)');
ylim([1e-5 1]);
xlim([0 500]);
legend(legend_entries, 'Location', 'SouthEast');

save('../SimulationResults/with_mobility_ocdm_ber.mat', 'BER_results', 'Velocity_List');

%% HELPER FUNCTIONS (IDFnT / DFnT)
function output = dfnt(input, N)
    m = 0:N-1;
    if mod(N, 2) == 0, theta1 = exp(-1j*pi/4) * exp(1j*pi/N * m.^2);
    else, theta1 = exp(-1j*pi/4) * exp(1j*pi/(4*N)) * exp(1j*pi/N * (m.^2 + m)); end
    n = 0:N-1;
    if mod(N, 2) == 0, theta2 = exp(1j*pi/N * n.^2);
    else, theta2 = exp(1j*pi/N * (n.^2 - n)); end
    output = (fft(input(:) .* theta1(:)) / sqrt(N)) .* theta2(:);
end

function output = idfnt(input, N)
    m = 0:N-1;
    if mod(N, 2) == 0, theta1 = exp(-1j*pi/4) * exp(1j*pi/N * m.^2);
    else, theta1 = exp(-1j*pi/4) * exp(1j*pi/(4*N)) * exp(1j*pi/N * (m.^2 + m)); end
    n = 0:N-1;
    if mod(N, 2) == 0, theta2 = exp(1j*pi/N * n.^2);
    else, theta2 = exp(1j*pi/N * (n.^2 - n)); end
    output = ifft(input(:) .* conj(theta2(:))) * sqrt(N) .* conj(theta1(:));
end