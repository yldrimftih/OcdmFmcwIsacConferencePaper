%% OFDM Mobility Robustness Simulation (BER vs Velocity)
% Preamble: Zadoff-Chu
% Pilot subcarriers: Standard Comb Type (Interleaved with Data)
% Equalization: MMSE with Linear Interpolation
% Scenario: High SNR, Variable Velocity (0 - 500 km/h)

clear; close all; clc;

%% System Parameters
FFT_SIZE         = 512;                         
CP_LENGTH_FACTOR = 4;                          
CP_LENGTH        = FFT_SIZE / CP_LENGTH_FACTOR;

% Carrier allocation strategy
ACTIVE_CARRIER_PERCENTAGE = 1;              
TOTAL_ACTIVE_CARRIERS     = floor(FFT_SIZE * ACTIVE_CARRIER_PERCENTAGE);
if mod(TOTAL_ACTIVE_CARRIERS, 2) ~= 0
    TOTAL_ACTIVE_CARRIERS = TOTAL_ACTIVE_CARRIERS - 1; 
end

PILOT_PERCENTAGE  = 0.2; 
NUM_PILOTS        = max(8, floor(TOTAL_ACTIVE_CARRIERS * PILOT_PERCENTAGE)); 
NUM_PILOTS        = NUM_PILOTS + mod(NUM_PILOTS, 2); 
NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;

if NUM_DATA_CARRIERS <= 0
    error('Not enough data carriers.');
end

% *** MODULATION SETUP ***
ModOrderArr = [4, 16];  % QPSK ve 16-QAM

for ControlIndex = 1:length(ModOrderArr)
    BITS_PER_SYMBOL = log2(ModOrderArr(ControlIndex));
    if BITS_PER_SYMBOL ~= round(BITS_PER_SYMBOL)
        error('ModOrderArr must be power of 2.');
    end
end 

NUM_SYMBOLS     = 100;  % Symbols per frame
NUM_MONTE_CARLO = 100;  % Iterations
ZC_ROOT         = 25;   
SAMPLING_RATE   = 20e6; 

% Pilot configuration
PILOT_VALUE = 1 + 1j; 
PILOT_VALUE = PILOT_VALUE / abs(PILOT_VALUE);

%% Calculate Timing Parameters
T_sample           = 1 / SAMPLING_RATE;         
subcarrier_spacing = SAMPLING_RATE / FFT_SIZE;  
T_useful           = FFT_SIZE * T_sample;       
T_cp               = CP_LENGTH * T_sample;      
T_symbol           = T_useful + T_cp;           

%% --- MOBILITY SIMULATION SETUP ---
FIXED_SNR_dB  = 25;           % Yüksek Sabit SNR
Velocity_List = 0:50:500;     % Hız Değişkeni (X Ekseni)
CarrierFreq   = 3.5e9; 

% OCDM ile Aynı Zorlu Kanal Profili
PathDelays        = [0, 0.2e-6, 0.5e-6, 1.2e-6]; 
PathPowerProfiles = [0, -1, -2, -3]; % Strong Echoes

SamplePeriod = 1 / SAMPLING_RATE;
CPPeriod   = CP_LENGTH * SamplePeriod;

% Parameter Checks
CoherenceBandwidth = 1 / (2*max(PathDelays));
PilotSpacing       = (floor(1/PILOT_PERCENTAGE))*subcarrier_spacing;

if CoherenceBandwidth < PilotSpacing
    warning('Pilot spacing exceeds coherence bandwidth.');
end

%% Display System Parameters
fprintf('========== OFDM Mobility Robustness ==========\n');
fprintf('Fixed SNR: %d dB\n', FIXED_SNR_dB);
fprintf('Modulations: %s\n', num2str(ModOrderArr));
fprintf('Speed Range: %d - %d km/h\n', min(Velocity_List), max(Velocity_List));
fprintf('Subcarrier Spacing: %.2f kHz\n', subcarrier_spacing/1e3);

%% Generate Pilot and Data Subcarrier Indices
center_offset = floor((FFT_SIZE - TOTAL_ACTIVE_CARRIERS)/2);
active_carriers = (center_offset + 1) : (center_offset + TOTAL_ACTIVE_CARRIERS);

if ismember(FFT_SIZE/2 + 1, active_carriers)
    active_carriers = setdiff(active_carriers, FFT_SIZE/2 + 1);
    TOTAL_ACTIVE_CARRIERS = length(active_carriers);
    NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;
end

pilot_indices_relative = round(linspace(1, TOTAL_ACTIVE_CARRIERS, NUM_PILOTS));
pilot_indices          = active_carriers(pilot_indices_relative);
data_indices           = setdiff(active_carriers, pilot_indices);

