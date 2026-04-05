%% OFDM Transmitter and Receiver System with Pilot Subcarriers
% Preamble: Zadoff-Chu
% Pilot subcarriers for channel estimation and equalization
% MMSE Equalization. Also contains ZF.
% Monte Carlo Simulation added for accurate BER
% ISAC Sensing Module with Staggered Pilots (True Solution)

clear; close all; clc;

%% System Parameters
FFT_SIZE         = 512;                         % Choose: 64, 128, 256, 512
CP_LENGTH_FACTOR = 4;                          % Cyclic prefix length is FFT_SIZE / CP_LENGTH_FACTOR
CP_LENGTH        = FFT_SIZE / CP_LENGTH_FACTOR;

% Carrier allocation strategy: aim for a certain percentage of active carriers
ACTIVE_CARRIER_PERCENTAGE = 1;              % e.g., 100% of FFT_SIZE are active
TOTAL_ACTIVE_CARRIERS     = floor(FFT_SIZE * ACTIVE_CARRIER_PERCENTAGE);
if mod(TOTAL_ACTIVE_CARRIERS, 2) ~= 0
    TOTAL_ACTIVE_CARRIERS = TOTAL_ACTIVE_CARRIERS - 1; % Ensure even number for centering
end

PILOT_PERCENTAGE  = 0.125; % e.g., 12.5% of active carriers are pilots
NUM_PILOTS        = max(8, floor(TOTAL_ACTIVE_CARRIERS * PILOT_PERCENTAGE)); % At least 8 pilots
NUM_PILOTS        = NUM_PILOTS + mod(NUM_PILOTS, 2); % Ensure even number of pilots
NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;

% Ensure data carriers is a multiple of log2(ModOrderArr)
if NUM_DATA_CARRIERS <= 0
    error('Not enough data carriers. Adjust ACTIVE_CARRIER_PERCENTAGE or PILOT_PERCENTAGE.');
end

% *** MULTI-MODULATION ARRAY ***
ModOrderArr = [4, 16];  % Test multiple modulation orders

% Validate modulation orders
for ControlIndex = 1:length(ModOrderArr)
    BITS_PER_SYMBOL = log2(ModOrderArr(ControlIndex));
    if BITS_PER_SYMBOL ~= round(BITS_PER_SYMBOL)
        error('ModOrderArr(%d) = %d must be a power of 2.', ControlIndex, ModOrderArr(ControlIndex));
    end
end 

NUM_SYMBOLS     = 512;  % Number of OFDM symbols per Monte Carlo iteration
NUM_MONTE_CARLO = 50;  % Number of iterations per SNR to average noise
ZC_ROOT         = 25;   % Zadoff-Chu root index
SAMPLING_RATE   = 20e6; % Sampling rate in Hz (20 MHz)

% Pilot configuration
PILOT_VALUE = 1 + 1j; % BPSK pilot symbol (normalized)
PILOT_VALUE = PILOT_VALUE / abs(PILOT_VALUE);

%% Calculate Timing Parameters
T_sample           = 1 / SAMPLING_RATE;         % Sample period (seconds)
subcarrier_spacing = SAMPLING_RATE / FFT_SIZE;  % Subcarrier spacing (Hz)
T_useful           = FFT_SIZE * T_sample;       % Useful symbol duration (seconds)
T_cp               = CP_LENGTH * T_sample;      % Cyclic prefix duration (seconds)
T_symbol           = T_useful + T_cp;           % Total OFDM symbol duration (seconds)

%% Channel Parameters                  
PathDelays        = [0, 200, 500, 1200]*(1e-9); % Path delays in seconds. TR38.901 3GPP Urban Macro (UMa) NLOS channel model, Rel-15, 2018
PathPowerProfiles = [0, -4, -8, -12];           % Path power profile in dB

SpeedOfLight     = 3e8;                         % Speed of light in m/s
CarrierFrequency = 3.5e9;                       % 3.5 GHz Carrier Frequency
Lambda           = SpeedOfLight / CarrierFrequency;
%DopplerShift     = VelocityInKmh/3.6 * (CarrierFrequency / SpeedOfLight); % Doppler shift in Hz (0 for static scenario)
DopplerShift     = 0;                          % Doppler shift in Hz (0 for static scenario)

Sensing = true; % Set to true to enable ISAC Sensing module

rayleigh_chan = comm.RayleighChannel(...
    'SampleRate', 20e6, ...
    'PathDelays',PathDelays , ...                % Taps at 0, 200, 500, 1200 ns
    'AveragePathGains',PathPowerProfiles, ...    % Power profile (dB)
    'MaximumDopplerShift', DopplerShift, ...                % 0 Hz Doppler (simulates movement)
    'RandomStream', 'mt19937ar with seed', ...   % Corrected value
    'PathGainsOutputPort', false, ...
    'Seed', 22);                                 % Seed for reproducibility
SamplePeriod = 1 / SAMPLING_RATE;
CPPeriod   = CP_LENGTH * SamplePeriod;

CoherenceBandwidth = 1 / (2*max(PathDelays));
PilotSpacing       = (floor(1/PILOT_PERCENTAGE))*subcarrier_spacing;

