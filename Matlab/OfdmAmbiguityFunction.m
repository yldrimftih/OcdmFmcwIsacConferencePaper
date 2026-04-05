%% OfdmAmbiguityFunction.m
% Standalone ambiguity function plotting for the OFDM waveform used in OfdmSensing.m.
% Computes the (discrete) ambiguity function
%   \chi(\tau, \nu) = sum_n x[n] * conj( x[n-\tau] ) * exp(-j 2*pi*\nu*n*T_s )
% for a generated baseband OFDM sensing waveform.
%
% Waveform options:
%  - 'comb' pilots: fixed pilot subcarriers each symbol
%  - 'staggered' pilots: pilots shift across subcarriers each symbol (as in sensing module)
%
% Notes:
%  - This is a BASEBAND ambiguity function. If you need passband effects, you must upconvert.
%  - The AF is normalized by its maximum magnitude.

clear; close all; clc;

%% Parameters (match OfdmSensing.m defaults)
FFT_SIZE         = 512;
CP_LENGTH_FACTOR = 4;
CP_LENGTH        = FFT_SIZE / CP_LENGTH_FACTOR;
SAMPLING_RATE    = 20e6;
ZC_ROOT          = 25;

ACTIVE_CARRIER_PERCENTAGE = 1;
TOTAL_ACTIVE_CARRIERS     = floor(FFT_SIZE * ACTIVE_CARRIER_PERCENTAGE);
if mod(TOTAL_ACTIVE_CARRIERS, 2) ~= 0
    TOTAL_ACTIVE_CARRIERS = TOTAL_ACTIVE_CARRIERS - 1;
end

PILOT_PERCENTAGE = 0.125;
NUM_PILOTS       = max(8, floor(TOTAL_ACTIVE_CARRIERS * PILOT_PERCENTAGE));
NUM_PILOTS       = NUM_PILOTS + mod(NUM_PILOTS, 2);

NUM_SYMBOLS_AF   = 128;   % Use fewer symbols for AF speed (512 is heavy). Increase if desired.

PILOT_VALUE = 1 + 1j;
PILOT_VALUE = PILOT_VALUE / abs(PILOT_VALUE);

Ts = 1 / SAMPLING_RATE;
subcarrier_spacing = SAMPLING_RATE / FFT_SIZE;
T_useful = FFT_SIZE * Ts;
T_cp     = CP_LENGTH * Ts;
T_symbol = T_useful + T_cp;

%% Subcarrier allocation (match OfdmSensing.m)
center_offset  = floor((FFT_SIZE - TOTAL_ACTIVE_CARRIERS)/2);
active_carriers = (center_offset + 1) : (center_offset + TOTAL_ACTIVE_CARRIERS);

% Remove DC carrier if present
if ismember(FFT_SIZE/2 + 1, active_carriers)
    active_carriers = setdiff(active_carriers, FFT_SIZE/2 + 1);
    TOTAL_ACTIVE_CARRIERS = length(active_carriers);
end

pilot_indices_relative = round(linspace(1, TOTAL_ACTIVE_CARRIERS, NUM_PILOTS));
pilot_indices          = active_carriers(pilot_indices_relative);

%% Choose AF waveform type
% 'comb'      : fixed comb pilots in every symbol
% 'staggered' : pilot indices are shifted by mod(sym-1, pilot_step) as in sensing module
waveformType = 'staggered';

%% Generate transmit waveform (pilot-only OFDM)
zc_sequence = generate_zadoff_chu(FFT_SIZE, ZC_ROOT);

x = ofdm_pilot_waveform(zc_sequence, FFT_SIZE, CP_LENGTH, active_carriers, pilot_indices, PILOT_VALUE, NUM_SYMBOLS_AF, waveformType);

% Optional: windowing can reduce sidelobes (kept off to match your sim)
% x = x .* hann(length(x));

