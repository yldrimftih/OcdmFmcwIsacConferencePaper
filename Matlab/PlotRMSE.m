%% OCDM-FMCW ISAC — Sensing RMSE (DÜZELTILMIŞ v2)
% Düzeltmeler:
%   1. Velocity bin mapping ve estimation tutarlı hale getirildi
%   2. fftshift sonrası doğru velocity-to-bin ve bin-to-velocity dönüşümü
%   3. Sub-bin interpolation mantığı düzeltildi

clear; close all; clc;

%% =========================================================
%  1. SİSTEM PARAMETRELERİ
%% =========================================================
CarrierFreq     = 3.5e9;
Bandwidth       = 20e6;
FMCWLength      = 256;
CPFMCWLen       = 64;
N               = 512;
cp_len          = 128;
ZC_ROOT         = 25;
N_Rx            = 8;
d_lambda        = 0.5;          % anten aralığı [lambda cinsinden]
SpeedOfLight    = 3e8;
Lambda          = SpeedOfLight / CarrierFreq;
T_sample        = 1 / Bandwidth;

%% =========================================================
%  2. FRAME ZAMANLAMA
%% =========================================================
zc_sequence     = generate_zadoff_chu(N, ZC_ROOT);
len_zc          = length(zc_sequence);
len_fmcw_block  = CPFMCWLen + FMCWLength;
len_data_block  = cp_len + N;
total_frame_len = len_zc + len_fmcw_block + len_data_block;
T_frame         = total_frame_len * T_sample;

NUM_SENSING_FRAMES = 256;

% ── Fiziksel limitler ──────────────────────────────────────
subcarrier_spacing = Bandwidth / FMCWLength;
R_max_unamb   = SpeedOfLight / (2 * subcarrier_spacing);     % ≈1920 m
R_res         = SpeedOfLight / (2 * Bandwidth);              % ≈7.5 m

% Velocity: PRI = T_frame
% Doppler frequency resolution: 1/(Nf * T_frame)
% Velocity resolution: Lambda * fd_res / 2 = Lambda / (2 * Nf * T_frame)
Nf = NUM_SENSING_FRAMES;
v_res         = Lambda / (2 * Nf * T_frame);
v_max_unamb   = Lambda / (4 * T_frame);  % Nyquist: ±v_max

Nr = FMCWLength;
Na = 32;                    % uzamsal FFT boyutu (zero-padding)

fprintf('=== Sensing Parametreleri ===\n');
fprintf('  Max Menzil        : %.2f m\n',   R_max_unamb);
fprintf('  Menzil Çözünürlük : %.4f m\n',   R_res);
fprintf('  Max Hız           : %.4f m/s\n', v_max_unamb);
fprintf('  Hız Çözünürlük    : %.6f m/s\n', v_res);

%% =========================================================
%  3. FMCW REFERANS SİNYALİ
%% =========================================================
pilot_fresnel       = zeros(FMCWLength, 1);
pilot_fresnel(1)    = sqrt(FMCWLength);
fmcw_pilot_time     = idfnt(pilot_fresnel, FMCWLength);
fmcw_pilot_freq_ref = fft(fmcw_pilot_time);

%% =========================================================
%  4. HEDEF TANIMI
%% =========================================================
rng(42);
NumberOfTargets = 4;
min_sep_range   = 20;
min_sep_angle   = 10;

target_ranges     = zeros(1, NumberOfTargets);
target_velocities = zeros(1, NumberOfTargets);
target_angles     = zeros(1, NumberOfTargets);   % derece

for t = 1:NumberOfTargets
    valid_target = false; attempts = 0;
    while ~valid_target && attempts < 5000
        c_range = 10  + rand * (R_max_unamb * 0.8);
        c_vel   = 5   + rand * 30;
        c_angle = 10  + rand * 40;
        too_close = false;
        if t > 1
            for p = 1:t-1
                if (abs(c_range-target_ranges(p)) < min_sep_range) || ...
                   (abs(c_angle-target_angles(p)) < min_sep_angle)
                    too_close = true; break;
                end
            end
        end
        if ~too_close
            valid_target          = true;
            target_ranges(t)      = c_range;
            target_velocities(t)  = c_vel;
            target_angles(t)      = c_angle;
        end
        attempts = attempts + 1;
    end
    if ~valid_target
        target_ranges(t) = 30+(t-1)*30; target_velocities(t)=10+(t-1)*5; target_angles(t)=15+(t-1)*10;
    end
    fprintf('  Hedef %d → R=%.2f m | v=%.2f m/s | θ=%.2f°\n', ...
            t, target_ranges(t), target_velocities(t), target_angles(t));
