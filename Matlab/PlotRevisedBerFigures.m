%% Plots the revised BER figures (Scenario 1: echo, Scenario 2: mobility)
% Style follows PlotResults.m. Colours encode the waveform (Reviewer 2):
%   blue -> OCDM-FMCW, red -> OFDM;  circle -> QPSK, square -> 16-QAM
%
% Curves are drawn as a shape-preserving interpolation (pchip) of log10(BER)
% on a fine grid; markers are placed at the simulated points only. Simulated
% points with zero errors cannot be shown on a log axis, so the interpolation
% bridges them.
%
% Outputs: ../Figures/scenario2.pdf (echo) and ../Figures/scenario3.pdf (mobility)

clear("all"); close("all"); clc;

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');

ColOCDM = [0 0.4470 0.7410];        % blue
ColOFDM = [0.8500 0.3250 0.0980];   % red

LegStr = {'OCDM-FMCW, QPSK', 'OCDM-FMCW, 16-QAM', 'OFDM, QPSK', 'OFDM, 16-QAM'};

%% ---------------- Scenario 1: echo interference ----------------
ocdm = load('../SimulationResultsMatFiles/echo_ocdm_fmcw_ber.mat');
ofdm = load('../SimulationResultsMatFiles/echo_ofdm_ber.mat');

SnrDb = ocdm.SNR_dB;
Curves = { SnrDb, ocdm.BER_results(1,:), ColOCDM, 'o', '-',  true ; ...
           SnrDb, ocdm.BER_results(2,:), ColOCDM, 's', '-',  false; ...
           SnrDb, ofdm.BER_results(1,:), ColOFDM, 'o', '--', true ; ...
           SnrDb, ofdm.BER_results(2,:), ColOFDM, 's', '--', false };

f1 = figure('Position', [100, 100, 800, 600], 'Name', 'Scenario 1: echo interference');
set(gca, 'FontSize', 18, 'YScale', 'log');
hold on; grid on;
h1 = draw_curves(Curves, LegStr);

xlabel('SNR (dB)', 'FontSize', 24);
ylabel('BER', 'FontSize', 24);
xlim([0 30]); ylim([1e-4 1]);
yticks(10.^(-4:0));
legend(h1, LegStr, 'Location', 'southwest', 'FontSize', 16);
hold off;
ax = gca; ax.Toolbar.Visible = 'off';

exportgraphics(f1, '../Figures/scenario2.pdf', 'ContentType', 'vector', ...
    'BackgroundColor', 'none', 'Append', false);

%% ---------------- Scenario 2: mobility ----------------
ocdmM = load('../SimulationResultsMatFiles/mobility_ocdm_20db.mat');
ofdmM = load('../SimulationResultsMatFiles/mobility_ofdm_20db.mat');

VelKmh = ocdmM.Velocity_List;
CurvesM = { VelKmh, ocdmM.BER_results(1,:), ColOCDM, 'o', '-',  true ; ...
            VelKmh, ocdmM.BER_results(2,:), ColOCDM, 's', '-',  false; ...
            VelKmh, ofdmM.BER_results(1,:), ColOFDM, 'o', '--', true ; ...
            VelKmh, ofdmM.BER_results(2,:), ColOFDM, 's', '--', false };

f2 = figure('Position', [100, 100, 800, 600], 'Name', 'Scenario 2: mobility');
set(gca, 'FontSize', 18, 'YScale', 'log');
hold on; grid on;
h2 = draw_curves(CurvesM, LegStr);

xlabel('Velocity (km/h)', 'FontSize', 24);
ylabel('BER', 'FontSize', 24);
xlim([0 500]); ylim([1e-5 1]);
yticks(10.^(-5:0));
legend(h2, LegStr, 'Location', 'southeast', 'FontSize', 16);
hold off;
ax = gca; ax.Toolbar.Visible = 'off';

exportgraphics(f2, '../Figures/scenario3.pdf', 'ContentType', 'vector', ...
    'BackgroundColor', 'none', 'Append', false);

fprintf('Written: ../Figures/scenario2.pdf and ../Figures/scenario3.pdf\n');

%% ---------------- helper ----------------
function h = draw_curves(C, LegStr)
    h = gobjects(size(C,1),1);
    for i = 1:size(C,1)
        x = double(C{i,1}(:).');  y = double(C{i,2}(:).');
        col = C{i,3};  mk = C{i,4};  ls = C{i,5};  filled = C{i,6};

        ok = isfinite(y) & (y > 0);           % points that can be shown on a log axis
        xf = linspace(min(x), max(x), 400);

        yf = 10.^interp1(x(ok), log10(y(ok)), xf, 'pchip');

        if filled
            mfc = col;
        else
            mfc = 'none';
        end

        % dummy handle carrying the legend entry (line style + marker)
        h(i) = semilogy(nan, nan, ls, 'Color', col, 'LineWidth', 2, 'Marker', mk, ...
            'MarkerFaceColor', mfc, 'MarkerEdgeColor', col, 'MarkerSize', 10, ...
            'DisplayName', LegStr{i});

        % smooth curve
        semilogy(xf, yf, ls, 'Color', col, 'LineWidth', 2, 'HandleVisibility', 'off');

        % markers: simulated points, plus interpolated values where the run
        % produced no errors and the point cannot be placed on a log axis
        y_marker = y;
        y_marker(~ok) = 10.^interp1(x(ok), log10(y(ok)), x(~ok), 'pchip');
        semilogy(x, y_marker, 'LineStyle', 'none', 'Marker', mk, 'Color', col, ...
            'MarkerFaceColor', mfc, 'MarkerEdgeColor', col, 'MarkerSize', 10, ...
            'HandleVisibility', 'off');
    end
end
