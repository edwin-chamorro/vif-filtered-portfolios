function graficas_articulo(resultados_metricas, sharpe_matrix, W_hist, nombres_est, ...
    c_bps, nombre_limpio, dir_resultados, c_ref_bps, id_activo)
% GRAFICAS_ARTICULO Generates and exports the three figures of the article:
%   Figure 1: net Sharpe ratio vs transaction cost  -> Graficos_Sharpe_vs_C/Sharpe_vs_C_<dataset>
%   Figure 2: cumulative net wealth at c_ref_bps    -> Graficos_WealthIndex/WealthIndex_<dataset>
%   Figure 3: weight of asset id_activo over time   -> Graficos_Pesos/Pesos_Activo<k>_<dataset>
% Each figure is saved as .pdf and .eps (vector) and .tif (600 dpi).
%
% Inputs (as saved by main_backtest.m):
%   resultados_metricas - struct: resultados_metricas.(strategy).(bps_XXX)
%   sharpe_matrix       - num_costs x num_strategies net Sharpe ratios
%   W_hist              - n x num_eval x num_strategies weights
%   nombres_est         - cell array of strategy names
%   c_bps               - cost grid in bp
%   nombre_limpio       - dataset name, e.g. '25_Portfolios_5x5'
%   dir_resultados      - results folder, e.g. '03_Resultados'
%   c_ref_bps           - cost for the wealth figure (default 200, as in the article)
%   id_activo           - asset for the weight figure (default 1)
%
% Requires (02_Funciones/Utils): estilo_estrategia.m, exportar_figura.m
% Requires MATLAB R2020a or later (exportgraphics).

if nargin < 8 || isempty(c_ref_bps), c_ref_bps = 200; end
if nargin < 9 || isempty(id_activo), id_activo = 1;   end

num_est  = numel(nombres_est);
num_eval = size(W_hist, 2);

%% ---------------- Figure 1: net Sharpe ratio vs cost ----------------
fig_s = figure('Visible', 'off', 'Color', 'w');
hold on; grid on; box on;
for m = 1:num_est
    [col, ls, lw, nom] = estilo_estrategia(nombres_est{m});
    plot(c_bps, sharpe_matrix(:, m), 'Color', col, 'LineStyle', ls, ...
        'LineWidth', lw, 'DisplayName', nom);
end
xlabel('One-way transaction cost c (bp)');
ylabel('Net Sharpe ratio');
xlim([c_bps(1), c_bps(end)]);
lg = legend('show');   % entries taken from DisplayName
set(lg, 'Location', 'northoutside', 'Interpreter', 'none', 'NumColumns', 3, ...
    'Box', 'off');   % above the axes: never covers the curves
try, lg.ItemTokenSize = [14 8]; catch, end   % shorter line samples (if supported)
hold off;
exportar_figura(fig_s, fullfile(dir_resultados, 'Graficos_Sharpe_vs_C', ...
    ['Sharpe_vs_C_' nombre_limpio]));
close(fig_s);

%% ---------------- Figure 2: cumulative net wealth at c_ref_bps ----------------
etiqueta_ref = sprintf('bps_%d', c_ref_bps);
if ~isfield(resultados_metricas.(nombres_est{1}), etiqueta_ref)
    error('Cost %d bp is not in the cost grid c_bps.', c_ref_bps);
end
fig_w = figure('Visible', 'off', 'Color', 'w');
hold on; grid on; box on;
for m = 1:num_est
    key   = nombres_est{m};
    cum_w = resultados_metricas.(key).(etiqueta_ref).RiquezaAcumulada;
    [col, ls, lw, nom] = estilo_estrategia(key);
    plot(cum_w, 'Color', col, 'LineStyle', ls, 'LineWidth', lw, 'DisplayName', nom);
end
xlabel('Out-of-sample month');
ylabel('Wealth index (base = 1)');
xlim([1, num_eval]);
lg = legend('show');   % entries taken from DisplayName
set(lg, 'Location', 'northoutside', 'Interpreter', 'none', 'NumColumns', 3, ...
    'Box', 'off');   % above the axes: never covers the curves
try, lg.ItemTokenSize = [14 8]; catch, end   % shorter line samples (if supported)
hold off;
exportar_figura(fig_w, fullfile(dir_resultados, 'Graficos_WealthIndex', ...
    ['WealthIndex_' nombre_limpio]));
close(fig_w);

%% ---------------- Figure 3: weight of asset id_activo ----------------
% Weights do not depend on the cost c.
fig_p = figure('Visible', 'off', 'Color', 'w');
hold on; grid on; box on;
for m = 1:num_est
    [col, ls, lw, nom] = estilo_estrategia(nombres_est{m});
    plot(1:num_eval, squeeze(W_hist(id_activo, :, m)), 'Color', col, ...
        'LineStyle', ls, 'LineWidth', lw, 'DisplayName', nom);
end
xlabel('Out-of-sample rebalancing month');
ylabel(sprintf('Weight of asset %d', id_activo));
xlim([1, num_eval]);
w_max = max(W_hist(id_activo, :, :), [], 'all');
ylim([0, 1.08 * max(w_max, 1/size(W_hist, 1))]);   % keep the 1/n line off the top border
lg = legend('show');   % entries taken from DisplayName
set(lg, 'Location', 'northoutside', 'Interpreter', 'none', 'NumColumns', 3, ...
    'Box', 'off');   % above the axes: never covers the curves
try, lg.ItemTokenSize = [14 8]; catch, end   % shorter line samples (if supported)
hold off;
exportar_figura(fig_p, fullfile(dir_resultados, 'Graficos_Pesos', ...
    sprintf('Pesos_Activo%d_%s', id_activo, nombre_limpio)));
close(fig_p);

fprintf('  -> Article figures exported for %s (wealth at %d bp)\n', nombre_limpio, c_ref_bps);
end