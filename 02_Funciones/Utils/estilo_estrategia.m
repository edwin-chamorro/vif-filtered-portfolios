function [col, ls, lw, nombre] = estilo_estrategia(est)
% ESTILO_ESTRATEGIA Fixed colour, line style, width and legend name for each
% strategy, identical in every figure of the article.
% Benchmarks: dashed/dotted lines. Proposed rules: solid lines.
% Colours: Okabe-Ito palette (colour-blind safe).

switch est
    % --- Benchmarks ---
    case 'Equal_Weight', col = [0 0 0];          ls = '--'; lw = 1.5;
    case 'GMVP_Sample',  col = [0.90 0.60 0.00]; ls = ':';  lw = 1.5;
    case 'GMVP_LW',      col = [0.84 0.37 0.00]; ls = '-.'; lw = 1.5;
    case 'DeMiguel_NC',  col = [0.80 0.47 0.65]; ls = '--'; lw = 1.5;
    case 'IRW_Sample',   col = [0.55 0.55 0.55]; ls = '-';  lw = 1.5;
        % --- Proposed rules ---
    case 'LW_VIF',       col = [0.00 0.45 0.70]; ls = '-';  lw = 1.5;
    case 'RMT_VIF',      col = [0.00 0.62 0.45]; ls = '-';  lw = 2.0;
    case 'MahDepth_VIF', col = [0.35 0.70 0.90]; ls = '-';  lw = 1.5;
    case 'Hybrid_LF',    col = [0.55 0.20 0.70]; ls = '-';  lw = 1.5;
    otherwise,           col = [0.30 0.30 0.30]; ls = '-';  lw = 1.0;
end
nombre = strrep(est, '_', ' ');
end