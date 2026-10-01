%% OFDM baseline -- BER vs. velocity (Scenario 2)
% Derived from OfdmBaseSimulationVelocityVsBer.m
%
% Differences w.r.t. the original script:
%   1) The channel uses the global random stream, so every frame sees a new
%      Rayleigh realization. The original used 'mt19937ar with seed' with a fixed
%      Seed and reset() per frame, which repeats one single channel realization.
%   2) Channel profile taken from Table I ([0 -4 -8 -12] dB at 0/200/500/1200 ns).
%   3) Preamble correlation via xcorr (same result, much faster).
%
% Pilot structure: uniform comb at 12.5% (Table I), DFT-based interpolation
% and MMSE equalization.

clear; close all; clc;

%% System parameters
FFT_SIZE         = 512;
CP_LENGTH_FACTOR = 4;
CP_LENGTH        = FFT_SIZE / CP_LENGTH_FACTOR;

ACTIVE_CARRIER_PERCENTAGE = 1;
TOTAL_ACTIVE_CARRIERS     = floor(FFT_SIZE * ACTIVE_CARRIER_PERCENTAGE);
if mod(TOTAL_ACTIVE_CARRIERS, 2) ~= 0
    TOTAL_ACTIVE_CARRIERS = TOTAL_ACTIVE_CARRIERS - 1;
end

PILOT_PERCENTAGE  = 0.125;   % Table I: comb, 12.5%
NUM_PILOTS        = max(8, floor(TOTAL_ACTIVE_CARRIERS * PILOT_PERCENTAGE));
NUM_PILOTS        = NUM_PILOTS + mod(NUM_PILOTS, 2);
NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;

ModOrderArr     = [4, 16];
NUM_SYMBOLS     = 50;    % shorter frames...
NUM_MONTE_CARLO = 500;  % channel realizations per point
ZC_ROOT         = 25;
SAMPLING_RATE   = 20e6;      % Table I: 20 MHz, 512 subcarriers

PILOT_VALUE = (1 + 1j) / abs(1 + 1j);

%% Mobility setup
FIXED_SNR_dB  = 25;
Velocity_List = 0:50:500;
CarrierFreq   = 3.5e9;
SpeedOfLight  = 3e8;

%% Channel (Table I)
PathDelays        = [0, 200, 500, 1200]*(1e-9);
PathPowerProfiles = [0, -4, -8, -12];
SIG_POW           = sum(10.^(PathPowerProfiles/10));   % E|H_k|^2 (Table I paths)

%% Subcarrier allocation
center_offset   = floor((FFT_SIZE - TOTAL_ACTIVE_CARRIERS)/2);
active_carriers = (center_offset + 1) : (center_offset + TOTAL_ACTIVE_CARRIERS);

if ismember(FFT_SIZE/2 + 1, active_carriers)
    active_carriers = setdiff(active_carriers, FFT_SIZE/2 + 1);
    TOTAL_ACTIVE_CARRIERS = length(active_carriers);
    NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;
end

PILOT_STRIDE  = FFT_SIZE / NUM_PILOTS;          % 8 subcarriers
pilot_indices = 2 : PILOT_STRIDE : FFT_SIZE;    % uniform comb, skips the DC bin
pilot_indices = intersect(pilot_indices, active_carriers);
data_indices           = setdiff(active_carriers, pilot_indices);

zc_sequence = generate_zadoff_chu(FFT_SIZE, ZC_ROOT);

BER_results = zeros(length(ModOrderArr), length(Velocity_List));

fprintf('========== MOBILITY (Scenario 2), OFDM ==========\n');
fprintf('Fixed SNR: %d dB\n', FIXED_SNR_dB);

rng(22);

for mod_idx = 1:length(ModOrderArr)
    CurrentModOrder = ModOrderArr(mod_idx);
    BITS_PER_SYMBOL = log2(CurrentModOrder);
    fprintf('\n--- %d-QAM ---\n', CurrentModOrder);

    for v_idx = 1:length(Velocity_List)
        v_kmh        = Velocity_List(v_idx);
        DopplerShift = (v_kmh/3.6) * CarrierFreq / SpeedOfLight;

        rayleigh_chan = comm.RayleighChannel(...
            'SampleRate', SAMPLING_RATE, ...
            'PathDelays', PathDelays, ...
            'AveragePathGains', PathPowerProfiles, ...
            'MaximumDopplerShift', DopplerShift, ...
            'PathGainsOutputPort', false);

        total_errors = 0;
        total_bits   = 0;
        snr_linear   = 10^(FIXED_SNR_dB/10);

        for mc_iter = 1:NUM_MONTE_CARLO
            reset(rayleigh_chan);

            num_bits          = NUM_DATA_CARRIERS * NUM_SYMBOLS * BITS_PER_SYMBOL;
            tx_bits           = randi([0 1], num_bits, 1);
            tx_symbols        = qammod(tx_bits, CurrentModOrder, 'InputType', 'bit', 'UnitAveragePower', true);
            tx_symbols_matrix = reshape(tx_symbols, NUM_DATA_CARRIERS, NUM_SYMBOLS);

            tx_signal = ofdm_transmitter(tx_symbols_matrix, zc_sequence, FFT_SIZE, CP_LENGTH, ...
                                         data_indices, pilot_indices, PILOT_VALUE);
            n_frame   = length(tx_signal);
            tx_signal = [zeros(CP_LENGTH,1); tx_signal; zeros(FFT_SIZE + CP_LENGTH, 1)];   % guards

            tx_faded = rayleigh_chan(tx_signal);

            sig_power = mean(abs(tx_faded(CP_LENGTH+1:CP_LENGTH+n_frame)).^2);
            ns        = sqrt(sig_power/snr_linear/2);
            rx_signal = tx_faded + ns*(randn(size(tx_faded)) + 1j*randn(size(tx_faded)));

            rx_symbols_matrix = ofdm_receiver_mmse(rx_signal, zc_sequence, FFT_SIZE, CP_LENGTH, ...
                                    data_indices, pilot_indices, PILOT_VALUE, NUM_SYMBOLS, snr_linear/SIG_POW);

            rx_bits = qamdemod(rx_symbols_matrix(:), CurrentModOrder, 'OutputType', 'bit', 'UnitAveragePower', true);

            n_cmp = min(length(tx_bits), length(rx_bits));
            if n_cmp > 0
                total_errors = total_errors + biterr(tx_bits(1:n_cmp), rx_bits(1:n_cmp));
                total_bits   = total_bits + n_cmp;
            end
        end

        BER_results(mod_idx, v_idx) = total_errors / max(total_bits, 1);
        fprintf('  v = %3d km/h (f_d = %6.1f Hz) | BER = %.3e\n', ...
            v_kmh, DopplerShift, BER_results(mod_idx, v_idx));
    end
