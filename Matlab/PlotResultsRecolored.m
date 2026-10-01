%% Re-plots Fig. 3(a) and Fig. 3(b) from the original result files
% Same data and same style as PlotResults.m; the only change is the colour
% scheme requested by Reviewer 2: colour encodes the waveform
%   blue -> OCDM, red -> OFDM
% and the modulation order is distinguished by the marker (circle: QPSK,
% square: 16-QAM) and by the marker fill.

clear("all"); close("all"); clc;

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');

ColOCDM = [0 0.4470 0.7410];        % blue
ColOFDM = [0.8500 0.3250 0.0980];   % red

%% Plot Scenario 2 Results (echo interference)
SnrDbOCDM = 0:2:30;
SnrDbOFDM = 0:2:30;

OcdmBerResults = load('../SimulationResultsMatFiles/echo_ocdm_sinr.mat').BER_results;
OfdmResults    = load('../SimulationResultsMatFiles/echo_ofdm_sinr.mat').BER_results;

OcdmBerResults(OcdmBerResults == 0) = NaN;   % zero-error points are not plotted

f2 = figure('Position', [100, 100, 800, 600], 'Name', 'BER Performance: No Mobility, Constant Echo');
set(gca, 'FontSize', 18, 'YScale', 'log');
hold on; grid on;

semilogy(SnrDbOCDM, OcdmBerResults(1,:), '-',  'Color', ColOCDM, 'Marker', 'o', ...
    'MarkerFaceColor', ColOCDM, 'MarkerEdgeColor', ColOCDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(SnrDbOCDM, OcdmBerResults(2,:), '-',  'Color', ColOCDM, 'Marker', 's', ...
    'MarkerFaceColor', 'none',  'MarkerEdgeColor', ColOCDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(SnrDbOFDM, OfdmResults(1,:),    '--', 'Color', ColOFDM, 'Marker', 'o', ...
    'MarkerFaceColor', ColOFDM, 'MarkerEdgeColor', ColOFDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(SnrDbOFDM, OfdmResults(2,:),    '--', 'Color', ColOFDM, 'Marker', 's', ...
    'MarkerFaceColor', 'none',  'MarkerEdgeColor', ColOFDM, 'MarkerSize', 10, 'LineWidth', 2);

xlabel('SNR (dB)', 'FontSize', 24);
ylabel('BER', 'FontSize', 24);
legend({'OCDM, QPSK', 'OCDM, 16-QAM', 'OFDM, QPSK', 'OFDM, 16-QAM'}, ...
    'Location', 'southwest', 'FontSize', 16);
ylim([1e-4 1]); yticks(10.^(-4:0));
hold off;
ax = gca; ax.Toolbar.Visible = 'off';

exportgraphics(f2, '../Figures/scenario2.pdf', 'ContentType', 'vector', ...
    'BackgroundColor', 'none', 'Append', false);

%% Plot Scenario 3 Results (mobility)
VelocityKmh = 0:50:500;

OcdmBerResults = load('../SimulationResultsMatFiles/with_mobility_ocdm_ber.mat').BER_results;
OfdmResults    = load('../SimulationResultsMatFiles/with_mobility_ofdm_ber.mat').BER_results;

f3 = figure('Position', [100, 100, 800, 600], 'Name', 'BER Performance: Varying Mobility');
set(gca, 'FontSize', 18, 'YScale', 'log');
hold on; grid on;

semilogy(VelocityKmh, OcdmBerResults(1,:), '-',  'Color', ColOCDM, 'Marker', 'o', ...
    'MarkerFaceColor', ColOCDM, 'MarkerEdgeColor', ColOCDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(VelocityKmh, OcdmBerResults(2,:), '-',  'Color', ColOCDM, 'Marker', 's', ...
    'MarkerFaceColor', 'none',  'MarkerEdgeColor', ColOCDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(VelocityKmh, OfdmResults(1,:),    '--', 'Color', ColOFDM, 'Marker', 'o', ...
    'MarkerFaceColor', ColOFDM, 'MarkerEdgeColor', ColOFDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(VelocityKmh, OfdmResults(2,:),    '--', 'Color', ColOFDM, 'Marker', 's', ...
    'MarkerFaceColor', 'none',  'MarkerEdgeColor', ColOFDM, 'MarkerSize', 10, 'LineWidth', 2);

xlabel('Velocity (km/h)', 'FontSize', 24);
ylabel('BER', 'FontSize', 24);
legend({'OCDM, QPSK', 'OCDM, 16-QAM', 'OFDM, QPSK', 'OFDM, 16-QAM'}, ...
    'Location', 'southeast', 'FontSize', 16);
yticks(10.^(-6:0));
hold off;
ax = gca; ax.Toolbar.Visible = 'off';

exportgraphics(f3, '../Figures/scenario3.pdf', 'ContentType', 'vector', ...
    'BackgroundColor', 'none', 'Append', false);

fprintf('Written: ../Figures/scenario2.pdf and ../Figures/scenario3.pdf\n');