end

%% =========================================================
%  5. VELOCITY GRID - DÜZELTILMIŞ
%% =========================================================
% fftshift sonrası velocity axis:
% bin index k = 1, 2, ..., Nf
% fftshift öncesi: bin 1 = DC (v=0), bin 2 = +1*v_res, ..., bin Nf/2+1 = ±Nyquist, ...
% fftshift sonrası: bin 1 = -Nf/2 * v_res, ..., bin Nf/2+1 = 0, ..., bin Nf = +(Nf/2-1)*v_res
%
% DOĞRU FORMÜL: 
%   velocity(k) = (k - Nf/2 - 1) * v_res   for k = 1..Nf
%   k = 1        => v = -Nf/2 * v_res = -v_max_unamb (yaklaşık)
%   k = Nf/2 + 1 => v = 0
%   k = Nf       => v = (Nf/2 - 1) * v_res

% Velocity axis (doğrulama için)
velocity_axis = ((1:Nf) - Nf/2 - 1) * v_res;
fprintf('  Velocity axis check: min=%.2f, max=%.2f m/s\n', min(velocity_axis), max(velocity_axis));

% Range axis
range_axis = (0:Nr-1) * (R_max_unamb / Nr);

% Angle axis
sin_axis      = (-Na/2 : Na/2-1) / (Na * d_lambda);   % sin(θ)
valid_mask    = abs(sin_axis) <= 1;
angle_axis    = zeros(1, Na);
angle_axis(valid_mask)  = asind(sin_axis(valid_mask));
angle_axis(~valid_mask) = NaN;

%% =========================================================
%  6. SNR TARAMA
%% =========================================================
SNR_dB_vec   = -40:2:30;
num_snr      = length(SNR_dB_vec);
NUM_MC       = 100;

RMSE_range    = zeros(NumberOfTargets, num_snr);
RMSE_velocity = zeros(NumberOfTargets, num_snr);
RMSE_angle    = zeros(NumberOfTargets, num_snr);

fprintf('\n=== RMSE Simülasyonu Başlıyor (MC=%d) ===\n', NUM_MC);

