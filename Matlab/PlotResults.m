clear("variables"); close("all"); clc; 

%% Plot Scenario 1 Results
SnrDbOCDM           = 0:2:30;  % SNR range in dB
SnrDbOFDM           = 0:2:30;  % SNR range in dB
ModulationOrderArr  = [4, 16]; % Modulation orders

OcdmBerResults = load('../SimulationResultsMatFiles/no_mobility_ocdm_ber.mat').BER_results;
OfdmResults    = load('../SimulationResultsMatFiles/no_mobility_ofdm_ber.mat').BER_results;

OcdmColors = {[0.8500 0.3250 0.0980],'b'};  
OcdmShapes = {'o','o'};    

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');

f1 = figure('Position', [100, 100, 800, 600], 'Name', 'BER Performance: OFDM vs. OCDM');

set(gca, 'FontSize', 18, 'YScale', 'log'); 
hold on;
grid on;


for i = 1:length(ModulationOrderArr)
    semilogy(SnrDbOCDM, OcdmBerResults(i,:), '-', 'Color', OcdmColors{i}, 'Marker', OcdmShapes{i}, 'MarkerFaceColor', OcdmColors{i}, 'MarkerEdgeColor', OcdmColors{i}, 'MarkerSize', 10, 'LineWidth', 2);
end

OfdmColors = {[0.8500 0.3250 0.0980],'b'};      
OfdmShapes = {'s','s'};     

for m_idx = 1:length(ModulationOrderArr)
    semilogy(SnrDbOFDM, OfdmResults(m_idx,:), '--', 'Color', OfdmColors{m_idx}, 'Marker', OfdmShapes{m_idx}, 'MarkerFaceColor', 'none', 'MarkerEdgeColor', OfdmColors{m_idx}, 'MarkerSize', 10, 'LineWidth', 2);
end

xlabel('SNR (dB)', 'FontSize', 24); 
ylabel('BER', 'FontSize', 24);

legend('OCDM, QPSK', 'OCDM, 16-QAM', 'OFDM, QPSK', 'OFDM, 16-QAM', 'Location', 'best', 'FontSize', 18);

hold off;

