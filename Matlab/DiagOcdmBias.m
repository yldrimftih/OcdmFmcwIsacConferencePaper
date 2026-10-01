%% Diagnostic: why is the OCDM QPSK/16-QAM gap so large?
% Decomposes the despread symbol into  s_hat = gbar*s + ICI + noise  and
% compares receiver variants. Nothing is saved; this script only prints.

clear; close all; clc;

M_list      = [4, 16];
SNR_dB      = [20, 26, 30];
num_frames  = 400;

N = 512;  cp_len = 128;  FMCWLength = 256;  CPFMCWLen = 64;
Bandwidth = 20e6;  ZC_ROOT = 25;  SpeedOfLight = 3e8;

PathDelays        = [0, 200, 500, 1200]*(1e-9);
PathPowerProfiles = [0, -4, -8, -12];
channel_taps      = ceil(max(PathDelays)*Bandwidth) + 1;
tap_idx           = round(PathDelays*Bandwidth) + 1;      % exact sample delays

rng(22);
rayleigh_chan = comm.RayleighChannel('SampleRate', Bandwidth, ...
    'PathDelays', PathDelays, 'AveragePathGains', PathPowerProfiles, ...
    'MaximumDopplerShift', 0, 'PathGainsOutputPort', true);

TargetRanges  = [30, 80, 150, 300];
TargetRCSdBsm = [-10, -5, -20, -15];
EchoTotalESR_dB = -22;
A_rel  = 10*log10( 10.^(TargetRCSdBsm/10) ./ TargetRanges.^4 );
A_rel  = A_rel - 10*log10(sum(10.^(A_rel/10)));
alpha_vec = 10.^((A_rel + EchoTotalESR_dB)/20);
P_echo    = sum(alpha_vec.^2);
D_vec     = round(2*TargetRanges*Bandwidth/SpeedOfLight);

pilot_fresnel = zeros(FMCWLength,1);  pilot_fresnel(1) = sqrt(FMCWLength);
fmcw_pilot_time     = idfnt(pilot_fresnel, FMCWLength);
fmcw_pilot_freq_ref = fft(fmcw_pilot_time);
zc_sequence = generate_zadoff_chu(N, ZC_ROOT);

GUARD_LEN = 128; GUARD_PRE = 64; SYNC_SEARCH = 64; CIR_PRE = 16;

fprintf('P_echo = %.5f (%.1f dB)\n\n', P_echo, 10*log10(P_echo));