if CoherenceBandwidth < PilotSpacing
    warning('Pilot spacing (%.2f kHz) exceeds estimated coherence bandwidth (%.2f kHz). Consider reducing pilot spacing.', PilotSpacing/1e3, CoherenceBandwidth/1e3);
    warning('This may lead to poor channel estimation and degraded performance. Recommended Pilot Spacing <= Coherence Bandwidth.');
    warning('You can adjust PILOT_PERCENTAGE or increase SAMPLING_RATE/FFT_SIZE to improve this.');
    exit;
end

if CPPeriod < max(PathDelays)
    warning('Cyclic Prefix duration (%.2f ns) is less than maximum channel delay (%.2f ns). Consider increasing CP length.', ...
        CPPeriod*1e9, max(PathDelays)*1e9);
end

%% Display System Parameters
fprintf('========== OFDM System Parameters ==========\n');
fprintf('Sampling Rate: %.2f MHz\n', SAMPLING_RATE/1e6);
fprintf('FFT Size: %d\n', FFT_SIZE);
fprintf('Modulation Orders: ');
fprintf('%d ', ModOrderArr);
fprintf('\n');
fprintf('Monte Carlo Iterations: %d\n', NUM_MONTE_CARLO);
fprintf('Symbols per Iteration: %d\n', NUM_SYMBOLS);
fprintf('\n--- Subcarrier Allocation ---\n');
fprintf('Subcarrier Spacing: %.2f kHz\n', subcarrier_spacing/1e3);
fprintf('CP Length: %d samples (%.2f us)\n', CP_LENGTH, CPPeriod*1e6);
fprintf('Total Active Carriers: %d\n', TOTAL_ACTIVE_CARRIERS); 
fprintf('Estimated Coherence Bandwidth: %.2f kHz\n', CoherenceBandwidth/1e3);
fprintf('Pilot Spacing: %.2f kHz\n', PilotSpacing/1e3);

%% Generate Pilot and Data Subcarrier Indices
center_offset = floor((FFT_SIZE - TOTAL_ACTIVE_CARRIERS)/2);
active_carriers = (center_offset + 1) : (center_offset + TOTAL_ACTIVE_CARRIERS);

% Remove DC carrier if present
if ismember(FFT_SIZE/2 + 1, active_carriers)
    active_carriers = setdiff(active_carriers, FFT_SIZE/2 + 1);
    TOTAL_ACTIVE_CARRIERS = length(active_carriers);
    NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;
    if NUM_DATA_CARRIERS <= 0
        error('Not enough data carriers after removing DC.');
    end
end

% Uniformly distribute pilots
pilot_indices_relative = round(linspace(1, TOTAL_ACTIVE_CARRIERS, NUM_PILOTS));
pilot_indices          = active_carriers(pilot_indices_relative);
data_indices           = setdiff(active_carriers, pilot_indices);

fprintf('FFT Size: %d\n', FFT_SIZE);
fprintf('Total Active Carriers: %d\n', TOTAL_ACTIVE_CARRIERS);
fprintf('Pilot Carriers: %d\n', NUM_PILOTS);
fprintf('Data Carriers: %d\n', NUM_DATA_CARRIERS);

%% Generate Zadoff-Chu Preamble
zc_sequence = generate_zadoff_chu(FFT_SIZE, ZC_ROOT);

%% BER Simulation Loop
SNR_range_dB = 0:2:30;

% Pre-allocate BER results matrix: rows = modulation orders, cols = SNR points
BER_results = zeros(length(ModOrderArr), length(SNR_range_dB));

% Variables to store for Sensing plot (Taken from the last iteration)
Sensing_Channel_Est = [];


fprintf('\nStarting BER Simulation (Monte Carlo)...\n');

