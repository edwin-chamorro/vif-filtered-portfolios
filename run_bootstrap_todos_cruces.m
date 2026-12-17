% ========================================================================
% SCRIPT: SIGNIFICANCIA ESTADISTICA (BOOTSTRAP) PARA LAS TABLAS 2 Y 3
% ========================================================================
% Corre test_sharpe_bootstrap.m para cada estrategia propuesta/benchmark
% contra Equal_Weight, en los costos c = 50 y c = 200 bps, en los 6
% datasets, y guarda un CSV con los p-valores.
%
% Requiere: test_sharpe_bootstrap.m en el mismo path (o en la ruta de
% MATLAB), y los archivos .mat de resultados ya generados por tu pipeline
% en la carpeta 03_Resultados, con la MISMA estructura que usa
% test_bootstrap_crucesm.m:
%
%   resultados_metricas.(estrategia).(bps_XXX).RetornosNetos
%
% Si el nombre de la variable cargada, de la carpeta, o de los archivos
% .mat difiere en tu caso, ajusta solo la sección "1. PARAMETROS" de abajo
% -- el resto del script no necesita cambios.

clear; clc;
% Run from the project root: configure paths
try
    cd(fileparts(mfilename('fullpath')));
catch
end
setup_path;


% ---------------------- 1. PARAMETROS -----------------------------------
dir_resultados = '03_Resultados';

archivos_dataset = { ...
    'res_6_Portfolios_2x3_Clean.mat', ...
    'res_10_Industry_Portfolios_Clean.mat', ...
    'res_25_Portfolios_5x5_Clean.mat', ...
    'res_48_Industry_Portfolios_Clean.mat', ...
    'res_100_Portfolios_10x10_Clean.mat', ...
    'res_100_Portfolios_ME_INV_10x10_Clean.mat' ...
    };

% Etiquetas para el reporte (deben ir en el mismo orden que archivos_dataset)
etiquetas_dataset = { ...
    '6_Portfolios_2x3', '10_Industry_Portfolios', '25_Portfolios_5x5', ...
    '48_Industry_Portfolios', '100_Portfolios_10x10', '100_Portfolios_ME_INV_10x10' ...
    };

estrategias = {'GMVP_Sample','GMVP_LW','DeMiguel_NC','IRW_Sample', ...
    'LW_VIF','RMT_VIF','MahDepth_VIF','Hybrid_LF'};

% Costos a testear (deben existir como campos bps_XX en tus structs).
% Agrega mas, p.ej. 'bps_300', si tambien quieres el cruce exacto.
% Costos a testear (deben existir como campos bps_XX en tus structs).
% Agrega mas, p.ej. 'bps_300', si tambien quieres el cruce exacto.
costos = {'bps_50','bps_200','bps_300'};

num_boot   = 10000;    % sube a 10000 si el tiempo de computo lo permite
block_size = [];      % [] = regla automatica round(1.75*T^(1/3))
semilla    = 0;        % reproducibilidad

% ---------------------- 2. LOOP PRINCIPAL -------------------------------
filas = {};  % acumulador de resultados

for d = 1:length(archivos_dataset)
    S = load(fullfile(dir_resultados, archivos_dataset{d}));
    resultados_metricas = S.resultados_metricas;  % ajusta el nombre si es distinto

    for c = 1:length(costos)
        costo  = costos{c};
        ret_EW = resultados_metricas.Equal_Weight.(costo).RetornosNetos;

        for e = 1:length(estrategias)
            nombre  = estrategias{e};
            ret_est = resultados_metricas.(nombre).(costo).RetornosNetos;

            r = test_sharpe_bootstrap(ret_est, ret_EW, nombre, 'Equal_Weight', ...
                'NumBoot', num_boot, 'BlockLen', block_size, 'Seed', semilla);

            filas(end+1,:) = { etiquetas_dataset{d}, costo, nombre, ...
                r.SharpeA, r.SharpeB, r.Delta, r.SE_asintotico, r.z_asintotico, ...
                r.p_asintotico, r.p_bootstrap, r.p_bootstrap_simple, r.BlockLen, r.T }; %#ok<SAGROW>
        end
    end
end

% ---------------------- 3. TABLA Y EXPORTACION --------------------------
T_out = cell2table(filas, 'VariableNames', ...
    {'Dataset','Costo','Estrategia','Sharpe_Estrategia','Sharpe_EW', ...
    'Delta','SE_asintotico','z_asintotico','p_asintotico', ...
    'p_bootstrap','p_bootstrap_simple','BlockLen','T_out'});

disp(T_out);
writetable(T_out, fullfile(dir_resultados, 'bootstrap_significancia_EW.csv'));
fprintf('\n-> %d filas guardadas en 03_Resultados/bootstrap_significancia_EW.csv\n', height(T_out));
fprintf('   (6 datasets x %d estrategias x %d costos)\n', ...
    length(estrategias), length(costos));