%% OFDM baseline -- BER under sensing echo interference (paper Eq. 13)
% Derived from the communication part of OfdmSensing.m.
%
% Differences w.r.t. the original script:
%   1) The sensing echo follows Eq. (13): the echo is the BS's OWN transmitted
%      OFDM frame (independent data), delayed by D = 2*R*fs/c, scaled by
%      alpha = 10^(A_dB/20) and rotated by a phase phi ~ U[0,2pi).
%      Identical echo parameters as the OCDM-FMCW script.
%   2) The SNR is defined with respect to the received uplink signal power,
%      as in the OCDM-FMCW script (the echo is interference, not signal).
%   3) Preamble correlation is computed with xcorr instead of an explicit loop
%      (same result, much faster).
%
% Pilot structure, interpolation and equalization are unchanged.

clear; close all; clc;

%% System Parameters
FFT_SIZE         = 512;
CP_LENGTH_FACTOR = 4;
CP_LENGTH        = FFT_SIZE / CP_LENGTH_FACTOR;

ACTIVE_CARRIER_PERCENTAGE = 1;
TOTAL_ACTIVE_CARRIERS     = floor(FFT_SIZE * ACTIVE_CARRIER_PERCENTAGE);
if mod(TOTAL_ACTIVE_CARRIERS, 2) ~= 0
    TOTAL_ACTIVE_CARRIERS = TOTAL_ACTIVE_CARRIERS - 1;
end

PILOT_PERCENTAGE  = 0.125;                                   % Table I
NUM_PILOTS        = max(8, floor(TOTAL_ACTIVE_CARRIERS * PILOT_PERCENTAGE));
NUM_PILOTS        = NUM_PILOTS + mod(NUM_PILOTS, 2);
NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;

ModOrderArr     = [4, 16];
NUM_SYMBOLS     = 64;    % shorter frames, more channel realizations
NUM_MONTE_CARLO = 150;  % one Rayleigh realization per iteration
ZC_ROOT         = 25;
SAMPLING_RATE   = 20e6;

PILOT_VALUE = (1 + 1j) / abs(1 + 1j);

%% Channel Parameters (Table I)
PathDelays        = [0, 200, 500, 1200]*(1e-9);
PathPowerProfiles = [0, -4, -8, -12];

SpeedOfLight     = 3e8;
CarrierFrequency = 3.5e9;
Lambda           = SpeedOfLight / CarrierFrequency;
DopplerShift     = 0;

% NOTE: the channel uses the global random stream, so reset() draws a NEW
% realization for every frame. With 'RandomStream','mt19937ar with seed' plus
% a fixed Seed, reset() would restore the SAME realization every time and the
% BER would be averaged over a single channel instead of over Rayleigh fading.
rng(22);
rayleigh_chan = comm.RayleighChannel(...
    'SampleRate', SAMPLING_RATE, ...
    'PathDelays', PathDelays, ...
    'AveragePathGains', PathPowerProfiles, ...
    'MaximumDopplerShift', DopplerShift, ...
    'PathGainsOutputPort', false);

%% Sensing echo model (Eq. 13) -- identical to the OCDM-FMCW script
EchoEnabled   = true;
TargetRanges  = [30, 80, 150, 300];     % m      (Table I)
TargetRCSdBsm = [-10, -5, -20, -15];    % dBsm   (Table I)

% Relative two-way attenuation from the radar equation (sigma / R^4);
% the absolute level is set by the total echo-to-uplink power ratio below.
EchoTotalESR_dB = -30;                  % identical to the OCDM-FMCW script

A_rel  = 10*log10( 10.^(TargetRCSdBsm/10) ./ TargetRanges.^4 );
A_rel  = A_rel - 10*log10(sum(10.^(A_rel/10)));
A_dB   = A_rel + EchoTotalESR_dB;

alpha_vec = 10.^(A_dB/20);
P_echo    = sum(alpha_vec.^2);          % total echo power seen by the equalizer
D_vec     = round(2 * TargetRanges * SAMPLING_RATE / SpeedOfLight);

fprintf('=== Echo model (Eq. 13), total echo-to-signal ratio = %.1f dB ===\n', EchoTotalESR_dB);
for t = 1:length(TargetRanges)
    fprintf('  Target %d: R = %3d m, RCS = %+3d dBsm, A = %.1f dB, alpha = %.4f, D = %2d samples\n', ...
        t, TargetRanges(t), TargetRCSdBsm(t), A_dB(t), alpha_vec(t), D_vec(t));