% *** OUTER LOOP: Modulation Orders ***
for mod_idx = 1:length(ModOrderArr)
    CurrentModOrder = ModOrderArr(mod_idx);
    BITS_PER_SYMBOL = log2(CurrentModOrder);

    fprintf('\n========== Testing %d-QAM (Bits/Symbol: %d) ==========\n', ...
        CurrentModOrder, BITS_PER_SYMBOL);
    fprintf('Total Bits per SNR Point: %d\n', ...
        NUM_MONTE_CARLO * NUM_SYMBOLS * NUM_DATA_CARRIERS * BITS_PER_SYMBOL);

    % *** MIDDLE LOOP: SNR Points ***
    for snr_idx = 1:length(SNR_range_dB)
        current_SNR_dB = SNR_range_dB(snr_idx);
        current_snr_linear = 10^(current_SNR_dB/10);

        total_errors_snr = 0;
        total_bits_snr   = 0;

        % *** INNER LOOP: Monte Carlo Iterations ***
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

            %% Channel (Multipath + Sensing Interference + AWGN)
            % 1. Communication Multipath Channel
            tx_signal_faded = rayleigh_chan(tx_signal);

            % 2. SENSING INTERFERENCE (Radar Echoes) - NEW PART
            % Scenario 2: Static Channel with Echoes (4 Targets)
            
            target_ranges = [30, 80, 150, 300];      % Hedef mesafeleri (m)
            target_rcs_db = [-10, -5, -20, -15];     % Hedef gücü/zayıflaması (dB)
            c_light       = 3e8;
            fc_carrier    = 3.5e9;                   % Taşıyıcı frekansı (Faz hesabı için)
            
            echo_signal_total = zeros(size(tx_signal_faded));
            
            for t_idx = 1:length(target_ranges)
                % A. Gecikme Hesabı (Round Trip Delay)
                tau_sec = 2 * target_ranges(t_idx) / c_light;
                tau_samples = round(tau_sec * SAMPLING_RATE);
                
                % B. Genlik (Alpha) ve Faz (Phi) Hesabı
                alpha = 10^(target_rcs_db(t_idx)/20); 
                phi   = exp(-1j * 2 * pi * fc_carrier * tau_sec);
                
                % C. Sinyali Kaydır (x[n - D])
                % Orijinal (fading uygulanmamış) sinyali kaydırıyoruz
                if tau_samples < length(tx_signal)
                    x_delayed = [zeros(tau_samples, 1); tx_signal(1:end-tau_samples)];
                    echo_signal_total = echo_signal_total + (alpha * phi * x_delayed);
                end
            end
            
            % 3. Total Received Signal
            % y[n] = Comm_Signal (Faded) + Echoes + Noise
            rx_signal_no_noise = tx_signal_faded ; %+ echo_signal_total;

            % 4. Add Noise (AWGN)
            % 'measured' parametresi, ekolarla gücü artan sinyalin SNR'ını doğru ayarlar.
            rx_signal = awgn(rx_signal_no_noise, current_SNR_dB, 'measured');

            %% OFDM Receiver (ZF Equalization)
            [rx_symbols_matrix, timing_offset, preamble_corr, channel_est, H_interp] = ofdm_receiver_mmse(rx_signal, zc_sequence, FFT_SIZE, CP_LENGTH, data_indices, pilot_indices, PILOT_VALUE, NUM_SYMBOLS, current_snr_linear);

            %% Capture Data for Sensing (Last Iteration Only)
            % We capture the channel estimate from the highest SNR and last iteration for the clearest ISAC plot
            if mc_iter == NUM_MONTE_CARLO && snr_idx == length(SNR_range_dB) && mod_idx == 1
                Sensing_Channel_Est = channel_est;
            end

            %% QAM Demodulation
            rx_symbols_demod = rx_symbols_matrix(:);
            rx_bits = qamdemod(rx_symbols_demod, CurrentModOrder, 'OutputType', 'bit', 'UnitAveragePower', true);

            %% Accumulate Errors
            n_bits_to_compare = min(length(tx_bits), length(rx_bits));
            if n_bits_to_compare > 0
                [num_errors, ~] = biterr(tx_bits(1:n_bits_to_compare), rx_bits(1:n_bits_to_compare));
                total_errors_snr = total_errors_snr + num_errors;
                total_bits_snr   = total_bits_snr + n_bits_to_compare;
            end

        end
        % --- End Monte Carlo Loop ---

        % Calculate Average BER for this SNR and Modulation Order
        BER_results(mod_idx, snr_idx) = total_errors_snr / max(total_bits_snr, 1);

        fprintf('  SNR = %2d dB | BER = %.6e | Errors: %d / %d\n', ...
            current_SNR_dB, BER_results(mod_idx, snr_idx), total_errors_snr, total_bits_snr);

    end
    % --- End SNR Loop ---
end
% --- End Modulation Order Loop ---

fprintf('\nBER Simulation Complete.\n');

% save('../SimulationResultsMatFiles/no_mobility_with_echo_ofdm_ber.mat', 'BER_results', 'SNR_range_dB');

%% BER Plot - Multiple Modulation Orders
figure('Position', [100 100 1000 600]);
colors = {'b-o', 'r-s', 'g-^', 'm-d', 'c-*', 'k-x'};
legend_entries = cell(length(ModOrderArr), 1);

for mod_idx = 1:length(ModOrderArr)
    color_idx = mod(mod_idx-1, length(colors)) + 1;
    semilogy(SNR_range_dB, BER_results(mod_idx, :), colors{color_idx}, ...
        'LineWidth', 2, 'MarkerSize', 8);
    hold on;
    legend_entries{mod_idx} = sprintf('%d-QAM', ModOrderArr(mod_idx));
end

grid on;
xlabel('SNR (dB)', 'FontSize', 12);
ylabel('Bit Error Rate (BER)', 'FontSize', 12);
title(sprintf('BER vs SNR for Multiple Modulation Orders (MC: %d)', NUM_MONTE_CARLO), 'FontSize', 14);
legend(legend_entries, 'Location', 'southwest');
xlim([SNR_range_dB(1) SNR_range_dB(end)]);
ylim([1e-5 1]);

%% Visualization of the Last Realization (Restored)
% Store the last iteration variables for visualization
figure('Position', [100 100 1400 900]);

