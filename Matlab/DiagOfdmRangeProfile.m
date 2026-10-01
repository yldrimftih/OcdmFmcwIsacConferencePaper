%% Diagnostic only. Zero-Doppler range profile of the OFDM sensing waveform
%   (A) pilot-only comb, as used in Fig. 5(a) and OfdmSensing.m
%   (B) all subcarriers carrying data, Sturm & Wiesbeck processing (divide the
%       received grid by the known transmitted symbols)
% plus the noise enhancement that the division causes for QPSK vs 16-QAM.

clear; clc; rng(3);

N = 512; fs = 20e6; c = 3e8;
dR = c/(2*fs);                       % 7.5 m per delay sample
PILOT_PCT = 0.125;
Np = floor(N*PILOT_PCT);             % 64 pilots
pil = 1 : N/Np : N;                  % uniform comb, stride 8

%% (A) pilot-only: zero-Doppler AF = periodic autocorrelation of the waveform
X = zeros(N,1); X(pil) = (1+1j)/sqrt(2);
profA = abs(ifft(abs(X).^2));  profA = profA/max(profA);
[pk,loc] = findpeaks(profA, 'MinPeakHeight', 0.2);
fprintf('(A) pilot-only comb, stride %d\n', N/Np);
fprintf('    peaks >= 0.2 at delay samples: %s\n', sprintf('%d ', loc-1));
fprintf('    -> grating lobes every %d samples = %.0f m\n', N/Np, (N/Np)*dR);
fprintf('    highest sidelobe outside the main peak: %.1f dB\n\n', ...
        20*log10(max(profA(3:end-1))));

%% (B) full-band data + Sturm-Wiesbeck division, noiseless
for M = [4 16]
    s = qammod(randi([0 M-1], N, 1), M, 'UnitAveragePower', true);
    Y = s;                                   % point target at range 0, no noise
    profB = abs(ifft(Y./s)); profB = profB/max(profB);
    fprintf('(B) full-band %2d-QAM, S&W, noiseless: highest sidelobe %.1f dB\n', ...
            M, 20*log10(max(profB(2:end))));
end

%% (C) noise enhancement caused by dividing by the data
fprintf('\n(C) noise enhancement of the S&W division (E[1/|s_k|^2]):\n');
for M = [4 16]
    s = qammod((0:M-1).', M, 'UnitAveragePower', true);
    g = mean(1./abs(s).^2);
    fprintf('    %2d-QAM : mean %.2fx (%.1f dB) | worst subcarrier %.2fx (%.1f dB)\n', ...
        M, g, 10*log10(g), max(1./abs(s).^2), 10*log10(max(1./abs(s).^2)));
end

%% (D) same, measured: sidelobe floor at 20 dB SNR
fprintf('\n(D) measured sidelobe floor of the range profile at 20 dB SNR:\n');
SNR = 100; nt = 200;
for M = [4 16]
    acc = 0;
    for t = 1:nt
        s = qammod(randi([0 M-1], N, 1), M, 'UnitAveragePower', true);
        w = sqrt(1/SNR/2)*(randn(N,1)+1j*randn(N,1));
        p = abs(ifft((s+w)./s));
        acc = acc + max(p(2:end))/p(1);
    end
    fprintf('    %2d-QAM : %.1f dB\n', M, 20*log10(acc/nt));
end