%% Generate Zadoff-Chu Preamble
zc_sequence = generate_zadoff_chu(FFT_SIZE, ZC_ROOT);

%% --- MAIN SIMULATION LOOPS ---

% Result Matrix: [Modulation x Velocity]
BER_results = zeros(length(ModOrderArr), length(Velocity_List));

fprintf('\nStarting Mobility Simulation...\n');

% 1. Modulation Loop
for mod_idx = 1:length(ModOrderArr)
    CurrentModOrder = ModOrderArr(mod_idx);
    BITS_PER_SYMBOL = log2(CurrentModOrder);
    
    fprintf('\n--- Testing %d-QAM ---\n', CurrentModOrder);
    
    % 2. VELOCITY LOOP (Changed from SNR Loop)
    for v_idx = 1:length(Velocity_List)
        
        current_vel_kmh = Velocity_List(v_idx);
        
        % Calculate Doppler for this speed step
        VelocityMs   = (current_vel_kmh * 1000) / 3600;
        DopplerShift = (CarrierFreq * VelocityMs) / 3e8;
        
        fprintf('  Speed: %3d km/h (Doppler: %.1f Hz)... ', current_vel_kmh, DopplerShift);
        
        % Create Channel with NEW Doppler
        rayleigh_chan = comm.RayleighChannel(...
            'SampleRate', SAMPLING_RATE, ...
            'PathDelays', PathDelays, ...
            'AveragePathGains', PathPowerProfiles, ...
            'MaximumDopplerShift', DopplerShift, ... % Dynamic Doppler
            'RandomStream', 'mt19937ar with seed', ...
            'PathGainsOutputPort', false, ...
            'Seed', 22);
        
        total_errors_vel = 0;
        total_bits_vel   = 0;

        % 3. Monte Carlo Loop
        for mc_iter = 1:NUM_MONTE_CARLO
            
            reset(rayleigh_chan);
            
            %% Generate Random Data Bits
            num_bits = NUM_DATA_CARRIERS * NUM_SYMBOLS * BITS_PER_SYMBOL;
            tx_bits  = randi([0 1], num_bits, 1);

            %% QAM Modulation
            tx_symbols = qammod(tx_bits, CurrentModOrder, 'InputType', 'bit', 'UnitAveragePower', true);
            tx_symbols_matrix = reshape(tx_symbols, NUM_DATA_CARRIERS, NUM_SYMBOLS);

            %% OFDM Transmitter
            tx_signal = ofdm_transmitter(tx_symbols_matrix, zc_sequence, FFT_SIZE, CP_LENGTH, data_indices, pilot_indices, PILOT_VALUE);

            %% Channel (High Mobility)
            tx_signal_faded = rayleigh_chan(tx_signal);
            
            % Add AWGN (Fixed SNR)
            rx_signal = awgn(tx_signal_faded, FIXED_SNR_dB, 'measured');
            current_snr_linear = 10^(FIXED_SNR_dB/10);

            %% OFDM Receiver (MMSE)
            [rx_symbols_matrix, ~, ~, ~, ~] = ofdm_receiver_mmse(rx_signal, zc_sequence, FFT_SIZE, CP_LENGTH, data_indices, pilot_indices, PILOT_VALUE, NUM_SYMBOLS, current_snr_linear);
            
            %% QAM Demodulation
            rx_symbols_demod = rx_symbols_matrix(:);
            rx_bits = qamdemod(rx_symbols_demod, CurrentModOrder, 'OutputType', 'bit', 'UnitAveragePower', true);

            %% Accumulate Errors
            n_bits_to_compare = min(length(tx_bits), length(rx_bits));
            if n_bits_to_compare > 0
                [num_errors, ~] = biterr(tx_bits(1:n_bits_to_compare), rx_bits(1:n_bits_to_compare));
                total_errors_vel = total_errors_vel + num_errors;
                total_bits_vel   = total_bits_vel + n_bits_to_compare;
            end

        end
        % --- End Monte Carlo ---

        % Store BER
        BER_results(mod_idx, v_idx) = total_errors_vel / max(total_bits_vel, 1);
        fprintf('BER = %.2e\n', BER_results(mod_idx, v_idx));

    end
    % --- End Velocity Loop ---
end
% --- End Modulation Loop ---

fprintf('\nMobility Simulation Complete.\n');

% Save results
%save('../SimulationResults/ofdm_mobility_ber.mat', 'BER_results', 'Velocity_List');

%% BER Plot - BER vs Velocity
figure('Position', [100 100 1000 600]);
colors = {'r-s', 'b-o', 'g-^', 'm-d'}; % Renkler