% Transmitted Constellation
subplot(3,3,1);
plot(real(tx_symbols), imag(tx_symbols), 'b.', 'MarkerSize', 8);
grid on; axis equal;
xlabel('In-Phase'); ylabel('Quadrature');
title(sprintf('Tx Constellation (%d-QAM)', CurrentModOrder));

% Received Constellation (After Equalization, Last Iteration)
subplot(3,3,2);
plot(real(rx_symbols_demod), imag(rx_symbols_demod), 'r.', 'MarkerSize', 8);
grid on; axis equal;
xlabel('In-Phase'); ylabel('Quadrature');
title(sprintf('Rx Constellation (SNR=%d dB)', current_SNR_dB));

% Preamble Correlation
subplot(3,3,3);
plot(abs(preamble_corr));
grid on;
xlabel('Sample Index'); ylabel('Correlation');
title('Preamble Correlation (Last Iter)');
hold on;
plot(timing_offset, abs(preamble_corr(timing_offset)), 'ro', 'MarkerSize', 10, 'LineWidth', 2);

% Transmitted Time Domain Signal (Skip Preamble)
subplot(3,3,4);
preamble_len = FFT_SIZE + CP_LENGTH;
start_plot = preamble_len + 1;
end_plot = min(start_plot + 1000, length(tx_signal));
plot(real(tx_signal(start_plot:end_plot)));
grid on;
xlabel('Sample (after preamble)'); ylabel('Amp');
title('Tx Signal (Time) - OFDM Symbols');

% Received Time Domain Signal (Skip Preamble)
subplot(3,3,5);
start_plot = max(1, timing_offset + preamble_len);
end_plot = min(start_plot + 1000, length(rx_signal));
plot(real(rx_signal(start_plot:end_plot)));
grid on;
xlabel('Sample (after sync)'); ylabel('Amp');
title('Rx Signal (Time) - OFDM Symbols');

% Channel Frequency Response
subplot(3,3,6);
if ~isempty(channel_est) && size(channel_est, 2) >= 1
    plot(pilot_indices, abs(channel_est(:,1)), 'ro-', 'LineWidth', 2, 'MarkerSize', 8);
    hold on;
    plot(data_indices, abs(H_interp(:,1)), 'b.-', 'LineWidth', 1.5);
    grid on;
    title('Channel Est (First Symbol)');
    legend('Pilots', 'Interpolated');
end

% Channel Estimation Heatmap
subplot(3,3,7);
if ~isempty(channel_est)
    imagesc(1:size(channel_est, 2), pilot_indices, abs(channel_est));
    colorbar;
    title('Pilot Estimates Magnitude');
end

% Interpolated Channel Heatmap
subplot(3,3,8);
if ~isempty(H_interp)
    imagesc(1:size(H_interp, 2), data_indices, abs(H_interp));
    colorbar;
    title('Interpolated Channel Magnitude');
end

% Frequency Domain Spectrum (First Symbol - Tx and Rx)
subplot(3,3,9);
% Transmitted
freq_symbol_tx = zeros(FFT_SIZE, 1);
if size(tx_symbols_matrix, 2) >= 1
    freq_symbol_tx(data_indices) = tx_symbols_matrix(:,1);
    freq_symbol_tx(pilot_indices) = PILOT_VALUE;
end
% Received
freq_symbol_rx = zeros(FFT_SIZE, 1);
if ~isempty(rx_symbols_matrix) && size(rx_symbols_matrix, 2) >= 1
    freq_symbol_rx(data_indices) = rx_symbols_matrix(:,1);
end
if ~isempty(channel_est) && size(channel_est, 2) >= 1
    freq_symbol_rx(pilot_indices) = channel_est(:,1) * PILOT_VALUE;
end

freq_axis = 1:FFT_SIZE;
stem(freq_axis, abs(freq_symbol_tx), 'b', 'LineWidth', 1.5, 'DisplayName', 'Tx');
hold on;
stem(freq_axis, abs(freq_symbol_rx), 'r', 'LineWidth', 1, 'DisplayName', 'Rx');
stem(pilot_indices, abs(freq_symbol_tx(pilot_indices)), 'go', 'LineWidth', 2, 'MarkerSize', 8, 'DisplayName', 'Pilots');
grid on;
legend('Location', 'best');
title(sprintf('Freq Domain (First Symbol)\nData: Random, Pilots: Fixed'));
xlim([1, FFT_SIZE]);

