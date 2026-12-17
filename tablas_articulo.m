% =========================================================================
% TABLAS_ARTICULO
% Reproduces the summary tables of the article from the saved results:
%   Table 9  - averages across the six datasets (c = 200 bp)
%   Table 10 - average net Sharpe ratio as a function of the cost c
%   Table 11 - break-even cost c* with respect to Equal_Weight
%   Table 12 - number of datasets with significant differences vs 1/n
%   Holm     - tests that survive Holm's correction within each cost
%   Table 14 - terminal wealth at c = 200 bp
%
% Requires (run first, from the project root):
%   main_backtest.m              -> 03_Resultados/res_*.mat
%   run_bootstrap_todos_cruces.m -> 03_Resultados/bootstrap_significancia_EW.csv
% The per-dataset Tables 3-8 are printed by main_backtest.m.
% =========================================================================
clear; clc;
try
    cd(fileparts(mfilename('fullpath')));
catch
end
setup_path;

dir_resultados = '03_Resultados';
datasets = {'6_Portfolios_2x3', '10_Industry_Portfolios', '25_Portfolios_5x5', ...
            '48_Industry_Portfolios', '100_Portfolios_10x10', '100_Portfolios_ME_INV_10x10'};
c_ref = 200;                       % benchmark cost (bp)
c_tab = [50 100 200 300 600];      % costs shown in Table 10
alpha = 0.05;

%% ---------------- Load results ----------------
nd = numel(datasets);
for d = 1:nd
    S = load(fullfile(dir_resultados, ['res_' datasets{d} '_Clean.mat']), ...
             'resultados_metricas', 'sharpe_matrix', 'nombres_est', 'c_bps');
    if d == 1
        nombres = S.nombres_est;  c_bps = S.c_bps(:)';
        ne = numel(nombres);
        SH   = zeros(numel(c_bps), ne, nd);   % net Sharpe: cost x strategy x dataset
        M200 = zeros(ne, 6, nd);              % ret, risk, turnover, Sharpe, MaxDD, Delta_g
        WT   = zeros(ne, nd);                 % terminal wealth
    end
    SH(:, :, d) = S.sharpe_matrix;
    et = sprintf('bps_%d', c_ref);
    for m = 1:ne
        r = S.resultados_metricas.(nombres{m}).(et);
        M200(m, :, d) = [r.RetornoNetoAnual, r.RiesgoAnual, r.TurnoverPromedio, ...
                         r.SharpeNeto, r.MaxDrawdown, r.DeltaGamma_bps];
        WT(m, d) = r.RiquezaAcumulada(end);
    end
end
iEW = find(strcmp(nombres, 'Equal_Weight'));

%% ---------------- Table 9: averages at c = 200 bp ----------------
A = mean(M200, 3);
fprintf('\nTABLE 9. Averages across the six datasets (c = %d bp)\n', c_ref);
fprintf('%-14s %9s %8s %9s %10s %9s %10s %11s\n', 'Strategy', 'NetRet', 'Risk', ...
        'Turnover', 'NetSharpe', 'MaxDD(%)', 'Dg(bp)', 'Efficiency');
for m = 1:ne
    if m == iEW, ef = NaN; else, ef = A(m, 6) / (100 * A(m, 3)); end
    fprintf('%-14s %9.4f %8.4f %9.4f %10.4f %9.2f %10.2f %11.2f\n', nombres{m}, A(m, :), ef);
end

%% ---------------- Table 10: average Sharpe vs cost ----------------
fprintf('\nTABLE 10. Average net Sharpe ratio across datasets\n%-14s', 'Strategy');
for c = c_tab, fprintf(' %9s', sprintf('c=%d', c)); end
fprintf('\n');
SHm = mean(SH, 3);
for m = 1:ne
    fprintf('%-14s', nombres{m});
    for c = c_tab, fprintf(' %9.4f', SHm(c_bps == c, m)); end
    fprintf('\n');
end

%% ---------------- Table 11: break-even cost ----------------
fprintf('\nTABLE 11. Break-even cost c* (bp) vs Equal_Weight\n%-14s', 'Strategy');
fprintf(' %12s', datasets{:}); fprintf('\n');
for m = setdiff(1:ne, iEW)
    fprintf('%-14s', nombres{m});
    for d = 1:nd
        fprintf(' %12s', break_even(c_bps, SH(:, m, d) - SH(:, iEW, d)));
    end
    fprintf('\n');
end

%% ---------------- Table 12 and Holm correction ----------------
f_boot = fullfile(dir_resultados, 'bootstrap_significancia_EW.csv');
if exist(f_boot, 'file')
    B = readtable(f_boot);
    costos = unique(B.Costo, 'stable');
    fprintf('\nTABLE 12. Datasets with significantly higher / lower Sharpe than 1/n (p < %.2f)\n', alpha);
    est = unique(B.Estrategia, 'stable');
    fprintf('%-14s', 'Strategy'); fprintf(' %10s', costos{:}); fprintf('\n');
    for e = 1:numel(est)
        fprintf('%-14s', est{e});
        for c = 1:numel(costos)
            s = B(strcmp(B.Estrategia, est{e}) & strcmp(B.Costo, costos{c}), :);
            up = sum(s.p_bootstrap < alpha & s.Delta > 0);
            dn = sum(s.p_bootstrap < alpha & s.Delta < 0);
            fprintf(' %10s', sprintf('%d/%d', up, dn));
        end
        fprintf('\n');
    end

    fprintf('\nHOLM correction within each cost (alpha = %.2f)\n', alpha);
    for c = 1:numel(costos)
        s   = B(strcmp(B.Costo, costos{c}), :);
        rej = holm(s.p_bootstrap, alpha);
        fprintf('%s: %d of %d tests remain significant\n', costos{c}, sum(rej), height(s));
        idx = find(rej);
        for k = idx(:)'
            fprintf('    %-14s %-30s Delta = %+.3f  p = %.4f\n', s.Estrategia{k}, ...
                    s.Dataset{k}, s.Delta(k), s.p_bootstrap(k));
        end
    end
    rej_all = holm(B.p_bootstrap, alpha);
    fprintf('All %d tests jointly: %d remain significant\n', height(B), sum(rej_all));
else
    fprintf('\n(%s not found: run run_bootstrap_todos_cruces.m for Table 12 and Holm)\n', f_boot);
end

%% ---------------- Table 14: terminal wealth ----------------
fprintf('\nTABLE 14. Terminal wealth of one unit invested (c = %d bp)\n%-14s', c_ref, 'Strategy');
fprintf(' %12s', datasets{:}); fprintf('\n');
for m = 1:ne
    fprintf('%-14s', nombres{m}); fprintf(' %12.0f', WT(m, :)); fprintf('\n');
end

% =========================================================================
function s = break_even(c, dlt)
% Cost at which the Sharpe difference dlt(c) first changes sign from + to -,
% by linear interpolation on the grid c.
dlt = dlt(:); c = c(:);
if dlt(1) < 0
    s = sprintf('<%d', c(1)); return
end
k = find(dlt < 0, 1);
if isempty(k)
    s = sprintf('>%d', c(end)); return
end
cs = c(k-1) + (c(k) - c(k-1)) * dlt(k-1) / (dlt(k-1) - dlt(k));
s = sprintf('%.0f', cs);
end

function rej = holm(p, alpha)
% Holm (1979) step-down procedure; valid under arbitrary dependence.
p = p(:); m = numel(p);
[ps, ord] = sort(p);
rej = false(m, 1);
for k = 1:m
    if ps(k) <= alpha / (m - k + 1)
        rej(ord(k)) = true;
    else
        break
    end
end
end
