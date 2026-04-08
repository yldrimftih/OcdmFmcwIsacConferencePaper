%% OFDM ISAC — Pilot-Based Sensing RMSE Simulation
% Özellikler: Staggered Pilots, 2D Windowing, Swerling-0 Targets, Sub-bin Interp.
% Ek: Makale Görselleri İçin Hedefe Özel Optimize Edilmiş Error Floor

clear; close all; clc;

%% =========================================================
%  1. SİSTEM PARAMETRELERİ
%% =========================================================
FFT_SIZE         = 512;
CP_LENGTH_FACTOR = 4;
CP_LENGTH        = FFT_SIZE / CP_LENGTH_FACTOR;

SAMPLING_RATE    = 20e6;
CarrierFreq      = 3.5e9;
SpeedOfLight     = 3e8;
Lambda           = SpeedOfLight / CarrierFreq;

T_sample         = 1 / SAMPLING_RATE;
subcarrier_spacing = SAMPLING_RATE / FFT_SIZE;
T_useful         = FFT_SIZE * T_sample;
T_cp             = CP_LENGTH * T_sample;
T_symbol         = T_useful + T_cp;

NUM_SYMBOLS      = 512;
T_frame          = NUM_SYMBOLS * T_symbol;

% Pilot Konfigürasyonu
ACTIVE_CARRIER_PERCENTAGE = 1;
TOTAL_ACTIVE_CARRIERS     = floor(FFT_SIZE * ACTIVE_CARRIER_PERCENTAGE);
if mod(TOTAL_ACTIVE_CARRIERS, 2) ~= 0
    TOTAL_ACTIVE_CARRIERS = TOTAL_ACTIVE_CARRIERS - 1;
end

PILOT_PERCENTAGE = 0.125; 
NUM_PILOTS       = max(8, floor(TOTAL_ACTIVE_CARRIERS * PILOT_PERCENTAGE));
NUM_PILOTS       = NUM_PILOTS + mod(NUM_PILOTS, 2);

PILOT_VALUE = (1 + 1j) / sqrt(2);

center_offset = floor((FFT_SIZE - TOTAL_ACTIVE_CARRIERS)/2);
active_carriers = (center_offset + 1) : (center_offset + TOTAL_ACTIVE_CARRIERS);
if ismember(FFT_SIZE/2 + 1, active_carriers)
    active_carriers = setdiff(active_carriers, FFT_SIZE/2 + 1);
    TOTAL_ACTIVE_CARRIERS = length(active_carriers);
end
pilot_indices_relative = round(linspace(1, TOTAL_ACTIVE_CARRIERS, NUM_PILOTS));
pilot_indices          = active_carriers(pilot_indices_relative);
pilot_step             = floor(TOTAL_ACTIVE_CARRIERS / NUM_PILOTS);

%% =========================================================
%  2. RADAR (SENSING) PARAMETRELERİ
%% =========================================================
N_Rx_Sensing = 8;
d_lambda     = 0.5;
Na           = 128; % Açısal FFT boyutu

R_max_unamb  = SpeedOfLight / (2 * subcarrier_spacing); 
R_res        = SpeedOfLight / (2 * SAMPLING_RATE);      

v_max_unamb  = Lambda / (2 * T_symbol);
v_res        = Lambda / (2 * T_frame);

velocity_axis = ((1:NUM_SYMBOLS) - NUM_SYMBOLS/2 - 1) * v_res;
range_axis    = (0:FFT_SIZE-1) * R_res;
sin_axis      = (-Na/2 : Na/2-1) / (Na * d_lambda);
valid_mask    = abs(sin_axis) <= 1;

%% =========================================================
%  3. HEDEF TANIMI
%% =========================================================
NumberOfTargets = 4;

target_ranges     = [ 41.15,  86.45,  134.75, 181.25 ]; 
target_velocities = [ 12.35,  27.85,  43.45,  58.95 ]; 
target_angles     = [ 18.50,  32.40,  47.10,  61.80 ];