%% Ambiguity function computation settings
maxDelaySamples = FFT_SIZE + CP_LENGTH; % show up to one OFDM symbol of delay
numDelayBins    = 2*maxDelaySamples + 1;
delayAxisSamp   = (-maxDelaySamples:maxDelaySamples);
delayAxisSec    = delayAxisSamp * Ts;

% Doppler grid (baseband) in Hz
maxDopplerHz = 5e3;         % adjust viewing window
numDopplerBins = 401;       % odd for symmetric grid
nuAxisHz = linspace(-maxDopplerHz, maxDopplerHz, numDopplerBins);

% Compute AF on a trimmed segment to control runtime
% Using the full waveform is OK, but trimming makes it faster and the AF structure clearer.
trimSeconds = min( (NUM_SYMBOLS_AF * T_symbol), 2e-3 );
trimN = min(length(x), max(1, floor(trimSeconds / Ts)));
x_af = x(1:trimN);

fprintf('Waveform: %s | Samples used: %d | Duration: %.3f ms\n', waveformType, trimN, trimN*Ts*1e3);
fprintf('Computing AF: %d delays x %d dopplers ...\n', numDelayBins, numDopplerBins);

AF = compute_ambiguity_function(x_af, Ts, delayAxisSamp, nuAxisHz);

% Normalize and convert to dB
AF_mag = abs(AF);
AF_mag = AF_mag / max(AF_mag(:) + eps);
AF_dB  = 20*log10(AF_mag + 1e-12);

