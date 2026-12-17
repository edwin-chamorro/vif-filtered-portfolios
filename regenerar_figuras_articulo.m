% =========================================================================
% REGENERAR_FIGURAS_ARTICULO
% Rebuilds the three article figures for the six datasets from the saved
% results files (res_*.mat), WITHOUT re-running the backtest.
% Run from the project root folder (Art1-EstPort).
% =========================================================================
clear; clc; close all;

try
    cd(fileparts(mfilename('fullpath')));
catch
end

if exist('setup_path.m', 'file')
    setup_path;
else
    addpath(genpath('02_Funciones'));
end

dir_resultados = '03_Resultados';
c_ref_bps      = 200;   % cost of the wealth figure (as in the article)
id_activo      = 1;     % asset of the weight figure

datasets = { ...
    '6_Portfolios_2x3_Clean', ...
    '10_Industry_Portfolios_Clean', ...
    '25_Portfolios_5x5_Clean', ...
    '48_Industry_Portfolios_Clean', ...
    '100_Portfolios_10x10_Clean', ...
    '100_Portfolios_ME_INV_10x10_Clean'};

for d = 1:numel(datasets)
    nombre_base   = datasets{d};
    nombre_limpio = strrep(nombre_base, '_Clean', '');

    % The .mat files may be in 03_Resultados or in 03_Resultados/Tablas
    candidatos = {fullfile(dir_resultados, ['res_' nombre_base '.mat']), ...
        fullfile(dir_resultados, 'Tablas', ['res_' nombre_base '.mat'])};
    ruta = '';
    for k = 1:numel(candidatos)
        if exist(candidatos{k}, 'file'), ruta = candidatos{k}; break; end
    end
    if isempty(ruta)
        warning('Results file for %s not found. Skipping.', nombre_limpio);
        continue;
    end

    S = load(ruta, 'resultados_metricas', 'sharpe_matrix', 'W_hist', 'nombres_est', 'c_bps');
    graficas_articulo(S.resultados_metricas, S.sharpe_matrix, S.W_hist, S.nombres_est, ...
        S.c_bps, nombre_limpio, dir_resultados, c_ref_bps, id_activo);
end

fprintf('\nAll article figures regenerated.\n');