end

save('../SimulationResultsMatFiles/mobility_ofdm_tableI_dft.mat', 'BER_results', 'Velocity_List', 'FIXED_SNR_dB');
fprintf('\nSaved: ../SimulationResultsMatFiles/mobility_ofdm_tableI_dft.mat\n');

figure;
colors = {'r','b'}; markers = {'o','s'};
for i = 1:length(ModOrderArr)
    semilogy(Velocity_List, BER_results(i,:), '--', 'Color', colors{i}, 'Marker', markers{i}, ...
             'LineWidth', 2, 'MarkerSize', 8); hold on;
end
grid on; legend('QPSK','16-QAM'); xlabel('Velocity (km/h)'); ylabel('BER');
title(sprintf('OFDM, SNR = %d dB', FIXED_SNR_dB));

%% Functions

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1)';
    zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
end

function tx_signal = ofdm_transmitter(data_symbols, preamble, fft_size, cp_length, data_indices, pilot_indices, pilot_value)
    num_symbols = size(data_symbols, 2);

    preamble_freq = zeros(fft_size, 1);
    preamble_len  = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);
    preamble_with_cp = [preamble_time(end-cp_length+1:end); preamble_time];

    grid_freq = zeros(fft_size, num_symbols);
    grid_freq(data_indices, :)  = data_symbols;
    grid_freq(pilot_indices, :) = pilot_value;

    time_symbols = ifft(grid_freq, fft_size, 1);
    with_cp      = [time_symbols(end-cp_length+1:end, :); time_symbols];

    tx_signal = [preamble_with_cp; with_cp(:)];
end

function rx_symbols_matrix = ofdm_receiver_mmse(rx_signal, preamble, fft_size, cp_length, data_indices, pilot_indices, pilot_value, num_symbols, snr_linear)
    CIR_LEN = 32;                 % causal taps kept (> 24-sample delay spread)
    CIR_PRE = 8;                  % pre-cursor taps kept, as in the OCDM estimator

    preamble_freq = zeros(fft_size, 1);
    preamble_len  = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);

    % Leading-edge synchronization (identical to the OCDM receiver): the
    % correlation peak follows the strongest path, so the first path is located
    % by searching back from the peak for the earliest sample above 50% of it.
    SYNC_SEARCH = 128;
    [acor, lag] = xcorr(rx_signal, preamble_time);
    a_mag   = abs(acor);
    [mx, I] = max(a_mag);
    lo      = max(1, I - SYNC_SEARCH);
    first   = find(a_mag(lo:I) >= 0.25*mx, 1, 'first');
    preamble_start = max(1, lag(lo + first - 1) + 1);

    symbol_length = fft_size + cp_length;
    start_idx     = preamble_start + length(preamble_time);

    rx_symbols_all = zeros(length(data_indices), num_symbols);
    processed = 0;

    for sym_idx = 1:num_symbols
        sym_start = start_idx + (sym_idx-1) * symbol_length + cp_length;

        if sym_start >= 1 && (sym_start + fft_size - 1) <= length(rx_signal)
            time_symbol = rx_signal(sym_start : sym_start + fft_size - 1);
            freq_symbol = fft(time_symbol, fft_size);

            % DFT-based estimate: LS at the pilots, transformed to the delay
            % domain, truncated beyond the channel delay spread and zero-padded
            % back onto the full subcarrier grid (Coleri et al., 2002). This is
            % the comb-pilot counterpart of the estimator used by the OCDM
            % receiver on the FMCW block.
            H_at_pilots = freq_symbol(pilot_indices) / pilot_value;
            g = ifft(H_at_pilots(:));                    % CIR aliased with period NUM_PILOTS
            g(CIR_LEN+1:end-CIR_PRE) = 0;                % keep the delay spread and the pre-cursor taps
            lv = (0:numel(g)-1).';
            h_full = g .* exp(1j*2*pi*lv*(pilot_indices(1)-1)/fft_size);
            H_all  = fft(h_full, fft_size);
            H_est  = H_all(data_indices);

            rx_raw = freq_symbol(data_indices);
            rx_symbols_all(:, processed + 1) = (rx_raw .* conj(H_est)) ./ (abs(H_est).^2 + 1/snr_linear);

            processed = processed + 1;
        else
            break;
        end
    end

    rx_symbols_matrix = rx_symbols_all(:, 1:processed);
end
