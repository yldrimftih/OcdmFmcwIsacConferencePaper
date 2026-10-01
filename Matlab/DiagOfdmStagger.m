%% Diagnostic only. Zero-Doppler range profile of the pilot-only OFDM sensing
%% grid, with fixed comb pilots vs. the staggered pilots of OfdmSensing.m.
clear; clc;
N = 512; fs = 20e6; c = 3e8; dR = c/(2*fs);
NUM_SYMBOLS = 512;
TOTAL_ACTIVE = 511;                       % DC removed, as in the scripts
NUM_PILOTS = 64;
pil0 = round(linspace(1, TOTAL_ACTIVE, NUM_PILOTS));
pilot_step = floor(TOTAL_ACTIVE / NUM_PILOTS);
d_target = 0;                             % point target at range 0
k = (0:N-1).';
Href = exp(-1j*2*pi*k*d_target/N);        % true channel of the target

for mode = ["comb" "staggered"]
    H = zeros(N, NUM_SYMBOLS);
    for m = 1:NUM_SYMBOLS
        if mode == "comb"
            idx = pil0;
        else
            idx = pil0 + mod(m-1, pilot_step);
            idx = idx(idx <= TOTAL_ACTIVE);
        end
        H(idx, m) = Href(idx);
    end
    rp   = ifft(H, N, 1);                 % range profile per symbol
    zero = abs(sum(rp, 2));               % zero-Doppler coherent sum
    zero = zero / max(zero);
    side = zero; side(1:3) = 0; side(end-1:end) = 0;
    [mx, loc] = max(side);
    fprintf('%-10s : highest sidelobe %6.1f dB at delay %3d samples (%.0f m)\n', ...
        mode, 20*log10(mx), loc-1, (loc-1)*dR);
    for L = [64 128 192 256]
        fprintf('             lobe at %3d samples (%4.0f m): %6.1f dB\n', ...
            L, L*dR, 20*log10(zero(L+1)));
    end
end