if Sensing
    %% --- ISAC SENSING IMPLEMENTATION ---
    % Sensing Starts here (MULTI-TARGET SOLUTION: STAGGERED PILOTS)

    fprintf('\n========== ISAC SENSING MODULE STARTED (MULTI-TARGET) ==========\n');

    %% 1. Sensing Parameters & Configuration
    N_Rx_Sensing    = 8;              % Number of Receive Antennas (ULA)
    d_lambda        = 0.5;            % Antenna spacing (lambda/2)
    Sensing_SNR     = 20;             % Sensing SNR (dB)
    NumberOfTargets = 4;              % HEDEF SAYISI ARTTIRILDI

    % --- Resolution Calculations ---
    B_total     = SAMPLING_RATE; 
    R_max_unamb = (SpeedOfLight * T_useful) / 2;    
    R_res       = SpeedOfLight / (2 * B_total);     

    T_frame     = NUM_SYMBOLS * T_symbol;
    v_max_unamb = Lambda / (2 * T_symbol);          
    v_res       = Lambda / (2 * T_frame);           

    deg_res     = rad2deg(Lambda / ((N_Rx_Sensing-1) * (d_lambda*Lambda)));

    fprintf('Sensing Limits:\n');
    fprintf('   Max Range:          %.2f m\n', R_max_unamb);
    fprintf('   Range Res:          %.2f m\n', R_res);
    fprintf('   Number of Targets:  %d\n', NumberOfTargets);

    %% 2. Generate Multiple Targets (STRICT 3D SEPARATION)
    % Fix: Enforce separation in Range AND Angle AND Velocity.
    % This ensures targets are physically resolvable by the 8-antenna system.

    NumberOfTargets = 4;

    % --- SEPARATION CONSTRAINTS ---
    % 1. Range: At least 3-4 bins (approx 25m) to prevent range leakage.
    min_sep_range = 25; 

    % 2. Angle: At least the Beamwidth (approx 15 deg for 8 antennas).
    %    If targets are closer than 15 deg, they merge into one blob.
    min_sep_angle = 15; 

    % 3. Velocity: At least 2 bins (approx 5 m/s)
    min_sep_vel   = 5;

    target_ranges     = zeros(1, NumberOfTargets);
    target_velocities = zeros(1, NumberOfTargets);
    target_angles     = zeros(1, NumberOfTargets);

    fprintf('\n--- GENERATING STRICTLY SEPARATED TARGETS (3D) ---\n');

    for t = 1:NumberOfTargets
        valid_target = false;
        attempts = 0;

        while ~valid_target && attempts < 5000
            % 1. Generate Candidates
            c_range = 20 + rand * 140;   % 20m - 160m
            c_vel   = 5  + rand * 35;    % 5m/s - 40m/s
            c_angle = 10 + rand * 70;    % 10 - 80 deg (Avoid edges)

            % 2. Check overlap with ALL previous targets
            too_close = false;
            if t > 1
                for p = 1:t-1
                    d_rng = abs(c_range - target_ranges(p));
                    d_ang = abs(c_angle - target_angles(p));
                    d_vel = abs(c_vel - target_velocities(p));

                    % RULE: "OR" Logic for Clean Test Bench
                    % We reject if it is close in Range OR close in Angle.
                    % This forces targets to be distributed sparsely in the whole scene.
                    % (Using '||' makes it very strict but guarantees clean plots)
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
            % Fallback strategy if random placement fails (Grid placement)
            warning('Strict separation hard to satisfy. Placing Target %d manually.', t);
            target_ranges(t)     = 30 + (t-1)*35; % Force 35m steps
            target_velocities(t) = 10 + (t-1)*5;
            target_angles(t)     = 15 + (t-1)*18; % Force 18 deg steps
        end

        fprintf(' Target %d -> Range: %.2fm | Vel: %.2fm/s | Ang: %.2fdeg\n', ...
            t, target_ranges(t), target_velocities(t), target_angles(t));
    end

    %% 3. Generate Sensing Signal (STAGGERED PILOT SIMULATION)
    % Summing signals from ALL targets.

    rx_sensing_grid = zeros(FFT_SIZE, NUM_SYMBOLS, N_Rx_Sensing); 
    noise_power_sensing = 10^(-Sensing_SNR/10);

    % Calculate Pilot Spacing
    pilot_step = floor(TOTAL_ACTIVE_CARRIERS / NUM_PILOTS);

    for sym_idx = 1:NUM_SYMBOLS

        % --- STAGGERING LOGIC ---
        shift_amount = mod(sym_idx - 1, pilot_step);
        current_pilot_indices_raw = pilot_indices + shift_amount;

        % Active carrier boundary check
        valid_mask = current_pilot_indices_raw <= max(active_carriers);
        current_pilot_indices = current_pilot_indices_raw(valid_mask);
        n_pilots_sym = length(current_pilot_indices);

        for p = 1:n_pilots_sym

            sc_idx_raw = current_pilot_indices(p);
            k = sc_idx_raw - 1; % 0-based FFT index

            % Frequency Mapping
            if k < FFT_SIZE/2
                freq_hz = k * subcarrier_spacing;
            else
                freq_hz = (k - FFT_SIZE) * subcarrier_spacing;
            end

            % --- SIGNAL SUMMATION (MULTI-TARGET) ---
            sig_sum_vec = zeros(N_Rx_Sensing, 1);

            for t = 1:NumberOfTargets
                % 1. Range Phase
                phase_range = exp(-1j * 2 * pi * freq_hz * (2 * target_ranges(t) / SpeedOfLight));

                % 2. Doppler Phase
                phase_doppler = exp(1j * 2 * pi * (2 * target_velocities(t) / Lambda) * ((sym_idx-1) * T_symbol));

                % 3. Steering Vector (Specific to Target t)
                sv_t = exp(-1j * 2 * pi * d_lambda * (0:N_Rx_Sensing-1)' * sind(target_angles(t)));

                % Accumulate Signal
                sig_sum_vec = sig_sum_vec + (PILOT_VALUE * phase_range * phase_doppler * sv_t);
            end

            % Add Noise once after summation
            noise = sqrt(noise_power_sensing/2) * (randn(N_Rx_Sensing, 1) + 1j*randn(N_Rx_Sensing, 1));

            rx_vec = sig_sum_vec + noise;

            % Fill Grid
            rx_sensing_grid(sc_idx_raw, sym_idx, :) = rx_vec;
        end
    end

    %% 4. Sensing Processing (3D-FFT on Sparse Matrix)

    % A. Demodulation
    H_grid = rx_sensing_grid ./ PILOT_VALUE; 
    H_grid(rx_sensing_grid == 0) = 0;

    % B. Range Processing (IFFT)
    range_profile = ifft(H_grid, FFT_SIZE, 1); 

    % C. Doppler Processing (FFT)
    doppler_profile = fft(range_profile, NUM_SYMBOLS, 2);

    % D. Angle Processing (FFT)
    N_Angle_FFT = 1024; 
    angle_profile = fft(doppler_profile, N_Angle_FFT, 3);
    angle_profile = fftshift(angle_profile, 3); 

    % Power Cube
    radar_cube = abs(angle_profile).^2;

    %% 5. Detection (ROBUST Range-Doppler Masking)
    % Fix: Instead of a 3D block mask, we mask the ENTIRE Angle domain 
    % for the detected Range-Velocity bin. This prevents detecting 
    % angle sidelobes of the same target as new targets.

    est_ranges = zeros(1, NumberOfTargets);
    est_vels   = zeros(1, NumberOfTargets);
    est_angs   = zeros(1, NumberOfTargets);

    temp_cube = radar_cube; % Processing copy
    u_axis = linspace(-1, 1, N_Angle_FFT);

    % --- MASKING PARAMETERS ---
    % Keep Range/Vel tight, but we will kill ALL angles for that R-V.
    rng_mask_bins = 2;   % +/- 2 bins
    vel_mask_bins = 2;   % +/- 2 bins

    fprintf('\n--- ESTIMATED TARGET PARAMETERS (FINAL ROBUST) ---\n');

    for t = 1:NumberOfTargets
        % 1. Find the global maximum
        [max_val, max_idx_linear] = max(temp_cube(:));
        [idx_rng, idx_vel, idx_ang] = ind2sub(size(temp_cube), max_idx_linear);

        % 2. Convert to Physical Units
        r_val = (idx_rng - 1) * R_res;
        v_val = (idx_vel - 1) * v_res;

        est_u = u_axis(idx_ang);
        if abs(est_u) > 1, est_u = sign(est_u); end
        a_val = abs(asind(est_u)); 
        
        % 3. Store Results
        est_ranges(t) = r_val;
        est_vels(t)   = v_val;
        est_angs(t)   = a_val;
        
        fprintf(' Est Target %d -> Range: %.2fm | Vel: %.2fm/s | Ang: %.2fdeg\n', ...
            t, r_val, v_val, a_val);
        
        % 4. AGGRESSIVE MASKING (The Fix)
        % Define the Range-Velocity area of the detected target
        r_min = max(1, idx_rng - rng_mask_bins);
        r_max = min(FFT_SIZE, idx_rng + rng_mask_bins);
        
        v_min = max(1, idx_vel - vel_mask_bins);
        v_max = min(NUM_SYMBOLS, idx_vel + vel_mask_bins);
        
        % CRITICAL CHANGE: 
        % Instead of masking only specific angles (which leaves sidelobes),
        % we zero out ALL ANGLES (:) for this Range-Velocity region.
        % We can do this because we ensured targets are separated in R-V in Step 2.
        temp_cube(r_min:r_max, v_min:v_max, :) = 0; 
    end

    %% 6. Plotting (3 Subplots)
    figure('Position', [50, 50, 1500, 500], 'Name', 'ISAC Multi-Target Verification');

    % 1. Range vs Angle
    subplot(1, 3, 1);
    plot(target_ranges, target_angles, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
    plot(est_ranges, est_angs, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
    grid on; xlabel('Range (m)', 'FontWeight', 'bold'); ylabel('Angle (deg)', 'FontWeight', 'bold');
    legend('Location', 'best'); title('Range vs Angle');
    xlim([0 max([target_ranges, est_ranges])+20]); ylim([0 max([target_angles, est_angs])+20]);

    % 2. Range vs Velocity
    subplot(1, 3, 2);
    plot(target_ranges, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
    plot(est_ranges, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
    grid on; xlabel('Range (m)', 'FontWeight', 'bold'); ylabel('Velocity (m/s)', 'FontWeight', 'bold');
    legend('Location', 'best'); title('Range vs Velocity');
    xlim([0 max([target_ranges, est_ranges])+20]); ylim([0 max([target_velocities, est_vels])+10]);

    % 3. Angle vs Velocity (REQUESTED ADDITION)
    subplot(1, 3, 3);
    plot(target_angles, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
    plot(est_angs, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
    grid on; xlabel('Angle (deg)', 'FontWeight', 'bold'); ylabel('Velocity (m/s)', 'FontWeight', 'bold');
    legend('Location', 'best'); title('Angle vs Velocity');
    xlim([0 90]); ylim([0 max([target_velocities, est_vels])+10]);

    fprintf('\nSensing Module Complete.\n');

    %% Ambiguity Function (Theoretical & Corrected for Frame Doppler)
    % Generates the theoretical Point Spread Function based on Report Eqs.

    fprintf('\n--- Ambiguity Function Analysis (Theoretical Frame-Based) ---\n');

    % --- 1. Menzil Kesiti (Range Cut - Zero Doppler) ---
    % Bu kısım Pilot yapınızın (Comb) yarattığı Grating Lobe'ları gösterir.

    % Frekans düzleminde SADECE PİLOTLARI yerleştir (Data = 0)
    Tx_Freq_Symbol = zeros(FFT_SIZE, 1);
    Tx_Freq_Symbol(pilot_indices) = PILOT_VALUE; 

    % Zaman düzlemine geç (Tek sembolün otokorelasyonu yeterlidir)
    x_t = ifft(Tx_Freq_Symbol, FFT_SIZE);

    % Otokorelasyon
    [AF_Range_Raw, lags] = xcorr(x_t, x_t);
    AF_Range = abs(AF_Range_Raw);

    % Normalizasyon (dB)
    AF_Range = AF_Range / max(AF_Range);
    AF_Range_dB = 20*log10(AF_Range + 1e-12);

    % Ekseni Metreye Çevir
    Range_Axis_m = (lags * T_sample * SpeedOfLight) / 2;


    % --- 2. Doppler Kesiti (Doppler Cut - Zero Delay) ---
    % DÜZELTME: Tek sembol yerine Rapor Denklemi (7) kullanılarak
    % M adet sembolün (Frame) kümülatif Doppler cevabı çizilir.

    % Hız Eksenini Oluştur (km/h)
    v_sweep_kmh = linspace(-1000, 1000, 2000); 
    v_sweep_ms  = v_sweep_kmh / 3.6;

    % Doppler Frekansına Çevir: nu = 2*v/lambda
    nu = (2 * v_sweep_ms) / Lambda;

    % Rapor Denklemi (7): |sin(pi*M*nu*Tsym) / sin(pi*nu*Tsym)|
    % Bu, M adet sembolün toplam Doppler cevabıdır.
    M = NUM_SYMBOLS; % Sembol sayısı (Örn: 512)
    numerator   = sin(pi * M * nu * T_symbol);
    denominator = sin(pi * nu * T_symbol);

    % 0/0 Belirsizliğini (L'Hopital) çözmek için:
    % nu -> 0 iken Limit = M olur.
    AF_Doppler_Mag = abs(numerator ./ (denominator + 1e-12)); 
    AF_Doppler_Mag(abs(nu) < 1e-6) = M; % DC noktasını düzelt

    % Normalizasyon (dB)
    AF_Doppler_Mag = AF_Doppler_Mag / max(AF_Doppler_Mag);
    AF_Doppler_dB  = 20*log10(AF_Doppler_Mag + 1e-12);


    % --- 3. Çizdirme ---

    figure('Position', [100, 100, 1200, 500], 'Name', 'Theoretical Ambiguity Function (Corrected)');

    % --- Doppler Kesiti ---
    subplot(1, 2, 1);
    plot(v_sweep_kmh, AF_Doppler_dB, 'LineWidth', 1.5);
    grid on;
    xlabel('Velocity (km/h)', 'FontSize', 12, 'FontWeight', 'bold');
    ylabel('|\chi(0, \nu)| (dB)', 'FontSize', 12, 'FontWeight', 'bold');
    title(['Doppler Cut (M = ' num2str(M) ' Symbols)'], 'FontSize', 13);
    ylim([-60 0]); 
    xlim([-1000 1000]);
    % Referans resimdeki o "sinc" şekli artık çıkacaktır.

    % --- Menzil Kesiti ---
    subplot(1, 2, 2);
    plot(Range_Axis_m, AF_Range_dB, 'LineWidth', 1.5);
    grid on;
    xlabel('Range (m)', 'FontSize', 12, 'FontWeight', 'bold');
    ylabel('|\chi(\tau, 0)| (dB)', 'FontSize', 12, 'FontWeight', 'bold');
    title('Range Cut (Sparse Pilots)', 'FontSize', 13);
    ylim([-60 0]);
    xlim([-2000 2000]); % Grating Lobe'ları görebilmek için zoom

    fprintf('Teorik Ambiguity Function (Doppler Düzeltmeli) çizildi.\n');
    fprintf('Doppler grafiği artık M sembollük bir çerçevenin hassasiyetini yansıtıyor.\n');

    save_folder = 'simulation_plots';

    if ~exist(save_folder, 'dir')
        mkdir(save_folder);
    end

    figs = findall(0, 'Type', 'figure');

    for k = 1:length(figs)
        fig = figs(k);
        fig_id = fig.Number;

        filename = fullfile(save_folder, ...
            sprintf('figure_%d.png', fig_id));

        exportgraphics(fig, filename, 'Resolution', 300);
    end
end

%% Functions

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

    % Synchronization (Same as before)
    preamble_freq = zeros(fft_size, 1);
    preamble_len = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);

    % Cross-correlation
    preamble_corr = zeros(length(rx_signal) - length(preamble_time) + 1, 1);
    for i = 1:length(preamble_corr)
        if i + length(preamble_time) - 1 <= length(rx_signal)
            segment = rx_signal(i:i+length(preamble_time)-1);
            preamble_corr(i) = abs(sum(segment .* conj(preamble_time)));
        end
    end
    [~, timing_offset] = max(abs(preamble_corr));

    % Processing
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

            % 2. Interpolation (Switch to 'spline' or 'pchip' for better curve fitting)
            % 'linear' cuts corners in deep fades; 'spline' is smoother.
            H_interp_all(:, actual_processed_symbols + 1) = interp1(pilot_indices, channel_est_all(:, actual_processed_symbols + 1), data_indices, 'spline', 'extrap'); 

            % 3. Equalization (Switch to MMSE)
            rx_symbols_raw = freq_symbol(data_indices);
            H_est = H_interp_all(:, actual_processed_symbols + 1);
            
            % --- MMSE EQUALIZER ---
            % Formula: Rx * conj(H) / (|H|^2 + 1/SNR)
            % This prevents dividing by zero when H is small.
            term_numerator = rx_symbols_raw .* conj(H_est);
            term_denominator = (abs(H_est).^2 + (1 / snr_linear));
            
            rx_symbols_matrix_all(:, actual_processed_symbols + 1) = term_numerator ./ term_denominator;
            % ----------------------

            actual_processed_symbols = actual_processed_symbols + 1;
        else
            break;
        end
    end

    rx_symbols_matrix = rx_symbols_matrix_all(:, 1:actual_processed_symbols);
    channel_est = channel_est_all(:, 1:actual_processed_symbols);
    H_interp = H_interp_all(:, 1:actual_processed_symbols);
end

function [rx_symbols_matrix, timing_offset, preamble_corr, channel_est, H_interp] = ofdm_receiver(rx_signal, preamble, fft_size, cp_length, data_indices, pilot_indices, pilot_value, num_symbols)

    % Synchronization using preamble correlation
    preamble_freq = zeros(fft_size, 1);
    preamble_len = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);

    % Cross-correlation for timing synchronization
    preamble_corr = zeros(length(rx_signal) - length(preamble_time) + 1, 1);
    for i = 1:length(preamble_corr)
        if i + length(preamble_time) - 1 <= length(rx_signal)
            segment = rx_signal(i:i+length(preamble_time)-1);
            preamble_corr(i) = abs(sum(segment .* conj(preamble_time)));
        else
            preamble_corr(i) = 0;
        end
    end

    % Find peak correlation
    [~, timing_offset] = max(abs(preamble_corr));

    % Extract OFDM symbols after preamble
    symbol_length = fft_size + cp_length;
    start_idx = timing_offset + length(preamble_time);

    num_pilots = length(pilot_indices);
    num_data = length(data_indices);

    channel_est_all = zeros(num_pilots, num_symbols);
    H_interp_all = zeros(num_data, num_symbols);
    rx_symbols_matrix_all = zeros(num_data, num_symbols);

    actual_processed_symbols = 0;

    % Process each OFDM symbol
    for sym_idx = 1:num_symbols
        current_symbol_start_cp = start_idx + (sym_idx-1) * symbol_length;
        symbol_start_useful = current_symbol_start_cp + cp_length;

        if (symbol_start_useful + fft_size - 1) <= length(rx_signal)
            time_symbol = rx_signal(symbol_start_useful : symbol_start_useful + fft_size - 1);
            freq_symbol = fft(time_symbol, fft_size);

            % Extract pilot subcarriers for channel estimation
            rx_pilots = freq_symbol(pilot_indices);
            channel_est_all(:, actual_processed_symbols + 1) = rx_pilots / pilot_value;

            % Interpolate channel estimates for data subcarriers
            H_interp_all(:, actual_processed_symbols + 1) = interp1(pilot_indices, ...
                channel_est_all(:, actual_processed_symbols + 1), data_indices, 'linear', 'extrap');

            % Extract and equalize data subcarriers
            rx_symbols_raw = freq_symbol(data_indices);
            H_interp_safe = H_interp_all(:, actual_processed_symbols + 1);
            H_interp_safe(abs(H_interp_safe) < 1e-6) = 1e-6;
            rx_symbols_matrix_all(:, actual_processed_symbols + 1) = rx_symbols_raw ./ H_interp_safe;

            actual_processed_symbols = actual_processed_symbols + 1;
        else
            break;
        end
    end

    % Trim results to actual processed symbols
    rx_symbols_matrix = rx_symbols_matrix_all(:, 1:actual_processed_symbols);
    channel_est = channel_est_all(:, 1:actual_processed_symbols);
    H_interp = H_interp_all(:, 1:actual_processed_symbols);
end