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

f = figure('Position', [100, 100, 2500, 1600], 'Name', 'AMBIGUITY FUNCTION COMPARISON: Comb vs Block');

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

exportgraphics(f, '../Figures/ocdm_pilot_comb_block_af.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plotting the Ambiguity Function Comparison OCDM-FMCW

ac_doppler     = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').ac_doppler;
ac_range       = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').ac_range;
range_axis_amb = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').range_axis_amb;
v_axis_kmh     = load('../SimulationResultsMatFiles/ocdm_fmcw_af.mat').v_axis_kmh;

f = figure('Position', [100, 100, 2500, 1600], 'Name', 'OCDM-FMCW AMBIGUITY FUNCTION');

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

exportgraphics(f, '../Figures/ocdm_fmcw_af.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);

%% Plotting the Ambiguity Function Comparison OCDM-FMCW

AF_Doppler_dB = load('../SimulationResultsMatFiles/ofdm_af.mat').AF_Doppler_dB;
AF_Range_dB   = load('../SimulationResultsMatFiles/ofdm_af.mat').AF_Range_dB;
Range_Axis_m  = load('../SimulationResultsMatFiles/ofdm_af.mat').Range_Axis_m;
v_sweep_kmh   = load('../SimulationResultsMatFiles/ofdm_af.mat').v_sweep_kmh;

f = figure('Position', [200, 200, 2500, 1600], 'Name', 'OCDM-FMCW AMBIGUITY FUNCTION');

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

exportgraphics(f, '../Figures/ofdm_af.pdf', 'ContentType', 'vector', 'BackgroundColor', 'none', 'Append', false);