for mod_idx = 1:length(M_list)
    M = M_list(mod_idx); k = log2(M);
    fprintf('================ %d-QAM ================\n', M);
    for snr_idx = 1:length(SNR_dB)
        SNR_linear = 10^(SNR_dB(snr_idx)/10);
        err = zeros(1,5); tot = 0;
        acc_gbar = 0; acc_varg = 0; acc_nout = 0; acc_sp = 0; nok = 0;

        for frame = 1:num_frames
          try
            reset(rayleigh_chan);
            data_bits = randi([0 1], N*k, 1);
            syms      = qammod(bi2de(reshape(data_bits,k,[])','left-msb'), M, 'UnitAveragePower', true);
            u         = idfnt(syms, N);

            fmcw_cp = [fmcw_pilot_time(end-CPFMCWLen+1:end); fmcw_pilot_time];
            data_cp = [u(end-cp_len+1:end); u];
            tx_ue   = [zc_sequence; fmcw_cp; data_cp];
            n_frame = length(tx_ue);
            tx_ue   = [zeros(GUARD_PRE,1); tx_ue; zeros(GUARD_LEN,1)];

            [tx_faded, pg] = rayleigh_chan(tx_ue);

            % exact frequency response of the realization actually used
            h_true = zeros(N,1);  h_true(tap_idx) = pg(1,:).';
            H_true = fft(h_true);

            frame_len = length(tx_ue); block_len = N + cp_len;
            n_blocks  = ceil((frame_len + max(D_vec) + 2*block_len)/block_len);
            bs_stream = zeros(n_blocks*block_len,1);
            for b = 1:n_blocks
                bsb = randi([0 1], N*k, 1);
                bss = qammod(bi2de(reshape(bsb,k,[])','left-msb'), M, 'UnitAveragePower', true);
                bsp = idfnt(bss, N);
                bs_stream((b-1)*block_len+1:b*block_len) = [bsp(end-cp_len+1:end); bsp];
            end
            echo = zeros(size(tx_faded));
            o_base = randi([1, block_len]) + max(D_vec);
            for t_idx = 1:length(TargetRanges)
                echo = echo + alpha_vec(t_idx)*exp(1j*2*pi*rand) * ...
                       bs_stream(o_base - D_vec(t_idx) + (0:frame_len-1));
            end

            sig_power = mean(abs(tx_faded(GUARD_PRE+1:GUARD_PRE+n_frame)).^2);
            sn        = sqrt(sig_power/SNR_linear/2);
            rx        = tx_faded + echo + sn*(randn(size(tx_faded))+1j*randn(size(tx_faded)));

            [acor, lag] = xcorr(rx, zc_sequence);
            am = abs(acor); [mx,I] = max(am); lo = max(1, I-SYNC_SEARCH);
            first = find(am(lo:I) >= 0.5*mx, 1, 'first');
            start_idx = max(1, lag(lo+first-1)+1);
            if start_idx < 1 || (start_idx + n_frame - length(zc_sequence)) > length(rx), continue; end

            p = start_idx + length(zc_sequence);
            rx_fmcw = rx(p+CPFMCWLen : p+CPFMCWLen+FMCWLength-1);
            p = p + length(fmcw_cp);
            rx_data = rx(p+cp_len : p+cp_len+N-1);

            h_imp = ifft(fft(rx_fmcw)./fmcw_pilot_freq_ref);
            hg = zeros(N,1); cl = min([length(h_imp), N, channel_taps+10]);
            hg(1:cl) = h_imp(1:cl); hg(end-CIR_PRE+1:end) = h_imp(end-CIR_PRE+1:end);
            H_est = fft(hg);

            Y  = fft(rx_data);
            sn2 = sig_power/SNR_linear;              % true noise power per sample

            % --- variants ---
            W_A = conj(H_est)./(abs(H_est).^2 + 1/SNR_linear + P_echo);   % current code
            W_C = conj(H_est)./(abs(H_est).^2 + sn2 + P_echo);            % correct N0/Es
            W_D = conj(H_true)./(abs(H_true).^2 + sn2 + P_echo);          % perfect CSI
            W_E = conj(H_est)./(abs(H_est).^2 + 0.1*(sn2 + P_echo));      % near-ZF

            sA = dfnt(ifft(Y.*W_A), N);
            sC = dfnt(ifft(Y.*W_C), N);
            sD = dfnt(ifft(Y.*W_D), N);
            sE = dfnt(ifft(Y.*W_E), N);

            gA = mean(W_A.*H_est); gC = mean(W_C.*H_est);
            gD = mean(W_D.*H_true); gE = mean(W_E.*H_est);

            cand = {sA, sA/gA, sC/gC, sD/gD, sE/gE};
            for v = 1:5
                rs = qamdemod(cand{v}, M, 'UnitAveragePower', true);
                rb = de2bi(rs, k, 'left-msb')';
                err(v) = err(v) + sum(data_bits ~= rb(:));
            end
            tot = tot + N*k;

            % --- SINR decomposition for variant A ---
            g  = W_A .* H_true;
            gb = mean(g);
            acc_gbar = acc_gbar + abs(gb);
            acc_varg = acc_varg + mean(abs(g-gb).^2);
            acc_nout = acc_nout + mean(abs(W_A).^2)*(sn2 + P_echo);
            acc_sp   = acc_sp + abs(gb)^2;
            nok = nok + 1;
          catch
            continue;
          end
        end

        gbar = acc_gbar/nok; varg = acc_varg/nok; nout = acc_nout/nok; sp = acc_sp/nok;
        fprintf('SNR %2d dB | gbar=%.4f  ICI=%.2e  noise=%.2e  SINR=%.1f dB\n', ...
            SNR_dB(snr_idx), gbar, varg, nout, 10*log10(sp/(varg+nout)));
        fprintf('           BER  A(current)=%.3e  B(A+unbias)=%.3e  C(fixN0+unbias)=%.3e  D(perfCSI)=%.3e  E(nearZF)=%.3e\n', ...
            err(1)/tot, err(2)/tot, err(3)/tot, err(4)/tot, err(5)/tot);
    end
    fprintf('\n');
end

%% functions
function zc = generate_zadoff_chu(N,u)
    n=(0:N-1).';
    if mod(N,2)==0, zc=exp(-1j*pi*u*(n.^2)/N); else, zc=exp(-1j*pi*u*n.*(n+1)/N); end
end
function o = dfnt(x,N),  o = (fft(x.*th1(N))/sqrt(N)).*th2(N); end
function o = idfnt(x,N), o = (ifft(x.*conj(th2(N)))*sqrt(N)).*conj(th1(N)); end
function v = th1(N)
    m=(0:N-1).';
    if mod(N,2)==0, v=exp(-1j*pi/4)*exp(1j*pi/N*m.^2);
    else, v=exp(-1j*pi/4)*exp(1j*pi/(4*N))*exp(1j*pi/N*(m.^2+m)); end
end
function v = th2(N)
    n=(0:N-1).';
    if mod(N,2)==0, v=exp(1j*pi/N*n.^2); else, v=exp(1j*pi/N*(n.^2-n)); end
end