for mod_idx = 1:length(ModOrderArr)
    semilogy(Velocity_List, BER_results(mod_idx, :), colors{mod_idx}, ...
        'LineWidth', 2, 'MarkerSize', 8, 'DisplayName', sprintf('OFDM %d-QAM', ModOrderArr(mod_idx)));
    hold on;
end

grid on;
xlabel('Velocity (km/h)', 'FontSize', 12);
ylabel('Bit Error Rate (BER)', 'FontSize', 12);
title(sprintf('OFDM Mobility Robustness (Fixed SNR = %d dB)', FIXED_SNR_dB), 'FontSize', 14);
legend('Location', 'SouthEast');
xlim([0 500]);
ylim([1e-5 1]);
hold off;

save('../SimulationResults/with_mobility_ofdm_ber.mat', 'BER_results', 'Velocity_List');
%% Functions (UNCHANGED)

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1)';
    zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
end

function tx_signal = ofdm_transmitter(data_symbols, preamble, fft_size, cp_length, data_indices, pilot_indices, pilot_value)
    num_symbols = size(data_symbols, 2);
    
    % Preamble
    preamble_freq = zeros(fft_size, 1);
    preamble_len = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);
    preamble_with_cp = [preamble_time(end-cp_length+1:end); preamble_time];
    
    tx_signal = preamble_with_cp;
    
    for sym_idx = 1:num_symbols
        freq_symbol = zeros(fft_size, 1);
        freq_symbol(data_indices) = data_symbols(:, sym_idx);
        freq_symbol(pilot_indices) = pilot_value;
        
        time_symbol = ifft(freq_symbol, fft_size);
        ofdm_symbol = [time_symbol(end-cp_length+1:end); time_symbol];
        tx_signal = [tx_signal; ofdm_symbol];
    end
end

function [rx_symbols_matrix, timing_offset, preamble_corr, channel_est, H_interp] = ofdm_receiver_mmse(rx_signal, preamble, fft_size, cp_length, data_indices, pilot_indices, pilot_value, num_symbols, snr_linear) 

    % Synchronization
    preamble_freq = zeros(fft_size, 1);
    preamble_len = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);

    preamble_corr = zeros(length(rx_signal) - length(preamble_time) + 1, 1);
    for i = 1:length(preamble_corr)
        if i + length(preamble_time) - 1 <= length(rx_signal)
            segment = rx_signal(i:i+length(preamble_time)-1);
            preamble_corr(i) = abs(sum(segment .* conj(preamble_time)));
        end
    end
    [~, timing_offset] = max(abs(preamble_corr));

    symbol_length = fft_size + cp_length;
    start_idx = timing_offset + length(preamble_time);

    num_pilots = length(pilot_indices);
    num_data = length(data_indices);

    channel_est_all = zeros(num_pilots, num_symbols);
    H_interp_all = zeros(num_data, num_symbols);
    rx_symbols_matrix_all = zeros(num_data, num_symbols);
    actual_processed_symbols = 0;

    for sym_idx = 1:num_symbols
        current_symbol_start_cp = start_idx + (sym_idx-1) * symbol_length;
        symbol_start_useful = current_symbol_start_cp + cp_length;

        if (symbol_start_useful + fft_size - 1) <= length(rx_signal)
            time_symbol = rx_signal(symbol_start_useful : symbol_start_useful + fft_size - 1);
            freq_symbol = fft(time_symbol, fft_size);

            % 1. Channel Estimation (LS on Pilots)
            rx_pilots = freq_symbol(pilot_indices);
            channel_est_all(:, actual_processed_symbols + 1) = rx_pilots / pilot_value;

            % 2. Interpolation (Linear is standard for OFDM)
            H_interp_all(:, actual_processed_symbols + 1) = interp1(pilot_indices, channel_est_all(:, actual_processed_symbols + 1), data_indices, 'linear', 'extrap'); 

            % 3. Equalization (MMSE)
            rx_symbols_raw = freq_symbol(data_indices);
            H_est = H_interp_all(:, actual_processed_symbols + 1);
            
            term_numerator = rx_symbols_raw .* conj(H_est);
            term_denominator = (abs(H_est).^2 + (1 / snr_linear));
            
            rx_symbols_matrix_all(:, actual_processed_symbols + 1) = term_numerator ./ term_denominator;

            actual_processed_symbols = actual_processed_symbols + 1;
        else
            break;
        end
    end

    rx_symbols_matrix = rx_symbols_matrix_all(:, 1:actual_processed_symbols);
    channel_est = channel_est_all(:, 1:actual_processed_symbols);
    H_interp = H_interp_all(:, 1:actual_processed_symbols);
end