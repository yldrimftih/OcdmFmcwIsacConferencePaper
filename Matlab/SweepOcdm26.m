%% OCDM-FMCW ISAC -- Proposed frame, paper-consistent comm. simulation
% Derived from OcdmPaperBasedDfntBlockTypeFmcw.m
%
% Differences w.r.t. the original script:
%   1) The communication link is simulated with the channel estimated from the
%      FMCW block (Section II-D). No separate ZC pilot block is used.
%   2) The sensing echo follows Eq. (13): the echo is the BS's OWN transmitted
%      signal (independent data), delayed by the round-trip delay D = 2*R*fs/c,
%      scaled by the two-way radar attenuation alpha = 10^(A_dB/20) (free-space
%      two-way path loss + RCS) and rotated by a phase phi ~ U[0,2pi).
%      The echo-to-uplink amplitude ratio is obtained from an explicit link
%      budget, so that alpha is relative to the received UE signal.
%   3) The SNR is defined with respect to the received uplink signal power
%      (the echo is interference, not part of the useful signal).
%
% The sensing section of the original script is kept unchanged at the bottom
% and is disabled by default (Sensing = false).

clear; close all; clc;

%% --- Simulation parameters ---
M_list      = [4, 16];
SNR_dB      = [20 25 30];
num_frames  = 2000;

Communication = true;
Sensing       = false;

% 1. DATA PARAMETERS
N           = 512;     % OCDM payload block size
cp_len      = 128;     % payload CP length (N/4)

% 2. FMCW (SENSING) PARAMETERS
FMCWLength  = 256;     % FMCW chirp length
CPFMCWLen   = 64;      % FMCW CP length (FMCWLength/4)

Bandwidth   = 20e6;
ZC_ROOT     = 25;
CarrierFreq = 3.5e9;
SpeedOfLight = 3e8;
Lambda      = SpeedOfLight / CarrierFreq;

%% Channel Parameters (Table I)
PathDelays        = [0, 200, 500, 1200]*(1e-9);
PathPowerProfiles = [0, -4, -8, -12];
DopplerShift      = 0;

channel_taps = ceil(max(PathDelays) * Bandwidth) + 1;

rng(22);
rayleigh_chan = comm.RayleighChannel(...
    'SampleRate', Bandwidth, ...
    'PathDelays', PathDelays, ...
    'AveragePathGains', PathPowerProfiles, ...
    'MaximumDopplerShift', DopplerShift, ...
    'PathGainsOutputPort', true);

%% Sensing echo model (Eq. 13) ------------------------------------------------
EchoEnabled   = true;
TargetRanges  = [30, 80, 150, 300];    % m           (Table I)
TargetRCSdBsm = [-10, -5, -20, -15];   % dBsm        (Table I)

% Relative two-way attenuation from the radar equation (sigma / R^4);
% the absolute level is set by the total echo-to-uplink power ratio below.
EchoTotalESR_dB = -26;                  % scenario parameter, to be reported in Table I

A_rel  = 10*log10( 10.^(TargetRCSdBsm/10) ./ TargetRanges.^4 );
A_rel  = A_rel - 10*log10(sum(10.^(A_rel/10)));   % normalize (sum of linear powers = 1)
A_dB   = A_rel + EchoTotalESR_dB;       % per-target echo-to-uplink power ratio [dB]

alpha_vec = 10.^(A_dB/20);              % Eq. (13) alpha
P_echo    = sum(alpha_vec.^2);          % total echo power seen by the equalizer
D_vec     = round(2 * TargetRanges * Bandwidth / SpeedOfLight);  % round-trip delay [samples]

fprintf('=== Echo model (Eq. 13), total echo-to-signal ratio = %.1f dB ===\n', EchoTotalESR_dB);
for t = 1:length(TargetRanges)
    fprintf('  Target %d: R = %3d m, RCS = %+3d dBsm, A = %.1f dB, alpha = %.4f, D = %2d samples\n', ...
        t, TargetRanges(t), TargetRCSdBsm(t), A_dB(t), alpha_vec(t), D_vec(t));
end

%% --- FMCW waveform generation (pilot for both sensing and channel estimation) ---
radar_idx = 1;

pilot_fresnel = zeros(FMCWLength, 1);
pilot_fresnel(radar_idx) = sqrt(FMCWLength);

fmcw_pilot_time     = idfnt(pilot_fresnel, FMCWLength);
fmcw_pilot_freq_ref = fft(fmcw_pilot_time);   % known reference, constant modulus

%% Zadoff-Chu preamble (synchronization)
zc_sequence = generate_zadoff_chu(N, ZC_ROOT);

GUARD_LEN  = 128;  % tail guard appended to every frame
GUARD_PRE  = 64;   % lead-in guard
SYNC_SEARCH = 64;  % leading-edge search window for synchronization
CIR_PRE     = 16;  % pre-cursor taps kept in the delay-domain window

BER_results = zeros(length(M_list), length(SNR_dB));