end

%% Subcarrier allocation
center_offset   = floor((FFT_SIZE - TOTAL_ACTIVE_CARRIERS)/2);
active_carriers = (center_offset + 1) : (center_offset + TOTAL_ACTIVE_CARRIERS);

if ismember(FFT_SIZE/2 + 1, active_carriers)
    active_carriers = setdiff(active_carriers, FFT_SIZE/2 + 1);
    TOTAL_ACTIVE_CARRIERS = length(active_carriers);
    NUM_DATA_CARRIERS = TOTAL_ACTIVE_CARRIERS - NUM_PILOTS;
end

pilot_indices_relative = round(linspace(1, TOTAL_ACTIVE_CARRIERS, NUM_PILOTS));
pilot_indices          = active_carriers(pilot_indices_relative);
data_indices           = setdiff(active_carriers, pilot_indices);

zc_sequence = generate_zadoff_chu(FFT_SIZE, ZC_ROOT);

%% BER simulation
SNR_range_dB = [20 25 30];
BER_results  = zeros(length(ModOrderArr), length(SNR_range_dB));

fprintf('\nStarting OFDM BER simulation (echo = %d)...\n', EchoEnabled);

for mod_idx = 1:length(ModOrderArr)
    CurrentModOrder = ModOrderArr(mod_idx);
    BITS_PER_SYMBOL = log2(CurrentModOrder);

    fprintf('\n=== %d-QAM ===\n', CurrentModOrder);

    for snr_idx = 1:length(SNR_range_dB)
        current_SNR_dB     = SNR_range_dB(snr_idx);
        current_snr_linear = 10^(current_SNR_dB/10);

        total_errors_snr = 0;
        total_bits_snr   = 0;

        for mc_iter = 1:NUM_MONTE_CARLO
            reset(rayleigh_chan);

            %% UE uplink frame
            num_bits          = NUM_DATA_CARRIERS * NUM_SYMBOLS * BITS_PER_SYMBOL;
            tx_bits           = randi([0 1], num_bits, 1);
            tx_symbols        = qammod(tx_bits, CurrentModOrder, 'InputType', 'bit', 'UnitAveragePower', true);
            tx_symbols_matrix = reshape(tx_symbols, NUM_DATA_CARRIERS, NUM_SYMBOLS);

            tx_signal = ofdm_transmitter(tx_symbols_matrix, zc_sequence, FFT_SIZE, CP_LENGTH, ...
                                         data_indices, pilot_indices, PILOT_VALUE);
            n_frame   = length(tx_signal);
            tx_signal = [zeros(CP_LENGTH,1); tx_signal; zeros(FFT_SIZE + CP_LENGTH, 1)];   % guards

            %% Uplink multipath channel
            tx_signal_faded = rayleigh_chan(tx_signal);

            %% Sensing echo of the BS's own signal (Eq. 13)
            echo_total = zeros(size(tx_signal_faded));
            if EchoEnabled
                % The BS transmits its own OFDM signal. It is not frame-aligned with the
                % uplink, so a preamble-free stream of OFDM symbols with independent data
                % is generated and read out with a random offset.
                frame_len = length(tx_signal_faded);
                sym_len   = FFT_SIZE + CP_LENGTH;
                n_syms    = ceil((frame_len + max(D_vec) + 2*sym_len)/sym_len);

                bs_bits   = randi([0 1], NUM_DATA_CARRIERS*n_syms*BITS_PER_SYMBOL, 1);
                bs_syms   = qammod(bs_bits, CurrentModOrder, 'InputType', 'bit', 'UnitAveragePower', true);
                bs_grid   = zeros(FFT_SIZE, n_syms);
                bs_grid(data_indices, :)  = reshape(bs_syms, NUM_DATA_CARRIERS, n_syms);
                bs_grid(pilot_indices, :) = PILOT_VALUE;

                bs_time   = ifft(bs_grid, FFT_SIZE, 1);
                bs_stream = [bs_time(end-CP_LENGTH+1:end, :); bs_time];
                bs_stream = bs_stream(:);

                o_base = randi([1, sym_len]) + max(D_vec);
                for t_idx = 1:length(TargetRanges)
                    phi = 2*pi*rand;
                    idx = o_base - D_vec(t_idx) + (0:frame_len-1);
                    echo_total = echo_total + alpha_vec(t_idx) * exp(1j*phi) * bs_stream(idx);
                end
            end

            %% Noise (SNR w.r.t. the received uplink signal)
            sig_power   = mean(abs(tx_signal_faded(CP_LENGTH+1:CP_LENGTH+n_frame)).^2);
            noise_sigma = sqrt(sig_power/current_snr_linear/2);
            noise       = noise_sigma * (randn(size(tx_signal_faded)) + 1j*randn(size(tx_signal_faded)));

            rx_signal = tx_signal_faded + echo_total + noise;

            %% Receiver
            rx_symbols_matrix = ofdm_receiver_mmse(rx_signal, zc_sequence, FFT_SIZE, CP_LENGTH, ...
                                    data_indices, pilot_indices, PILOT_VALUE, NUM_SYMBOLS, current_snr_linear/sig_power, P_echo);

            rx_bits = qamdemod(rx_symbols_matrix(:), CurrentModOrder, 'OutputType', 'bit', 'UnitAveragePower', true);

            n_bits_to_compare = min(length(tx_bits), length(rx_bits));
            if n_bits_to_compare > 0
                num_errors       = biterr(tx_bits(1:n_bits_to_compare), rx_bits(1:n_bits_to_compare));
                total_errors_snr = total_errors_snr + num_errors;
                total_bits_snr   = total_bits_snr + n_bits_to_compare;
            end
        end

        BER_results(mod_idx, snr_idx) = total_errors_snr / max(total_bits_snr, 1);
        fprintf('  SNR = %2d dB | BER = %.3e\n', current_SNR_dB, BER_results(mod_idx, snr_idx));
    end
