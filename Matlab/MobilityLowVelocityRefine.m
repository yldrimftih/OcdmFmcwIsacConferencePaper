%% Refines the low-velocity QPSK points of the OCDM-FMCW mobility curve
% At v = 0, 50, 100 km/h the 2000-frame run produced 0 or 1 bit errors, which is
% not enough to place the point on a log axis. Those three points are re-run here
% with many more frames and written back into mobility_ocdm_fmcw_ber.mat.

clear; close all; clc;

FIXED_SNR_dB = 25;
M            = 4;                 % QPSK only
V_REFINE     = [150, 200, 250];    % km/h
num_frames   = 40000;

N          = 512;   cp_len    = 128;
FMCWLength = 256;   CPFMCWLen = 64;

Bandwidth    = 20e6;
CarrierFreq  = 3.5e9;
SpeedOfLight = 3e8;
ZC_ROOT      = 25;

PathDelays        = [0, 200, 500, 1200]*(1e-9);
PathPowerProfiles = [0, -4, -8, -12];
channel_taps      = ceil(max(PathDelays) * Bandwidth) + 1;

GUARD_LEN   = 128;
GUARD_PRE   = 64;
SYNC_SEARCH = 64;
CIR_PRE     = 16;

pilot_fresnel = zeros(FMCWLength, 1);
pilot_fresnel(1) = sqrt(FMCWLength);
fmcw_pilot_time     = idfnt(pilot_fresnel, FMCWLength);
fmcw_pilot_freq_ref = fft(fmcw_pilot_time);
zc_sequence = generate_zadoff_chu(N, ZC_ROOT);

k = log2(M);
SNR_linear = 10^(FIXED_SNR_dB/10);

S = load('../SimulationResultsMatFiles/mobility_ocdm_fmcw_ber.mat');
BER_results   = S.BER_results;
Velocity_List = S.Velocity_List;

rng(101);
fprintf('Refining low-velocity QPSK points with %d frames each\n', num_frames);

for v_kmh = V_REFINE
    DopplerShift = (v_kmh/3.6) * CarrierFreq / SpeedOfLight;

    rayleigh_chan = comm.RayleighChannel(...
        'SampleRate', Bandwidth, 'PathDelays', PathDelays, ...
        'AveragePathGains', PathPowerProfiles, ...
        'MaximumDopplerShift', DopplerShift, 'PathGainsOutputPort', true);

    bit_errors = 0; total_bits = 0;

    for frame = 1:num_frames
        reset(rayleigh_chan);

        data_bits    = randi([0 1], N*k, 1);
        data_symbols = bi2de(reshape(data_bits, k, [])', 'left-msb');
        mod_syms     = qammod(data_symbols, M, 'UnitAveragePower', true);
        ocdm_time    = idfnt(mod_syms, N);

        fmcw_blk = [fmcw_pilot_time(end-CPFMCWLen+1:end); fmcw_pilot_time];
        data_blk = [ocdm_time(end-cp_len+1:end); ocdm_time];
        frame_sig = [zc_sequence; fmcw_blk; data_blk];
        n_frame   = length(frame_sig);
        tx_signal = [zeros(GUARD_PRE,1); frame_sig; zeros(GUARD_LEN,1)];

        tx_faded  = rayleigh_chan(tx_signal);
        sig_power = mean(abs(tx_faded(GUARD_PRE+1:GUARD_PRE+n_frame)).^2);
        ns        = sqrt(sig_power/SNR_linear/2);
        rx_signal = tx_faded + ns*(randn(size(tx_faded)) + 1j*randn(size(tx_faded)));

        [acor, lag] = xcorr(rx_signal, zc_sequence);
        a_mag   = abs(acor);
        [mx, I] = max(a_mag);
        lo      = max(1, I - SYNC_SEARCH);
        first   = find(a_mag(lo:I) >= 0.5*mx, 1, 'first');
        start_idx = max(1, lag(lo + first - 1) + 1);

        ptr     = start_idx + length(zc_sequence);
        rx_fmcw = rx_signal(ptr + CPFMCWLen : ptr + CPFMCWLen + FMCWLength - 1);
        ptr     = ptr + length(fmcw_blk);
        rx_data = rx_signal(ptr + cp_len : ptr + cp_len + N - 1);

        H_ls  = fft(rx_fmcw) ./ fmcw_pilot_freq_ref;
        h_imp = ifft(H_ls);
        hg    = zeros(N,1);
        cl    = min([length(h_imp), N, channel_taps+10]);
        hg(1:cl) = h_imp(1:cl);
        hg(end-CIR_PRE+1:end) = h_imp(end-CIR_PRE+1:end);
        H_est = fft(hg);

        Y = fft(rx_data);
        W = conj(H_est) ./ (abs(H_est).^2 + 1/SNR_linear);
        demod_syms = dfnt(ifft(Y .* W), N);

        rx_syms    = qamdemod(demod_syms, M, 'UnitAveragePower', true);
        rx_bits    = de2bi(rx_syms, k, 'left-msb')';
        bit_errors = bit_errors + sum(data_bits ~= rx_bits(:));
        total_bits = total_bits + N*k;
    end

    ber   = bit_errors / total_bits;
    v_idx = find(Velocity_List == v_kmh, 1);
    BER_results(1, v_idx) = ber;

    fprintf('  v = %3d km/h | errors = %5d | bits = %d | BER = %.3e\n', ...
        v_kmh, bit_errors, total_bits, ber);
end

save('../SimulationResultsMatFiles/mobility_ocdm_fmcw_ber.mat', ...
     'BER_results', 'Velocity_List', 'FIXED_SNR_dB');
fprintf('Updated: ../SimulationResultsMatFiles/mobility_ocdm_fmcw_ber.mat\n');

%% Functions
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
