%% OCDM-FMCW ISAC -- BER vs. velocity (Scenario 2), Table I numerology
% Proposed frame [ZC | CP+FMCW | CP+OCDM payload] at the parameters of Table I
% (fs = 20 MHz, N = 512, Delta_f = 39.1 kHz).
%
% The payload channel is obtained by Wiener (MMSE) interpolation of the channel
% estimates of NUM_PILOT_FRAMES consecutive FMCW blocks, using the Jakes
% correlation. The Doppler spread required by the interpolator is assumed known;
% in the proposed system it is provided by the sensing function itself.
%
% Only the payload of the middle frame is decoded, so the interpolation always
% uses pilots on both sides.

clear; close all; clc;

%% Simulation setup
FIXED_SNR_dB  = 25;
M_list        = 4;
Velocity_List = [0 50];            % km/h (points that gave zero errors)
num_trials    = 40000;             % long run to resolve the low-velocity floor
NUM_PILOT_FRAMES = 5;              % FMCW blocks used by the interpolator
V_DESIGN         = 500;            % km/h, design point of the robust interpolator

N          = 512;   cp_len    = 128;
FMCWLength = 256;   CPFMCWLen = 64;

Bandwidth    = 20e6;               % Table I: 20 MHz, 512 subcarriers
CarrierFreq  = 3.5e9;
SpeedOfLight = 3e8;
ZC_ROOT      = 25;

%% Channel (Table I delay profile)
PathDelays        = [0, 200, 500, 1200]*(1e-9);
PathPowerProfiles = [0, -4, -8, -12];
SIG_POW           = sum(10.^(PathPowerProfiles/10));   % E|H_k|^2 (Table I paths)
channel_taps      = ceil(max(PathDelays) * Bandwidth) + 1;

GUARD_PRE   = 64;
GUARD_LEN   = 128;
SYNC_SEARCH = 64;
CIR_PRE     = 16;

%% FMCW block (sensing waveform and channel-estimation pilot)
pilot_fresnel = zeros(FMCWLength, 1);
pilot_fresnel(1) = sqrt(FMCWLength);
fmcw_pilot_time     = idfnt(pilot_fresnel, FMCWLength);
fmcw_pilot_freq_ref = fft(fmcw_pilot_time);
zc_sequence = generate_zadoff_chu(N, ZC_ROOT);

FRAME_LEN = N + CPFMCWLen + FMCWLength + cp_len + N;
MID       = ceil(NUM_PILOT_FRAMES/2);                       % decoded frame
t_pilot   = (0:NUM_PILOT_FRAMES-1)*FRAME_LEN + (N + CPFMCWLen + FMCWLength/2);
t_payload = (MID-1)*FRAME_LEN + (N + CPFMCWLen + FMCWLength + cp_len + N/2);

BER_results = zeros(length(M_list), length(Velocity_List));

disp('========== MOBILITY (Scenario 2), OCDM-FMCW, Table I ==========');
fprintf('fs = %.2f MHz, N = %d, Delta_f = %.1f kHz, frame = %.1f us\n', ...
    Bandwidth/1e6, N, Bandwidth/N/1e3, FRAME_LEN/Bandwidth*1e6);
fprintf('SNR = %d dB, trials per point: %d, pilots used: %d\n', ...
    FIXED_SNR_dB, num_trials, NUM_PILOT_FRAMES);

rng(22);
SNR_linear = 10^(FIXED_SNR_dB/10);
est_noise  = (channel_taps + 10 + CIR_PRE)/FMCWLength/SNR_linear;   % estimator noise