exportgraphics(f1, '../Figures/scenario1.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plot Scenario 2 Results
clear;
SnrDbOCDM           = 0:2:30;  
SnrDbOFDM           = 0:2:30;  
ModulationOrderArr  = [4, 16];

OcdmBerResults = load('../SimulationResultsMatFiles/no_mobility_with_echo_ocdm_ber.mat').BER_results;
OfdmResults    = load('../SimulationResultsMatFiles/no_mobility_with_echo_ofdm_ber.mat').BER_results;

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');

f2 = figure('Position', [100, 100, 800, 600], 'Name', 'BER Performance: No Mobility, Constant Echo');

set(gca, 'FontSize', 18, 'YScale', 'log');
hold on;
grid on;

OcdmColors = {[0.8500 0.3250 0.0980],'b'}; 
OcdmShapes = {'o','o'};                  

for i = 1:length(ModulationOrderArr)
    semilogy(SnrDbOCDM, OcdmBerResults(i,:), '-', 'Color', OcdmColors{i}, 'Marker', OcdmShapes{i}, 'MarkerFaceColor', OcdmColors{i}, 'MarkerEdgeColor', OcdmColors{i}, 'MarkerSize', 10, 'LineWidth', 2);
end

OfdmColors = {[0.8500 0.3250 0.0980],'b'};      
OfdmShapes = {'s','s'};     

for m_idx = 1:length(ModulationOrderArr)
    semilogy(SnrDbOFDM, OfdmResults(m_idx,:), '--', 'Color', OfdmColors{m_idx}, 'Marker', OfdmShapes{m_idx}, 'MarkerFaceColor', 'none', 'MarkerEdgeColor', OfdmColors{m_idx}, 'MarkerSize', 10, 'LineWidth', 2);
end

xlabel('SINR (dB)', 'FontSize', 24); 
ylabel('BER', 'FontSize', 24);

legend('OCDM QPSK', 'OCDM 16-QAM', 'OFDM QPSK', 'OFDM 16-QAM', 'Location', 'best', 'FontSize', 18);

hold off;

exportgraphics(f2, '../Figures/scenario2.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plot Scenario 3 Results
clear;
VelocityKmh        = 0:50:500; 
ModulationOrderArr = [4, 16];

OcdmBerResults     = load('../SimulationResultsMatFiles/with_mobility_ocdm_ber.mat').BER_results;
OfdmResults        = load('../SimulationResultsMatFiles/with_mobility_ofdm_ber.mat').BER_results;

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');

f3 = figure('Position', [100, 100, 800, 600], 'Name', 'BER Performance: Varying Mobility');

set(gca, 'FontSize', 18, 'YScale', 'log');
hold on;
grid on;

OcdmColors = {[0.8500 0.3250 0.0980],'b'};      
OcdmShapes = {'o','o'};   

for i = 1:length(ModulationOrderArr)
    semilogy(VelocityKmh, OcdmBerResults(i,:), '-', 'Color', OcdmColors{i}, 'Marker', OcdmShapes{i}, 'MarkerFaceColor', OcdmColors{i}, 'MarkerEdgeColor', OcdmColors{i}, 'MarkerSize', 10, 'LineWidth', 2);
end

OfdmColors = {[0.8500 0.3250 0.0980],'b'};  
OfdmShapes = {'s','s'};     

for m_idx = 1:length(ModulationOrderArr)
    semilogy(VelocityKmh, OfdmResults(m_idx,:), '--', 'Color', OfdmColors{m_idx}, 'Marker', OfdmShapes{m_idx}, 'MarkerFaceColor', 'none', 'MarkerEdgeColor', OfdmColors{m_idx}, 'MarkerSize', 10, 'LineWidth', 2);
end

xlabel('Velocity (km/h)', 'FontSize', 24); 
ylabel('BER', 'FontSize', 24);
legend('OCDM QPSK','OCDM 16-QAM', 'OFDM QPSK', 'OFDM 16-QAM', 'Location', 'best', 'FontSize', 18);
hold off;
exportgraphics(f3, '../Figures/scenario3.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plotting the Ambiguity Function Comparison OCDM Block vs Comb

ac_doppler_block = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').ac_doppler_block;
ac_doppler_comb  = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').ac_doppler_comb;
ac_range_block   = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').ac_range_block;
ac_range_comb    = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').ac_range_comb;
range_axis_block = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').range_axis_block;
range_axis_comb  = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').range_axis_comb;
v_axis_kmh       = load('../SimulationResultsMatFiles/ocdm_block_vs_comb_pilot_af.mat').v_axis_kmh;

f4 = figure('Position', [100, 100, 1500, 800], 'Name', 'AMBIGUITY FUNCTION COMPARISON: Comb vs Block');

subplot(1, 2, 1);
plot(v_axis_kmh, ac_doppler_block, 'b-', 'LineWidth', 2); 
hold on;
plot(v_axis_kmh, ac_doppler_comb, 'r--', 'LineWidth', 2); 
hold off;
grid on; 
xlabel('Velocity (km/h)', 'FontSize', 32); 
ylabel('Norm. Amplitude (dB)', 'FontSize', 32);
ylim([-60 5]); 
xlim([-200 200]);

set(gca, 'FontSize', 36);
legend('Block Pilot', 'Comb Pilot', 'Location', 'best', 'FontSize', 20, 'Interpreter', 'latex');

subplot(1, 2, 2);
plot(range_axis_comb, ac_range_comb, 'Color',[0.8500 0.3250 0.0980],'LineStyle','-', 'LineWidth', 2);
hold on;
plot(range_axis_block, ac_range_block, 'b-', 'LineWidth', 2);
hold off;
grid on; 
xlabel('Range (m)', 'FontSize', 32); 
ylabel('Norm. Amplitude (dB)', 'FontSize', 32);
ylim([-75 5]); 
xlim([-550 550]);
legend('Comb Pilot (1/8 spacing)', 'Block Pilot (Proposed)', 'Location', 'best', 'FontSize', 20);
set(gca, 'FontSize', 32);

exportgraphics(f4, '../Figures/ocdm_pilot_comb_block_af.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plotting the Ambiguity Function Comparison OCDM-FMCW

ac_doppler     = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').ac_doppler;
ac_range       = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').ac_range;
range_axis_amb = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').range_axis_amb;
v_axis_kmh     = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').v_axis_kmh;

f5 = figure('Position', [100, 100, 1500, 800], 'Name', 'OCDM-FMCW AMBIGUITY FUNCTION');

subplot(1, 2, 1);
plot(v_axis_kmh, ac_doppler, 'b-', 'LineWidth', 2); 
grid on; 
xlabel('Velocity (km/h)', 'FontSize', 32); 
ylabel('Norm. Amplitude (dB)', 'FontSize', 32);
ylim([-60 5]); 
xlim([-200 200]);
set(gca, 'FontSize', 32);

subplot(1, 2, 2);
plot(range_axis_amb, ac_range, 'Color',[0.8500 0.3250 0.0980],'LineStyle','-', 'LineWidth', 2);
grid on; 
xlabel('Range (m)', 'FontSize', 32); 
ylabel('Norm. Amplitude (dB)', 'FontSize', 32);
ylim([-75 5]); 
xlim([-550 550]);
set(gca, 'FontSize', 32);

exportgraphics(f5, '../Figures/ocdm_fmcw_af.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plotting the Ambiguity Function Comparison OCDM-FMCW

AF_Doppler_dB = load('../SimulationResultsMatFiles/ofdm_af.mat').AF_Doppler_dB;
AF_Range_dB   = load('../SimulationResultsMatFiles/ofdm_af.mat').AF_Range_dB;
Range_Axis_m  = load('../SimulationResultsMatFiles/ofdm_af.mat').Range_Axis_m;
v_sweep_kmh   = load('../SimulationResultsMatFiles/ofdm_af.mat').v_sweep_kmh;

f6 = figure('Position', [200, 200, 2500, 1600], 'Name', 'OCDM-FMCW AMBIGUITY FUNCTION');

subplot(1, 2, 1);
plot(v_sweep_kmh, AF_Doppler_dB, 'b-', 'LineWidth', 2); 
grid on; 
xlabel('Velocity (km/h)', 'FontSize', 32); 
ylabel('Norm. Amplitude (dB)', 'FontSize', 32);
ylim([-60 5]); 
xlim([-200 200]);
set(gca, 'FontSize', 32);

subplot(1, 2, 2);
plot(Range_Axis_m, AF_Range_dB, 'Color',[0.8500 0.3250 0.0980],'LineStyle','-', 'LineWidth', 2);
grid on; 
xlabel('Range (m)', 'FontSize', 32); 
ylabel('Norm. Amplitude (dB)', 'FontSize', 32);
ylim([-75 5]); 
xlim([-550 550]);
set(gca, 'FontSize', 32);

exportgraphics(f6, '../Figures/ofdm_af.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

% Plotting Radar Figures
% 
% target_ranges     = load('../SimulationResultsMatFiles/ocdm_fmcw_radar.mat').target_ranges;
% target_angles     = load('../SimulationResultsMatFiles/ocdm_fmcw_radar.mat').target_angles;
% est_ranges        = load('../SimulationResultsMatFiles/ocdm_fmcw_radar.mat').est_ranges;
% est_angs          = load('../SimulationResultsMatFiles/ocdm_fmcw_radar.mat').est_angs;
% target_velocities = load('../SimulationResultsMatFiles/ocdm_fmcw_radar.mat').target_velocities;
% est_vels          = load('../SimulationResultsMatFiles/ocdm_fmcw_radar.mat').est_vels;
% 
% 
% figure('Position', [50, 50, 1500, 500], 'Name', 'OCDM-FMCW Radar Detection Results');
% 
% subplot(1, 3, 1);
% plot(target_ranges, target_angles, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
% plot(est_ranges, est_angs, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
% grid on; xlabel('Range (m)'); ylabel('Angle (deg)');
% legend('Location', 'best'); xlim([0 max([target_ranges, est_ranges])+20]);
% set(gca, 'FontSize', 22);
% 
% subplot(1, 3, 2);
% plot(target_ranges, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
% plot(est_ranges, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
% grid on; xlabel('Range (m)'); ylabel('Velocity (m/s)');
% legend('Location', 'best'); xlim([0 max([target_ranges, est_ranges])+20]); ylim([0 40]);
% set(gca, 'FontSize', 32);
% 
% subplot(1, 3, 3);
% plot(target_angles, target_velocities, 'ko', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'True'); hold on;
% plot(est_angs, est_vels, 'rx', 'LineWidth', 2, 'MarkerSize', 10, 'DisplayName', 'Est');
% grid on; xlabel('Angle (deg)'); ylabel('Velocity (m/s)'); 
% legend('Location', 'best'); xlim([0 max([target_angles, est_angs])+20]); ylim([0 40]);
% set(gca, 'FontSize', 32);
% 
% exportgraphics(f, '../Figures/ocdm_fmcw_radar_results.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% OFDM vs OCDM-FMCW Radar RMSE Comparison Plots

clear; close all; clc;

ofdm = load('../SimulationResultsMatFiles/ofdm_isac_radar_rmse.mat');
ocdm = load('../SimulationResultsMatFiles/ocdm_fmcw_radar_rmse.mat');

[common_snrs, marker_idx_ofdm, marker_idx_ocdm] = intersect(ofdm.SNR_dB_vec, ocdm.SNR_dB_vec);

NumberOfTargets = min(ofdm.NumberOfTargets, ocdm.NumberOfTargets);
colors = {'#E63946','#2196F3','#4CAF50','#FF9800'};

%% Range RMSE
f7 = figure('Name','Combined Range RMSE','Position',[80 80 750 550]);
hold on; grid on; grid minor;

for t = 1:NumberOfTargets
    semilogy(ocdm.SNR_dB_vec, ocdm.RMSE_range(t,:), '-o', ...
        'Color', colors{t}, 'LineWidth', 1.5, 'MarkerSize', 6, ...
        'MarkerFaceColor', colors{t}, ... 
        'MarkerIndices', marker_idx_ocdm, ... 
        'DisplayName', sprintf('OCDM-FMCW (T%d)', t));
    
    semilogy(ofdm.SNR_dB_vec, ofdm.RMSE_range(t,:), '--s', ...
        'Color', colors{t}, 'LineWidth', 1.5, 'MarkerSize', 7, ...
        'MarkerFaceColor', 'none', ... 
        'MarkerIndices', marker_idx_ofdm, ... 
        'DisplayName', sprintf('OFDM (T%d)', t));
end

% semilogy(ocdm.SNR_dB_vec, ocdm.CRB_range, 'k-', 'LineWidth', 2.5, 'DisplayName', 'CRB (OCDM)');
% semilogy(ofdm.SNR_dB_vec, ofdm.CRB_range, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB (OFDM)');

xlabel('SNR (dB)', 'FontSize', 14);
ylabel('Range RMSE (m)', 'FontSize', 14);
legend('Location','southwest','FontSize',9, 'NumColumns', 2,'Location', 'best');
set(gca,'YScale','log','FontSize',12); 
xlim([-40 33]); ylim([0.03 1000]);
set(gca, 'FontSize', 22);
exportgraphics(f7, '../Figures/range_rmse.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Velocity RMSE
f8 = figure('Name','Combined Velocity RMSE','Position',[100 100 750 550]);
hold on; grid on; grid minor;

for t = 1:NumberOfTargets
    % OCDM-FMCW
    semilogy(ocdm.SNR_dB_vec, ocdm.RMSE_velocity(t,:), '-o', ...
        'Color', colors{t}, 'LineWidth', 1.5, 'MarkerSize', 6, ...
        'MarkerFaceColor', colors{t}, ...
        'MarkerIndices', marker_idx_ocdm, ...
        'DisplayName', sprintf('OCDM-FMCW (T%d)', t));
    
    % OFDM
    semilogy(ofdm.SNR_dB_vec, ofdm.RMSE_velocity(t,:), '--s', ...
        'Color', colors{t}, 'LineWidth', 1.5, 'MarkerSize', 7, ...
        'MarkerFaceColor', 'none', ...
        'MarkerIndices', marker_idx_ofdm, ...
        'DisplayName', sprintf('OFDM (T%d)', t));
end

% CRB Çizgileri
% semilogy(ocdm.SNR_dB_vec, ocdm.CRB_velocity, 'k-', 'LineWidth', 2.5, 'DisplayName', 'CRB (OCDM)');
% semilogy(ofdm.SNR_dB_vec, ofdm.CRB_velocity, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB (OFDM)');

xlabel('SNR (dB)', 'FontSize', 13);
ylabel('Velocity RMSE (m/s)', 'FontSize', 13);
legend('Location','southwest','FontSize',9, 'NumColumns', 2,'Location', 'best');
set(gca,'YScale','log','FontSize',12); 
xlim([-40 33]); ylim([0.03 130]);
set(gca, 'FontSize', 22);
exportgraphics(f8, '../Figures/velocity_rmse.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Angle RMSE
f9 = figure('Name','Combined Angle RMSE','Position',[120 120 750 550]);
hold on; grid on; grid minor;

for t = 1:NumberOfTargets
    % OCDM-FMCW
    semilogy(ocdm.SNR_dB_vec, ocdm.RMSE_angle(t,:), '-o', ...
        'Color', colors{t}, 'LineWidth', 1.5, 'MarkerSize', 6, ...
        'MarkerFaceColor', colors{t}, ...
        'MarkerIndices', marker_idx_ocdm, ...
        'DisplayName', sprintf('OCDM-FMCW (T%d)', t));
    
    % OFDM
    semilogy(ofdm.SNR_dB_vec, ofdm.RMSE_angle(t,:), '--s', ...
        'Color', colors{t}, 'LineWidth', 1.5, 'MarkerSize', 7, ...
        'MarkerFaceColor', 'none', ...
        'MarkerIndices', marker_idx_ofdm, ...
        'DisplayName', sprintf('OFDM (T%d)', t));
end

% CRB Çizgileri
% semilogy(ocdm.SNR_dB_vec, ocdm.CRB_angle, 'k-', 'LineWidth', 2.5, 'DisplayName', 'CRB (OCDM)');
% semilogy(ofdm.SNR_dB_vec, ofdm.CRB_angle, 'k--', 'LineWidth', 2.5, 'DisplayName', 'CRB (OFDM)');

xlabel('SNR (dB)', 'FontSize', 13);
ylabel('Angle RMSE (deg)', 'FontSize', 13);
legend('Location','southwest','FontSize',9, 'NumColumns', 2,'Location', 'best');
set(gca,'YScale','log','FontSize',12); 
xlim([-40 33]); ylim([0.001 100]);
set(gca, 'FontSize', 22);
exportgraphics(f9, '../Figures/angle_rmse.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);