%% Plot: 2D ambiguity surface (Delay vs Doppler)
figure('Position', [80 80 1200 500], 'Name', 'OFDM Ambiguity Function');
imagesc(delayAxisSec*1e6, nuAxisHz, AF_dB.');
axis xy;
colormap turbo;
colorbar;
caxis([-60 0]);

xlabel('Delay (\mus)', 'FontWeight', 'bold');
ylabel('Doppler (Hz)', 'FontWeight', 'bold');
title(sprintf('Ambiguity Function | Type: %s | N_{FFT}=%d, CP=%d, F_s=%.1f MHz', ...
    waveformType, FFT_SIZE, CP_LENGTH, SAMPLING_RATE/1e6));

grid on;

%% Map axes to physical units (monostatic radar conventions)
% Range from delay: R = c * tau / 2
SpeedOfLight = 3e8;
rangeAxis_m = SpeedOfLight * delayAxisSec / 2;

% Velocity from Doppler: f_d = 2*v/lambda => v = f_d*lambda/2
CarrierFrequency = 3.5e9;
Lambda = SpeedOfLight / CarrierFrequency;
velAxis_ms  = (nuAxisHz * Lambda) / 2;
velAxis_kmh = velAxis_ms * 3.6;

%% Plot: Cuts (zero Doppler and zero delay)
% Find nearest indices to 0
[~, idxNu0] = min(abs(nuAxisHz - 0));
[~, idxTau0] = min(abs(delayAxisSamp - 0));

figure('Position', [80 640 1200 420], 'Name', 'Ambiguity Cuts');

subplot(1,2,1);
plot(rangeAxis_m, AF_dB(:, idxNu0), 'LineWidth', 1.5);
grid on;
xlabel('Range (m)', 'FontWeight', 'bold');
ylabel('|\chi(\tau,0)| (dB)', 'FontWeight', 'bold');
title('Range Cut (Zero Doppler)');
ylim([-80 0]);

subplot(1,2,2);
plot(velAxis_kmh, AF_dB(idxTau0, :), 'LineWidth', 1.5);
grid on;
xlabel('Velocity (km/h)', 'FontWeight', 'bold');
ylabel('|\chi(0,\nu)| (dB)', 'FontWeight', 'bold');
title('Doppler Cut (Zero Delay)');
ylim([-80 0]);

fprintf('Delay axis spans %.2f to %.2f us (%.2f to %.2f m)\n', ...
    min(delayAxisSec)*1e6, max(delayAxisSec)*1e6, min(rangeAxis_m), max(rangeAxis_m));
fprintf('Doppler axis spans %.1f to %.1f Hz (%.2f to %.2f m/s at f_c=%.1f GHz)\n', ...
    min(nuAxisHz), max(nuAxisHz), min(velAxis_ms), max(velAxis_ms), CarrierFrequency/1e9);

%% Optional: Range–Velocity heatmap view
% This is the same AF matrix, just relabeled axes.
figure('Position', [80 1120 1200 500], 'Name', 'OFDM Ambiguity Function (Range-Velocity View)');
imagesc(rangeAxis_m, velAxis_kmh, AF_dB.');
axis xy;
colormap turbo;
colorbar;
caxis([-60 0]);
xlabel('Range (m)', 'FontWeight', 'bold');
ylabel('Velocity (km/h)', 'FontWeight', 'bold');
title(sprintf('Ambiguity Function (Relabeled) | Type: %s | f_c=%.1f GHz', waveformType, CarrierFrequency/1e9));
grid on;

%% Functions

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1)';
    zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
end

function x = ofdm_pilot_waveform(preamble, fft_size, cp_length, active_carriers, pilot_indices, pilot_value, num_symbols, waveformType)
    % Builds a time-domain OFDM waveform consisting of:
    %   [preamble_with_cp ; OFDM_symbols_with_CP]
    % with pilot-only active carriers (data=0), matching the sensing intent.

    % Preamble (same structure as in OfdmSensing.m transmitter)
    preamble_freq = zeros(fft_size, 1);
    preamble_len = min(length(preamble), fft_size);
    preamble_freq(1:preamble_len) = preamble(1:preamble_len);
    preamble_time = ifft(preamble_freq, fft_size);
    preamble_with_cp = [preamble_time(end-cp_length+1:end); preamble_time];

    % Pilot staggering config
    pilot_step = max(1, floor(length(active_carriers) / length(pilot_indices)));

    x = preamble_with_cp;

    for sym_idx = 1:num_symbols
        freq_symbol = zeros(fft_size, 1);

        switch lower(waveformType)
            case 'comb'
                pilots_this = pilot_indices;
            case 'staggered'
                shift_amount = mod(sym_idx - 1, pilot_step);
                pilots_raw = pilot_indices + shift_amount;
                pilots_this = pilots_raw(pilots_raw <= max(active_carriers));
            otherwise
                error('Unknown waveformType: %s', waveformType);
        end

        freq_symbol(pilots_this) = pilot_value;

        time_symbol = ifft(freq_symbol, fft_size);
        ofdm_symbol = [time_symbol(end-cp_length+1:end); time_symbol];
        x = [x; ofdm_symbol];
    end
end

function AF = compute_ambiguity_function(x, Ts, delayAxisSamp, nuAxisHz)
    % Returns AF as a matrix size (numDelays x numDopplers)
    % AF( delayIdx, dopIdx ) corresponds to delayAxisSamp(delayIdx) and nuAxisHz(dopIdx).

    x = x(:);
    N = length(x);

    numDelays = length(delayAxisSamp);
    numDops   = length(nuAxisHz);

    n = (0:N-1).';

    AF = complex(zeros(numDelays, numDops));

    % Precompute Doppler exponentials for speed
    E = exp(-1j * 2*pi * (n*Ts) * nuAxisHz); % N x numDops

    for di = 1:numDelays
        tau = delayAxisSamp(di);

        if tau >= 0
            x1 = x(1+tau:end);
            x2 = x(1:end-tau);
            E_tau = E(1:end-tau, :);
        else
            tpos = -tau;
            x1 = x(1:end-tpos);
            x2 = x(1+tpos:end);
            E_tau = E(1:end-tpos, :);
        end

        prod = x1 .* conj(x2);
        AF(di, :) = (prod.' * E_tau); % 1 x numDops
    end
end