for mod_idx = 1:length(M_list)
    M = M_list(mod_idx);
    k = log2(M);
    fprintf('\n--- %d-QAM ---\n', M);

    for v_idx = 1:length(Velocity_List)
        v_kmh        = Velocity_List(v_idx);
        DopplerShift = (v_kmh/3.6) * CarrierFreq / SpeedOfLight;

        % Robust Wiener weights: designed once for the maximum supported Doppler.
        % Weights matched to the instantaneous Doppler become ill-conditioned at
        % low speed, where all pilot correlations are close to one.
        fd_design = (V_DESIGN/3.6) * CarrierFreq / SpeedOfLight;
        dt   = (t_pilot(:) - t_pilot(:).') / Bandwidth;
        Rpp  = besselj(0, 2*pi*fd_design*dt) + est_noise*eye(NUM_PILOT_FRAMES);
        rp   = besselj(0, 2*pi*fd_design*(t_payload - t_pilot(:))/Bandwidth);
        w_int = mldivide(Rpp, rp);

        rayleigh_chan = comm.RayleighChannel(...
            'SampleRate', Bandwidth, ...
            'PathDelays', PathDelays, ...
            'AveragePathGains', PathPowerProfiles, ...
            'MaximumDopplerShift', DopplerShift, ...
            'PathGainsOutputPort', true);

        bit_errors = 0; total_bits = 0; n_drop = 0;

        for trial = 1:num_trials
            try
                reset(rayleigh_chan);

                % ---- transmit NUM_PILOT_FRAMES consecutive frames ----
                frames    = zeros(NUM_PILOT_FRAMES*FRAME_LEN, 1);
                mid_bits  = [];
                for f = 1:NUM_PILOT_FRAMES
                    bits = randi([0 1], N*k, 1);
                    syms = qammod(bi2de(reshape(bits, k, [])', 'left-msb'), M, 'UnitAveragePower', true);
                    pay  = idfnt(syms, N);
                    frames((f-1)*FRAME_LEN+1 : f*FRAME_LEN) = ...
                        [zc_sequence; ...
                         fmcw_pilot_time(end-CPFMCWLen+1:end); fmcw_pilot_time; ...
                         pay(end-cp_len+1:end); pay];
                    if f == MID, mid_bits = bits; end
                end

                n_frame   = length(frames);
                tx_signal = [zeros(GUARD_PRE,1); frames; zeros(GUARD_LEN,1)];

                tx_faded  = rayleigh_chan(tx_signal);
                sig_power = mean(abs(tx_faded(GUARD_PRE+1:GUARD_PRE+n_frame)).^2);
                ns        = sqrt(sig_power/SNR_linear/2);
                rx_signal = tx_faded + ns*(randn(size(tx_faded)) + 1j*randn(size(tx_faded)));

                % ---- leading-edge synchronization on the first frame ----
                [acor, lag] = xcorr(rx_signal(1:GUARD_PRE+FRAME_LEN+SYNC_SEARCH), zc_sequence);
                a_mag   = abs(acor);
                [mx, I] = max(a_mag);
                lo      = max(1, I - SYNC_SEARCH);
                first   = find(a_mag(lo:I) >= 0.25*mx, 1, 'first');
                start_idx = max(1, lag(lo + first - 1) + 1);

                if start_idx + NUM_PILOT_FRAMES*FRAME_LEN > length(rx_signal)
                    n_drop = n_drop + 1; continue;
                end

                % ---- channel estimates at every FMCW block ----
                H = zeros(N, NUM_PILOT_FRAMES);
                for f = 1:NUM_PILOT_FRAMES
                    p0 = start_idx + (f-1)*FRAME_LEN + N;
                    rf = rx_signal(p0 + CPFMCWLen : p0 + CPFMCWLen + FMCWLength - 1);
                    H(:,f) = fmcw_channel_estimate(rf, fmcw_pilot_freq_ref, N, FMCWLength, channel_taps, CIR_PRE);
                end
                H_est = H * w_int;                       % Wiener interpolation

                % ---- decode the payload of the middle frame ----
                d0 = start_idx + (MID-1)*FRAME_LEN + N + CPFMCWLen + FMCWLength + cp_len;
                rx_data = rx_signal(d0 : d0 + N - 1);

                Y = fft(rx_data);
                W = conj(H_est) ./ (abs(H_est).^2 + SIG_POW/SNR_linear);
                demod_syms = dfnt(ifft(Y .* W), N);

                rx_syms    = qamdemod(demod_syms, M, 'UnitAveragePower', true);
                rx_bits    = de2bi(rx_syms, k, 'left-msb')';
                bit_errors = bit_errors + sum(mid_bits ~= rx_bits(:));
                total_bits = total_bits + N*k;
            catch
                n_drop = n_drop + 1; continue;
            end
        end

        BER_results(mod_idx, v_idx) = bit_errors / max(total_bits, 1);
        fprintf('  v = %3d km/h (f_d = %6.1f Hz) | BER = %.3e | dropped %d/%d\n', ...
            v_kmh, DopplerShift, BER_results(mod_idx, v_idx), n_drop, num_trials);
    end
end

save('../SimulationResultsMatFiles/mobility_ocdm_tableI_lowv.mat', ...
     'BER_results', 'Velocity_List', 'FIXED_SNR_dB');
fprintf('\nSaved: ../SimulationResultsMatFiles/mobility_ocdm_tableI_lowv.mat\n');

%% Functions
function H = fmcw_channel_estimate(rx_fmcw, pilot_ref, N, FMCWLength, channel_taps, CIR_PRE)
    h_imp = ifft(fft(rx_fmcw) ./ pilot_ref);
    hg    = zeros(N,1);
    cl    = min([length(h_imp), N, channel_taps+10]);
    hg(1:cl) = h_imp(1:cl);
    hg(end-CIR_PRE+1:end) = h_imp(end-CIR_PRE+1:end);
    H = fft(hg);
end

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1).';
    if mod(N, 2) == 0
        zc_seq = exp(-1j * pi * u * (n.^2) / N);
    else
        zc_seq = exp(-1j * pi * u * n .* (n + 1) / N);
    end
end

function output = dfnt(input, N)
    output = (fft(input .* theta1(N)) / sqrt(N)) .* theta2(N);
end

function output = idfnt(input, N)
    output = (ifft(input .* conj(theta2(N))) * sqrt(N)) .* conj(theta1(N));
end

function v = theta1(N)
    m = (0:N-1).';
    if mod(N, 2) == 0, v = exp(-1j*pi/4) * exp(1j*pi/N * m.^2);
    else, v = exp(-1j*pi/4) * exp(1j*pi/(4*N)) * exp(1j*pi/N * (m.^2 + m)); end
end

function v = theta2(N)
    n = (0:N-1).';
    if mod(N, 2) == 0, v = exp(1j*pi/N * n.^2);
    else, v = exp(1j*pi/N * (n.^2 - n)); end
end