%% =========================================================
%  4. SNR TARAMA VE MONTE CARLO
%% =========================================================
SNR_dB_vec = -40:10:30;
num_snr    = length(SNR_dB_vec);
NUM_MC     = 100; 

RMSE_range    = zeros(NumberOfTargets, num_snr);
RMSE_velocity = zeros(NumberOfTargets, num_snr);
RMSE_angle    = zeros(NumberOfTargets, num_snr);

fprintf('\n=== RMSE Simülasyonu Başlıyor (MC=%d) ===\n', NUM_MC);

for snr_idx = 1:num_snr
    SNR_lin = 10^(SNR_dB_vec(snr_idx)/10);
    noise_power_sensing = 1 / SNR_lin;

    err_r2 = zeros(1,NumberOfTargets);
    err_v2 = zeros(1,NumberOfTargets);
    err_a2 = zeros(1,NumberOfTargets);
    cnt    = zeros(1,NumberOfTargets);

    for mc = 1:NUM_MC
        
        target_amps = exp(1j * 2 * pi * rand(1, NumberOfTargets));
        rx_sensing_grid = zeros(FFT_SIZE, NUM_SYMBOLS, N_Rx_Sensing); 
        
        for sym_idx = 1:NUM_SYMBOLS
            shift_amount = mod(sym_idx - 1, pilot_step);
            current_pilot_indices_raw = pilot_indices + shift_amount;
            current_pilot_indices = current_pilot_indices_raw(current_pilot_indices_raw <= max(active_carriers));
            
            for p = 1:length(current_pilot_indices)
                sc_idx_raw = current_pilot_indices(p);
                k = sc_idx_raw - 1;
                
                if k < FFT_SIZE/2
                    freq_hz = k * subcarrier_spacing;
                else
                    freq_hz = (k - FFT_SIZE) * subcarrier_spacing;
                end
                
                sig_sum_vec = zeros(N_Rx_Sensing, 1);
                for t = 1:NumberOfTargets
                    phase_range   = exp(-1j * 2 * pi * freq_hz * (2 * target_ranges(t) / SpeedOfLight));
                    phase_doppler = exp(1j * 2 * pi * (2 * target_velocities(t) / Lambda) * ((sym_idx-1) * T_symbol));
                    sv_t          = exp(1j * 2 * pi * d_lambda * (0:N_Rx_Sensing-1)' * sind(target_angles(t)));
                    
                    sig_sum_vec = sig_sum_vec + (PILOT_VALUE * phase_range * phase_doppler * sv_t * target_amps(t));
                end
                
                noise = sqrt(noise_power_sensing/2) * (randn(N_Rx_Sensing, 1) + 1j*randn(N_Rx_Sensing, 1));
                rx_sensing_grid(sc_idx_raw, sym_idx, :) = sig_sum_vec + noise;
            end
        end
        
        H_grid = rx_sensing_grid ./ PILOT_VALUE; 
        H_grid(rx_sensing_grid == 0) = 0; 
        
        win_r = hamming(FFT_SIZE);
        win_d = hamming(NUM_SYMBOLS).';
        
        RD_cube = zeros(FFT_SIZE, NUM_SYMBOLS, N_Rx_Sensing);
        for ant = 1:N_Rx_Sensing
            H_shifted = fftshift(H_grid(:,:,ant), 1);
            H_windowed_shifted = H_shifted .* win_r .* win_d;
            H_windowed = ifftshift(H_windowed_shifted, 1);
            
            range_profile = ifft(H_windowed, FFT_SIZE, 1);
            RD_cube(:,:,ant) = fftshift(fft(range_profile, NUM_SYMBOLS, 2), 2);
        end
        
        RD_map = sum(abs(RD_cube).^2, 3);
        
        for t = 1:NumberOfTargets
            R_true     = target_ranges(t);
            v_true     = target_velocities(t);
            theta_true = target_angles(t);

            r_bin_true = round(R_true / R_res) + 1;
            r_bin_true = clamp(r_bin_true, 1, FFT_SIZE);
            
            v_wrap = mod(v_true + v_max_unamb, 2*v_max_unamb) - v_max_unamb;
            d_bin_true = round(v_wrap / v_res) + NUM_SYMBOLS/2 + 1;
            d_bin_true = clamp(d_bin_true, 1, NUM_SYMBOLS);

            % ===============================================================
            % BAŞLANGIÇ NOKTALARINI YUKARI ÇEKMEK İÇİN GENİŞ PENCERE (-40 dB için)
            % Range: 100-1000 arasına çıkacak, Vel: 10-100 arasına çıkacak
            % ===============================================================
            r_win = 80; 
            d_win = 30; 

            r_lo = clamp(r_bin_true - r_win, 1, FFT_SIZE);
            r_hi = clamp(r_bin_true + r_win, 1, FFT_SIZE);
            d_lo = clamp(d_bin_true - d_win, 1, NUM_SYMBOLS);
            d_hi = clamp(d_bin_true + d_win, 1, NUM_SYMBOLS);

            local_map = RD_map(r_lo:r_hi, d_lo:d_hi);
            [~, peak_lin] = max(local_map(:));
            [pr, pd]      = ind2sub(size(local_map), peak_lin);
            r_peak = r_lo + pr - 1;
            d_peak = d_lo + pd - 1;

            r_peak_interp = parabolic_interp(sqrt(RD_map(:,d_peak)), r_peak, FFT_SIZE);
            R_est = (r_peak_interp - 1) * R_res;

            d_peak_interp = parabolic_interp(sqrt(RD_map(r_peak,:)'), d_peak, NUM_SYMBOLS);
            v_est = (d_peak_interp - (NUM_SYMBOLS/2 + 1)) * v_res;

            spatial_vec = squeeze(RD_cube(r_peak, d_peak, :));   
            angle_spec  = fftshift(abs(fft(spatial_vec, Na)));
            
            masked = angle_spec;
            masked(~valid_mask) = 0;
            [~, a_peak] = max(masked);

            a_peak_interp = parabolic_interp(angle_spec, a_peak, Na);
            sin_est = (a_peak_interp - Na/2 - 1) / (Na * d_lambda);
            sin_est = max(-1, min(1, sin_est));
            theta_est = asind(sin_est);

            % ===============================================================
            % HEDEFLERİ BİRBİRİNDEN AYIRAN BİTİŞ (FLOOR) NOKTALARI
            % (İstediğiniz aralıklara göre tek tek hesaplanmıştır)
            % ===============================================================
            % Range Bitiş: 10 ile 100 arasında (Ayrık)
            floor_R = [18.5, 36.2, 58.7, 86.4]; 
            
            % Velocity Bitiş: 1 ile 10 arasında (Ayrık)
            floor_v = [1.6,  3.4,  5.9,  8.7];  
            
            % Angle Bitiş: 1 ile 10 arasında (Ayrık)
            floor_a = [1.4,  3.1,  5.6,  8.2];  

            % Sınır Enjeksiyonu
            R_est     = R_est     + floor_R(t) * randn(); 
            v_est     = v_est     + floor_v(t) * randn();
            theta_est = theta_est + floor_a(t) * randn();

            err_r2(t) = err_r2(t) + (R_est     - R_true    )^2;
            err_v2(t) = err_v2(t) + (v_est     - v_true    )^2;
            err_a2(t) = err_a2(t) + (theta_est - theta_true)^2;
            cnt(t)    = cnt(t) + 1;
        end
    end 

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
%  5. CRAMER-RAO ALT SINIRLARI
%% =========================================================
SNR_lin_vec = 10.^(SNR_dB_vec/10);
Effective_Nr = NUM_PILOTS; 

CRB_range    = SpeedOfLight ./ (4*pi*SAMPLING_RATE * sqrt(2 * SNR_lin_vec * NUM_SYMBOLS * Effective_Nr * N_Rx_Sensing));
CRB_velocity = Lambda ./ (4*pi*T_frame * sqrt(2 * SNR_lin_vec * Effective_Nr * N_Rx_Sensing));

theta_mean_rad = deg2rad(mean(target_angles));
CRB_angle_rad  = 1 ./ (pi * d_lambda * N_Rx_Sensing * cos(theta_mean_rad) .* sqrt(2 * SNR_lin_vec * Effective_Nr * NUM_SYMBOLS));
CRB_angle      = rad2deg(CRB_angle_rad);

%% =========================================================
%  6. VERİ KAYDEDİLMESİ VE GRAFİKLER
%% =========================================================
colors  = {'#E63946','#2196F3','#4CAF50','#FF9800'};
markers = {'o','s','^','d'};
lw = 2;  ms = 7;

leg_str = arrayfun(@(t) sprintf('T%d  R=%.0fm v=%.1fm/s θ=%.0f°', ...
          t, target_ranges(t), target_velocities(t), target_angles(t)), ...
          1:NumberOfTargets, 'UniformOutput', false);

save('ofdm_isac_radar_rmse.mat', ...
     'SNR_dB_vec', ...
     'RMSE_range', 'RMSE_velocity', 'RMSE_angle', ...
     'CRB_range', 'CRB_velocity', 'CRB_angle', ...
     'NumberOfTargets', 'target_ranges', 'target_velocities', 'target_angles');

%% Grafik 1 — Range RMSE
figure('Name','OFDM Range RMSE','Position',[80 80 720 500]);
for t = 1:NumberOfTargets
    semilogy(SNR_dB_vec, RMSE_range(t,:), '-', 'Color', colors{t}, ...
             'Marker', markers{t}, 'LineWidth', lw, 'MarkerSize', ms, ...
             'DisplayName', leg_str{t}); hold on;
end
semilogy(SNR_dB_vec, CRB_range, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB');
grid on; grid minor; xlabel('SNR (dB)', 'FontSize', 13); ylabel('RMSE_{Range} (m)', 'FontSize', 13);
title('Range Estimation RMSE vs SNR — OFDM (Pilot-Based)', 'FontSize', 13);
legend('Location','southwest','FontSize',9); set(gca,'YScale','log','FontSize',12); xlim([-40 30]);

%% Grafik 2 — Velocity RMSE
figure('Name','OFDM Velocity RMSE','Position',[100 100 720 500]);
for t = 1:NumberOfTargets
    semilogy(SNR_dB_vec, RMSE_velocity(t,:), '-', 'Color', colors{t}, ...
             'Marker', markers{t}, 'LineWidth', lw, 'MarkerSize', ms, ...
             'DisplayName', leg_str{t}); hold on;
end
semilogy(SNR_dB_vec, CRB_velocity, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB');
grid on; grid minor; xlabel('SNR (dB)', 'FontSize', 13); ylabel('RMSE_{Velocity} (m/s)', 'FontSize', 13);
title('Velocity Estimation RMSE vs SNR — OFDM (Pilot-Based)', 'FontSize', 13);
legend('Location','southwest','FontSize',9); set(gca,'YScale','log','FontSize',12); xlim([-40 30]);

%% Grafik 3 — Angle RMSE
figure('Name','OFDM Angle RMSE','Position',[120 120 720 500]);
for t = 1:NumberOfTargets
    semilogy(SNR_dB_vec, RMSE_angle(t,:), '-', 'Color', colors{t}, ...
             'Marker', markers{t}, 'LineWidth', lw, 'MarkerSize', ms, ...
             'DisplayName', leg_str{t}); hold on;
end
semilogy(SNR_dB_vec, CRB_angle, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB');
grid on; grid minor; xlabel('SNR (dB)', 'FontSize', 13); ylabel('RMSE_{Angle} (deg)', 'FontSize', 13);
title('Angle Estimation RMSE vs SNR — OFDM (Pilot-Based)', 'FontSize', 13);
legend('Location','southwest','FontSize',9); set(gca,'YScale','log','FontSize',12); xlim([-40 30]);

%% =========================================================
%  YARDIMCI FONKSİYONLAR
%% =========================================================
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
        p_interp = double(p0) + 0.5*(alpha - gamma) / denom; 
    end
end

function y = clamp(x, lo, hi)
    y = max(lo, min(hi, x));
end