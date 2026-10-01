%% Diagnostic only -- isolates the WAVEFORM effect from the ESTIMATOR effect.
% Static frequency-selective Rayleigh channel, perfect CSI for BOTH waveforms,
% identical symbols, identical channel and identical noise per trial.
% Noise is scaled per realization exactly as the paper scripts do (sig_power/SNR).
% If OCDM still beats OFDM here, the low-velocity gap in Fig. 3(b) is genuine
% multipath diversity and not a channel-estimation artefact.

clear; clc; rng(7);

N        = 512;
fs       = 20e6;
SNR_dB   = [15 20 25 30];
M_list   = [4 16];
n_trials = 20000;

PDPs = { [0 -4 -8 -12], 'Table I  [0 -4 -8 -12] dB'; ...
         [0 -1 -2 -3],  'Fig 3(b) [0 -1 -2 -3] dB' };
delays_ns = [0 200 500 1200];
d = round(delays_ns*1e-9*fs);            % 0 4 10 24 samples

% Fresnel (DFnT) matrices
m = (0:N-1).';
th1 = exp(-1j*pi/4)*exp(1j*pi/N*m.^2);   % Theta1 (N even)
th2 = exp(1j*pi/N*m.^2);                 % Theta2 (N even)
dfnt  = @(x) (fft(x.*th1)/sqrt(N)).*th2;
idfnt = @(x) (ifft(x.*conj(th2))*sqrt(N)).*conj(th1);

fprintf('Perfect CSI, static channel, MMSE-FDE, %d trials/point\n\n', n_trials);

for p = 1:size(PDPs,1)
    pw = 10.^(PDPs{p,1}/10);  pw = pw/sum(pw);      % normalized tap powers
    fprintf('=== %s ===\n', PDPs{p,2});
    fprintf('  M  SNR |   OCDM BER    OFDM BER   gain\n');
    for mi = 1:numel(M_list)
        M = M_list(mi); k = log2(M);
        for si = 1:numel(SNR_dB)
            SNRlin = 10^(SNR_dB(si)/10);
            eO = 0; eF = 0; nb = 0;
            for t = 1:n_trials
                h = zeros(N,1);
                h(d+1) = sqrt(pw(:)/2).*(randn(4,1)+1j*randn(4,1));
                H  = fft(h);
                bits = randi([0 1], N*k, 1);
                s    = qammod(bi2de(reshape(bits,k,[])','left-msb'), M, 'UnitAveragePower', true);
                N0   = sum(abs(h).^2)/SNRlin;   % paper convention: noise scaled by the received power of THIS realization
                W    = sqrt(N0/2)*(randn(N,1)+1j*randn(N,1));

                % ---- OFDM: symbols live on subcarriers ----
                Y   = H.*s + W;
                sF  = conj(H).*Y./(abs(H).^2 + N0);

                % ---- OCDM: symbols spread by the Fresnel transform ----
                Xf  = fft(idfnt(s))/sqrt(N);         % unitary -> E|Xf|^2 = 1
                Y2  = H.*Xf + W;
                Xh  = conj(H).*Y2./(abs(H).^2 + N0);
                sO  = dfnt(ifft(Xh)*sqrt(N));

                bF = de2bi(qamdemod(sF, M, 'UnitAveragePower', true), k, 'left-msb')';
                bO = de2bi(qamdemod(sO, M, 'UnitAveragePower', true), k, 'left-msb')';
                eF = eF + sum(bits ~= bF(:));
                eO = eO + sum(bits ~= bO(:));
                nb = nb + N*k;
            end
            fprintf('%4d %4d | %9.3e  %9.3e  %6.1fx\n', M, SNR_dB(si), eO/nb, eF/nb, (eF/nb)/max(eO/nb,eps));
        end
    end
    fprintf('\n');
end