end

if EchoEnabled
    out_name = '../SimulationResultsMatFiles/sweep_ofdm_30.mat';
else
    out_name = '../SimulationResultsMatFiles/no_echo_ofdm_sinr.mat';
end
save(out_name, 'BER_results', 'SNR_range_dB', 'TargetRanges', 'TargetRCSdBsm');
fprintf('\nSaved: %s\n', out_name);

figure;
colors  = {'r', 'b'};
markers = {'o', 's'};
for i = 1:length(ModOrderArr)
    semilogy(SNR_range_dB, BER_results(i,:), '--', 'Color', colors{i}, 'Marker', markers{i}, ...
             'LineWidth', 2, 'MarkerSize', 8); hold on;
end
grid on; legend('QPSK', '16-QAM'); xlabel('SNR (dB)'); ylabel('BER');
title('OFDM, comb pilots, echo per Eq. (13)');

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

function rx_symbols_matrix = ofdm_receiver_mmse(rx_signal, preamble, fft_size, cp_length, data_indices, pilot_indices, pilot_value, num_symbols, snr_linear, P_int)

    preamble_freq = zeros(fft_size, 1);
    preamble_len  = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);

    % Leading-edge synchronization (identical to the OCDM receiver): the
    % correlation peak follows the strongest path, so the first path is located
    % by searching back from the peak for the earliest sample above 50% of it.
    SYNC_SEARCH = 64;
    [acor, lag] = xcorr(rx_signal, preamble_time);
    a_mag   = abs(acor);
    [mx, I] = max(a_mag);
    lo      = max(1, I - SYNC_SEARCH);
    first   = find(a_mag(lo:I) >= 0.25*mx, 1, 'first');
    preamble_start = max(1, lag(lo + first - 1) + 1);

    symbol_length = fft_size + cp_length;
    start_idx     = preamble_start + length(preamble_time);

    num_data = length(data_indices);
    rx_symbols_all = zeros(num_data, num_symbols);
    processed = 0;

    for sym_idx = 1:num_symbols
        sym_start = start_idx + (sym_idx-1) * symbol_length + cp_length;

        if sym_start >= 1 && (sym_start + fft_size - 1) <= length(rx_signal)
            time_symbol = rx_signal(sym_start : sym_start + fft_size - 1);
            freq_symbol = fft(time_symbol, fft_size);

            rx_pilots   = freq_symbol(pilot_indices);
            H_at_pilots = rx_pilots / pilot_value;

            H_est = interp1(pilot_indices, H_at_pilots, data_indices, 'spline', 'extrap').';

            rx_raw = freq_symbol(data_indices);
            rx_symbols_all(:, processed + 1) = (rx_raw .* conj(H_est)) ./ (abs(H_est).^2 + 1/snr_linear + P_int);   % noise AND echo

            processed = processed + 1;
        else
            break;
        end
    end

    rx_symbols_matrix = rx_symbols_all(:, 1:processed);
end