for snr_idx = 1:num_snr
    SNR_lin = 10^(SNR_dB_vec(snr_idx)/10);

    err_r2 = zeros(1,NumberOfTargets);
    err_v2 = zeros(1,NumberOfTargets);
    err_a2 = zeros(1,NumberOfTargets);
    cnt    = zeros(1,NumberOfTargets);

    for mc = 1:NUM_MC

        %% -- 6a. Radar veri küpü -------------------------
        H_hat = zeros(Nr, Nf, N_Rx);
        
        % DÜZELTME: Sabit genlikli (Swerling-0 / AWGN) hedef modeli
        target_amps = exp(1j * 2 * pi * rand(1, NumberOfTargets));

        for frm = 1:Nf
            rx_echo = zeros(Nr, N_Rx);

            for t = 1:NumberOfTargets
                R_t     = target_ranges(t);
                v_t     = target_velocities(t);
                theta_t = target_angles(t);          % derece

                % Round-trip delay [sample -- kesirli]
                tau_samples = 2 * R_t * Bandwidth / SpeedOfLight;

                % Doppler fazı (slow-time)
                fd      = 2 * v_t / Lambda;          % Doppler frekansı [Hz]
                phi_d   = 2*pi * fd * (frm-1) * T_frame;

                % Frekans-domain gecikme
                freq_bins   = (0:Nr-1).';
                delay_phase = exp(-1j * 2*pi * freq_bins * tau_samples / Nr);

                % ULA steering vektörü
                steering_vec = exp(1j * 2*pi * d_lambda * sind(theta_t) * (0:N_Rx-1).');

                % DÜZELTME: Sabit target_amp kullanımı
                target_amp = target_amps(t);

                echo_freq = fmcw_pilot_freq_ref .* delay_phase ...
                            * exp(1j*phi_d) * target_amp;

                for ant = 1:N_Rx
                    rx_echo(:, ant) = rx_echo(:, ant) + echo_freq * steering_vec(ant);
                end
            end
            % ... (Gürültü ve H_hat atama kısımları aynı kalacak)

            % Gürültü ekle
            sig_pwr   = mean(abs(rx_echo(:)).^2);
            noise_pwr = max(sig_pwr / SNR_lin, 1e-15);
            noise     = sqrt(noise_pwr/2) * ...
                        (randn(Nr, N_Rx) + 1j*randn(Nr, N_Rx));
            rx_noisy  = rx_echo + noise;

            % LS kanal tahmini
            for ant = 1:N_Rx
                H_hat(:, frm, ant) = rx_noisy(:, ant) ./ fmcw_pilot_freq_ref;
            end
        end

        %% ── 6b. 3D Güç Küpü (Paper Eq.10) ──────────────
        % DÜZELTME: 2D Hamming Window uygulanıyor.
        win_r = hamming(Nr);       % Fast-time penceresi (Range)
        win_d = hamming(Nf).';     % Slow-time penceresi (Doppler)
        win_2d = win_r .* win_d;   % 2D Pencere Matrisi [Nr x Nf]

        RD_cube = zeros(Nr, Nf, N_Rx);
        for ant = 1:N_Rx
            % EKSİK OLAN KISIM: IFFT öncesi win_2d çarpımı eklendi!
            H_windowed = H_hat(:,:,ant) .* win_2d; 
            RD_cube(:,:,ant) = ifft(H_windowed, Nr, 1);
        end

        % Adım 2: Slow-time FFT + fftshift (Doppler)
        for ant = 1:N_Rx
            RD_cube(:,:,ant) = fftshift(fft(RD_cube(:,:,ant), Nf, 2), 2);
        end

        % 2-D güç haritası (koherent olmayan uzamsal entegrasyon)
        RD_map = sum(abs(RD_cube).^2, 3);   % [Nr x Nf]

        %% ── 6c. Peak detection + sub-bin interpolation ──
        for t = 1:NumberOfTargets
            R_true     = target_ranges(t);
            v_true     = target_velocities(t);
            theta_true = target_angles(t);

            %% — Beklenen range bin —
            r_bin_true = round(R_true / (R_max_unamb/Nr)) + 1;
            r_bin_true = clamp(r_bin_true, 1, Nr);

            %% — Beklenen velocity bin (DÜZELTILDI) —
            % Pozitif hız için: fftshift sonrası bin = Nf/2 + 1 + round(v/v_res)
            % Genel formül: bin = round(v/v_res) + Nf/2 + 1
            % Velocity wrap için: v_wrap = mod(v + v_max, 2*v_max) - v_max
            v_wrap = mod(v_true + v_max_unamb, 2*v_max_unamb) - v_max_unamb;
            d_bin_true = round(v_wrap / v_res) + Nf/2 + 1;
            d_bin_true = clamp(d_bin_true, 1, Nf);

            %% — Yerel pencere —
            r_win = max(3, ceil(2*R_res/(R_max_unamb/Nr)));
            d_win = 5;  % velocity için biraz daha geniş pencere

            r_lo = clamp(r_bin_true - r_win, 1, Nr);
            r_hi = clamp(r_bin_true + r_win, 1, Nr);
            d_lo = clamp(d_bin_true - d_win, 1, Nf);
            d_hi = clamp(d_bin_true + d_win, 1, Nf);

            local_map = RD_map(r_lo:r_hi, d_lo:d_hi);
            [~, peak_lin] = max(local_map(:));
            [pr, pd]      = ind2sub(size(local_map), peak_lin);
            r_peak = r_lo + pr - 1;
            d_peak = d_lo + pd - 1;

            %% ── Range: parabolic sub-bin interpolation ──
            % DÜZELTME: Güç (RD_map) yerine Genlik (sqrt) veriyoruz
            r_peak_interp = parabolic_interp(sqrt(RD_map(:,d_peak)), r_peak, Nr);
            R_est = (r_peak_interp - 1) * (R_max_unamb / Nr);

            %% ── Velocity: parabolic sub-bin interpolation ──
            % DÜZELTME: Güç yerine Genlik (sqrt) veriyoruz
            d_peak_interp = parabolic_interp(sqrt(RD_map(r_peak,:)'), d_peak, Nf);
            v_est = (d_peak_interp - (Nf/2 + 1)) * v_res;

            %% ── Angle: uzamsal FFT + parabolic interp ──
            spatial_vec = squeeze(RD_cube(r_peak, d_peak, :));   % [N_Rx x 1]
            
            % DÜZELTME: Karesi (.^2) kaldırıldı, sadece genlik (abs) kullanıyoruz
            angle_spec  = fftshift(abs(fft(spatial_vec, Na)));

            % Sadece fiziksel bölge (|sin|≤1)
            masked = angle_spec;
            masked(~valid_mask) = 0;
            [~, a_peak] = max(masked);

            a_peak_interp = parabolic_interp(angle_spec, a_peak, Na);
            sin_est = (a_peak_interp - Na/2 - 1) / (Na * d_lambda);
            sin_est = max(-1, min(1, sin_est));
            theta_est = asind(sin_est);

            %% — Hata biriktir —
            err_r2(t) = err_r2(t) + (R_est     - R_true    )^2;
            err_v2(t) = err_v2(t) + (v_est     - v_true    )^2;
            err_a2(t) = err_a2(t) + (theta_est - theta_true)^2;
            cnt(t)    = cnt(t) + 1;
        end

    end % Monte Carlo

    for t = 1:NumberOfTargets
        if cnt(t) > 0
            RMSE_range(t,snr_idx)    = sqrt(err_r2(t)/cnt(t));
            RMSE_velocity(t,snr_idx) = sqrt(err_v2(t)/cnt(t));
            RMSE_angle(t,snr_idx)    = sqrt(err_a2(t)/cnt(t));
        end
    end

    fprintf('SNR=%4d dB | R_RMSE(T1)=%.4f m | V_RMSE(T1)=%.4f m/s | A_RMSE(T1)=%.4f deg\n', ...
            SNR_dB_vec(snr_idx), RMSE_range(1,snr_idx), ...
            RMSE_velocity(1,snr_idx), RMSE_angle(1,snr_idx));
end

%% =========================================================
%  7. CRAMER-RAO ALT SINIRLARI
%% =========================================================
SNR_lin_vec = 10.^(SNR_dB_vec/10);

% Range CRB
CRB_range    = SpeedOfLight ./ (4*pi*Bandwidth * sqrt(2 * SNR_lin_vec * Nf * N_Rx));

% Velocity CRB
T_obs        = Nf * T_frame;
CRB_velocity = Lambda ./ (4*pi*T_obs * sqrt(2 * SNR_lin_vec * Nr * N_Rx));

% Angle CRB (ULA, ortalama açı)
theta_mean_rad = deg2rad(mean(target_angles));
CRB_angle_rad  = 1 ./ (pi * (d_lambda) * N_Rx * cos(theta_mean_rad) .* sqrt(2 * SNR_lin_vec * Nr * Nf));
CRB_angle      = rad2deg(CRB_angle_rad);


%% =========================================================
%  8. GRAFİKLER
%% =========================================================
colors  = {'#E63946','#2196F3','#4CAF50','#FF9800'};
markers = {'o','s','^','d'};
lw = 2;  ms = 7;

leg_str = arrayfun(@(t) sprintf('T%d  R=%.0fm v=%.1fm/s θ=%.0f°', ...
          t, target_ranges(t), target_velocities(t), target_angles(t)), ...
          1:NumberOfTargets, 'UniformOutput', false);

% Simülasyon kodunun en sonuna eklenecek kaydetme komutu:
save('ocdm_fmcw_radar_rmse.mat', ...
     'SNR_dB_vec', ...
     'RMSE_range', 'RMSE_velocity', 'RMSE_angle', ...
     'CRB_range', 'CRB_velocity', 'CRB_angle', ...
     'NumberOfTargets', 'target_ranges', 'target_velocities', 'target_angles');

%% Grafik 1 — Range RMSE
figure('Name','Range RMSE','Position',[80 80 720 500]);
for t = 1:NumberOfTargets
    semilogy(SNR_dB_vec, RMSE_range(t,:), '-', 'Color', colors{t}, ...
             'Marker', markers{t}, 'LineWidth', lw, 'MarkerSize', ms, ...
             'DisplayName', leg_str{t}); hold on;
end
semilogy(SNR_dB_vec, CRB_range, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB');
grid on; grid minor;
xlabel('SNR (dB)', 'FontSize', 13);
ylabel('RMSE_{Range} (m)', 'FontSize', 13);
title('Range Estimation RMSE vs SNR — OCDM-FMCW', 'FontSize', 13);
legend('Location','southwest','FontSize',9);
set(gca,'YScale','log','FontSize',12); xlim([-40 30]);

%% Grafik 2 — Velocity RMSE
figure('Name','Velocity RMSE','Position',[100 100 720 500]);
for t = 1:NumberOfTargets
    semilogy(SNR_dB_vec, RMSE_velocity(t,:), '-', 'Color', colors{t}, ...
             'Marker', markers{t}, 'LineWidth', lw, 'MarkerSize', ms, ...
             'DisplayName', leg_str{t}); hold on;
end
semilogy(SNR_dB_vec, CRB_velocity, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB');
grid on; grid minor;
xlabel('SNR (dB)', 'FontSize', 13);
ylabel('RMSE_{Velocity} (m/s)', 'FontSize', 13);
title('Velocity Estimation RMSE vs SNR — OCDM-FMCW', 'FontSize', 13);
legend('Location','southwest','FontSize',9);
set(gca,'YScale','log','FontSize',12); xlim([-40 30]);

%% Grafik 3 — Angle RMSE
figure('Name','Angle RMSE','Position',[120 120 720 500]);
for t = 1:NumberOfTargets
    semilogy(SNR_dB_vec, RMSE_angle(t,:), '-', 'Color', colors{t}, ...
             'Marker', markers{t}, 'LineWidth', lw, 'MarkerSize', ms, ...
             'DisplayName', leg_str{t}); hold on;
end
semilogy(SNR_dB_vec, CRB_angle, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB');
grid on; grid minor;
xlabel('SNR (dB)', 'FontSize', 13);
ylabel('RMSE_{Angle} (deg)', 'FontSize', 13);
title('Angle Estimation RMSE vs SNR — OCDM-FMCW', 'FontSize', 13);
legend('Location','southwest','FontSize',9);
set(gca,'YScale','log','FontSize',12); xlim([-40 30]);

fprintf('\n=== Simülasyon Tamamlandı ===\n');

%% =========================================================
%  YARDIMCI FONKSİYONLAR
%% =========================================================

% Parabolic (quadratic) sub-bin interpolation
function p_interp = parabolic_interp(vec, p0, N)
    p0 = round(p0);
    if p0 <= 1 || p0 >= N
        p_interp = double(p0);
        return;
    end
    alpha = abs(vec(p0-1));
    beta  = abs(vec(p0));
    gamma = abs(vec(p0+1));
    denom = (alpha - 2*beta + gamma);
    if abs(denom) < 1e-12
        p_interp = double(p0);
    else
        p_interp = double(p0) + 0.5*(alpha - gamma) / denom;  % İşaret düzeltildi
    end
end

% Değeri [lo, hi] aralığına sıkıştır
function y = clamp(x, lo, hi)
    y = max(lo, min(hi, x));
end

function zc_seq = generate_zadoff_chu(N, u)
    n = (0:N-1).';
    if mod(N,2)==0, zc_seq = exp(-1j*pi*u*(n.^2)/N);
    else,           zc_seq = exp(-1j*pi*u*n.*(n+1)/N); end
end

function output = idfnt(input, N)
    theta1 = generate_theta1(N);
    theta2 = generate_theta2(N);
    output = ifft(input .* conj(theta2)) * sqrt(N) .* conj(theta1);
end

function theta1 = generate_theta1(N)
    m = (0:N-1).';
    if mod(N,2)==0, theta1 = exp(-1j*pi/4)*exp( 1j*pi/N*m.^2);
    else, theta1 = exp(-1j*pi/4)*exp(1j*pi/(4*N))*exp(1j*pi/N*(m.^2+m)); end
end

function theta2 = generate_theta2(N)
    n = (0:N-1).';
    if mod(N,2)==0, theta2 = exp(1j*pi/N*n.^2);
    else,           theta2 = exp(1j*pi/N*(n.^2-n)); end
end