if Communication
    for mod_idx = 1:length(M_list)
        M = M_list(mod_idx);
        k = log2(M);
        fprintf('\nSimulating %d-QAM (FMCW-based channel estimation, echo = %d)...\n', M, EchoEnabled);

        for snr_idx = 1:length(SNR_dB)
            bit_errors = 0;
            total_bits = 0;
            n_drop     = 0;
            SNR_linear = 10^(SNR_dB(snr_idx)/10);

            for frame = 1:num_frames
                try
                    reset(rayleigh_chan);

                    %% --- TRANSMITTER (UE uplink, s_UE) ---
                    data_bits    = randi([0 1], N*k, 1);
                    data_symbols = bi2de(reshape(data_bits, k, [])', 'left-msb');
                    mod_syms     = qammod(data_symbols, M, 'UnitAveragePower', true);

                    ocdm_data_time = idfnt(mod_syms, N);

                    fmcw_cp_block = [fmcw_pilot_time(end-CPFMCWLen+1:end); fmcw_pilot_time];
                    data_cp_block = [ocdm_data_time(end-cp_len+1:end); ocdm_data_time];

                    tx_ue   = [zc_sequence; fmcw_cp_block; data_cp_block];
                    n_frame = length(tx_ue);
                    tx_ue   = [zeros(GUARD_PRE,1); tx_ue; zeros(GUARD_LEN,1)];   % tail guard: keeps the
                                                             % extraction window inside
                                                             % the record when the sync
                                                             % peak lands a few samples late

                    %% --- CHANNEL: uplink multipath ---
                    tx_ue_faded = rayleigh_chan(tx_ue);

                    %% --- CHANNEL: sensing echo of the BS's own signal (Eq. 13) ---
                    echo_total = zeros(size(tx_ue_faded));
                    if EchoEnabled
                        % The BS transmits its own OCDM signal. It is not frame-aligned
                        % with the uplink, so a continuous stream of CP-appended OCDM
                        % blocks with independent data is generated and read out with a
                        % random offset.
                        frame_len  = length(tx_ue);
                        block_len  = N + cp_len;
                        n_blocks   = ceil((frame_len + max(D_vec) + 2*block_len)/block_len);

                        bs_stream = zeros(n_blocks*block_len, 1);
                        for b = 1:n_blocks
                            bs_bits    = randi([0 1], N*k, 1);
                            bs_symbols = bi2de(reshape(bs_bits, k, [])', 'left-msb');
                            bs_syms    = qammod(bs_symbols, M, 'UnitAveragePower', true);
                            bs_payload = idfnt(bs_syms, N);
                            bs_stream((b-1)*block_len+1 : b*block_len) = ...
                                [bs_payload(end-cp_len+1:end); bs_payload];
                        end

                        o_base = randi([1, block_len]) + max(D_vec);
                        for t_idx = 1:length(TargetRanges)
                            phi = 2*pi*rand;                       % phi ~ U[0,2pi)
                            idx = o_base - D_vec(t_idx) + (0:frame_len-1);
                            echo_total = echo_total + alpha_vec(t_idx) * exp(1j*phi) * bs_stream(idx);
                        end
                    end

                    %% --- NOISE (SNR w.r.t. the received uplink signal) ---
                    sig_power   = mean(abs(tx_ue_faded(GUARD_PRE+1:GUARD_PRE+n_frame)).^2);
                    noise_sigma = sqrt(sig_power/SNR_linear/2);
                    noise       = noise_sigma * (randn(size(tx_ue_faded)) + 1j*randn(size(tx_ue_faded)));

                    rx_signal = tx_ue_faded + echo_total + noise;

                    %% --- RECEIVER ---

                    % 1. Synchronization (Zadoff-Chu)
                    % Leading-edge synchronization: the correlation peak follows the
                    % strongest path, so the first path is located by searching back
                    % from the peak for the earliest sample above 50% of it.
                    [acor, lag] = xcorr(rx_signal, zc_sequence);
                    a_mag  = abs(acor);
                    [mx, I] = max(a_mag);
                    lo      = max(1, I - SYNC_SEARCH);
                    first   = find(a_mag(lo:I) >= 0.25*mx, 1, 'first');
                    start_idx = max(1, lag(lo + first - 1) + 1);

                    frame_total_len = length(zc_sequence) + length(fmcw_cp_block) + length(data_cp_block);
                    if start_idx < 1 || (start_idx + frame_total_len - length(zc_sequence)) > length(rx_signal)
                        n_drop = n_drop + 1; continue;
                    end

                    % 2. Block extraction
                    idx_ptr = start_idx + length(zc_sequence);

                    fmcw_start    = idx_ptr;
                    rx_fmcw_chunk = rx_signal(fmcw_start + CPFMCWLen : fmcw_start + CPFMCWLen + FMCWLength - 1);

                    idx_ptr = idx_ptr + length(fmcw_cp_block);

                    data_start    = idx_ptr;
                    rx_data_chunk = rx_signal(data_start + cp_len : data_start + cp_len + N - 1);

                    % 3. Channel estimation from the FMCW block (Section II-D)
                    rx_fmcw_freq      = fft(rx_fmcw_chunk);
                    H_est_fmcw_grid   = rx_fmcw_freq ./ fmcw_pilot_freq_ref;   % LS

                    h_imp             = ifft(H_est_fmcw_grid);                 % delay domain
                    h_imp_data_grid   = zeros(N, 1);
                    copy_len          = min([length(h_imp), N, channel_taps+10]);
                    h_imp_data_grid(1:copy_len) = h_imp(1:copy_len);           % truncate + zero-pad
                    h_imp_data_grid(end-CIR_PRE+1:end) = h_imp(end-CIR_PRE+1:end);  % pre-cursor taps
                    H_est_final       = fft(h_imp_data_grid);                  % N-point grid

                    % 4. MMSE equalization
                    ocdm_est_time = fde_mmse(rx_data_chunk, H_est_final, N, SNR_linear/sig_power, P_echo);

                    % 5. OCDM demodulation
                    demod_syms = dfnt(ocdm_est_time, N);

                    % 6. BER
                    rx_syms    = qamdemod(demod_syms, M, 'UnitAveragePower', true);
                    rx_bits    = de2bi(rx_syms, k, 'left-msb')';
                    bit_errors = bit_errors + sum(data_bits ~= rx_bits(:));
                    total_bits = total_bits + N*k;

                catch
                    n_drop = n_drop + 1; continue;
                end
            end
            BER_results(mod_idx, snr_idx) = bit_errors / max(total_bits, 1);
            fprintf('  SNR = %2d dB, BER = %.2e | dropped %d/%d\n', SNR_dB(snr_idx), BER_results(mod_idx, snr_idx), n_drop, num_frames);
        end
    end

    if EchoEnabled
        out_name = '../SimulationResultsMatFiles/sweep_ocdm_26.mat';
    else
        out_name = '../SimulationResultsMatFiles/no_echo_ocdm_sinr.mat';
    end
    save(out_name, 'BER_results', 'SNR_dB', 'TargetRanges', 'TargetRCSdBsm');
    fprintf('\nSaved: %s\n', out_name);

    figure;
    colors  = {'r', 'b'};
    markers = {'o', 's'};
    for i = 1:length(M_list)
        semilogy(SNR_dB, BER_results(i,:), '-', 'Color', colors{i}, 'Marker', markers{i}, ...
                 'LineWidth', 2, 'MarkerSize', 8); hold on;
    end
    grid on; legend('QPSK', '16-QAM'); xlabel('SNR (dB)'); ylabel('BER');
    title('OCDM-FMCW, FMCW-based channel estimation, echo per Eq. (13)');
end

%% ===================== SENSING SECTION (unchanged) =====================
if Sensing
    fprintf('\n========== ISAC SENSING MODULE STARTED (FMCW-TDM BASED) ==========\n');

    N_Rx_Sensing    = 8;
    d_lambda        = 0.5;
    Sensing_SNR     = 20;
    NumberOfTargets = 4;

    len_zc   = length(zc_sequence);
    len_fmcw = CPFMCWLen + FMCWLength;
    len_data = cp_len + N;

    total_samples_frame = len_zc + len_fmcw + len_data;
    T_sample = 1 / Bandwidth;
    T_frame  = total_samples_frame * T_sample;

    subcarrier_spacing = Bandwidth / FMCWLength;

    NUM_SENSING_FRAMES = 256;

    R_max_unamb = (SpeedOfLight * (1/subcarrier_spacing)) / 2;
    R_res       = SpeedOfLight / (2 * Bandwidth);
    v_max_unamb = Lambda / (4 * T_frame);
    v_res       = Lambda / (2 * (NUM_SENSING_FRAMES * T_frame));

    fprintf('Sensing Limits:\n');
    fprintf('   Max Range:         %.2f m\n', R_max_unamb);
    fprintf('   Range Res:         %.2f m\n', R_res);
    fprintf('   Max Velocity:      %.2f m/s\n', v_max_unamb);
    fprintf('   Velocity Res:      %.2f m/s\n', v_res);
end

%% FUNCTIONS

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1).';
    if mod(N, 2) == 0
        zc_seq = exp(-1j * pi * u * (n.^2) / N);
    else
        zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
    end
end

function output = dfnt(input, N)
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    x1 = input .* theta1;
    x2 = fft(x1) / sqrt(N);
    output = x2 .* theta2;
end

function output = idfnt(input, N)
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    x1 = input .* conj(theta2);
    x2 = ifft(x1) * sqrt(N);
    output = x2 .* conj(theta1);
end

function output_time = fde_mmse(rx_time, H_est, N, SNR_linear, P_int)
    Y = fft(rx_time);
    H_mag_sq = abs(H_est).^2;
    W_mmse = conj(H_est) ./ (H_mag_sq + 1/SNR_linear + P_int);   % noise AND echo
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
