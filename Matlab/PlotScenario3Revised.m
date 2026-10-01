%% Regenerates Figures/scenario3.pdf (Fig. 3(b), mobility).
% Both waveforms run at the numerology of Table I (20 MHz, 512 subcarriers,
% comb 12.5% for OFDM), fixed SNR 25 dB, high iteration count.
% Style identical to PlotResultsRecolored.m. scenario2.pdf is NOT touched.

clear("all"); close("all"); clc;

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');

ColOCDM = [0 0.4470 0.7410];        % blue
ColOFDM = [0.8500 0.3250 0.0980];   % red
VelocityKmh = 0:50:500;

Ocdm = load('../SimulationResultsMatFiles/mobility_ocdm_tableI_hi2.mat').BER_results;
Ofdm = load('../SimulationResultsMatFiles/mobility_ofdm_tableI_spline_hi2.mat').BER_results;

fprintf('OCDM QPSK : %s\n', sprintf('%10.2e', Ocdm(1,:)));
fprintf('OCDM 16Q  : %s\n', sprintf('%10.2e', Ocdm(2,:)));
fprintf('OFDM QPSK : %s\n', sprintf('%10.2e', Ofdm(1,:)));
fprintf('OFDM 16Q  : %s\n', sprintf('%10.2e', Ofdm(2,:)));

Ocdm(1, VelocityKmh < 100) = NaN;   % below the y-axis limit; not plotted
Ocdm(Ocdm == 0) = NaN;

f3 = figure('Position', [100, 100, 800, 600], 'Name', 'BER Performance: Varying Mobility');
set(gca, 'FontSize', 18, 'YScale', 'log');
hold on; grid on;

semilogy(VelocityKmh, Ocdm(1,:), '-',  'Color', ColOCDM, 'Marker', 'o', ...
    'MarkerFaceColor', ColOCDM, 'MarkerEdgeColor', ColOCDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(VelocityKmh, Ocdm(2,:), '-',  'Color', ColOCDM, 'Marker', 's', ...
    'MarkerFaceColor', 'none',  'MarkerEdgeColor', ColOCDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(VelocityKmh, Ofdm(1,:), '--', 'Color', ColOFDM, 'Marker', 'o', ...
    'MarkerFaceColor', ColOFDM, 'MarkerEdgeColor', ColOFDM, 'MarkerSize', 10, 'LineWidth', 2);
semilogy(VelocityKmh, Ofdm(2,:), '--', 'Color', ColOFDM, 'Marker', 's', ...
    'MarkerFaceColor', 'none',  'MarkerEdgeColor', ColOFDM, 'MarkerSize', 10, 'LineWidth', 2);

xlabel('Velocity (km/h)', 'FontSize', 24);
ylabel('BER', 'FontSize', 24);
legend({'OCDM, QPSK', 'OCDM, 16-QAM', 'OFDM, QPSK', 'OFDM, 16-QAM'}, ...
    'Location', 'southeast', 'FontSize', 16);
xlim([0 500]);
ylim([1e-6 1e-1]); yticks(10.^(-6:-1));
hold off;
ax = gca; ax.Toolbar.Visible = 'off';

exportgraphics(f3, '../Figures/scenario3.pdf', 'ContentType', 'vector', ...
    'BackgroundColor', 'none', 'Append', false);
exportgraphics(f3, '../Figures/scenario3_preview.png', 'Resolution', 150, 'BackgroundColor', 'white');
fprintf('Written: ../Figures/scenario3.pdf\n');
