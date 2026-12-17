% =========================================================================
% MASTER SCRIPT: OUT-OF-SAMPLE BACKTESTING METHODOLOGY
% MODIFICADO: Evaluación de múltiples costos de transacción y Sharpe
% =========================================================================
clear; clc; close all;

% Fijar directorio de trabajo a la ubicación de este script
try
    cd(fileparts(mfilename('fullpath')));
catch
    % En caso de ejecución por bloques
end

% 1. Configuración de Rutas del Proyecto
if exist('setup_path.m', 'file')
    setup_path;
else
    addpath(genpath('02_Funciones'));
    addpath(genpath('01_Datos'));
end

% Estructura Unificada de Directorios 
dir_datos           = fullfile('01_Datos', 'Processed');
dir_resultados      = '03_Resultados';
dir_graficos_pesos  = fullfile(dir_resultados, 'Graficos_Pesos');
dir_graficos_wealth = fullfile(dir_resultados, 'Graficos_WealthIndex');
dir_graficos_sharpe = fullfile(dir_resultados, 'Graficos_Sharpe_vs_C'); % Nuevo directorio

% Creación forzada de directorios si no existen
if ~exist(dir_resultados, 'dir'),      mkdir(dir_resultados);      end
if ~exist(dir_graficos_pesos, 'dir'),  mkdir(dir_graficos_pesos);  end
if ~exist(dir_graficos_wealth, 'dir'), mkdir(dir_graficos_wealth); end
if ~exist(dir_graficos_sharpe, 'dir'), mkdir(dir_graficos_sharpe); end

% Lista completa de los 6 datasets
datasets = { ...
    '6_Portfolios_2x3_Clean.mat', ...
    '10_Industry_Portfolios_Clean.mat', ...
    '25_Portfolios_5x5_Clean.mat', ...
    '48_Industry_Portfolios_Clean.mat', ...
    '100_Portfolios_10x10_Clean.mat', ...
    '100_Portfolios_ME_INV_10x10_Clean.mat'};

% 2. Parámetros Globales
tau         = 120;             % Ventana móvil de 120 meses
c_bps       = 50:50:600;      % Rango de costos de transacción en bps
c_array     = c_bps / 10000;   % Conversión a decimal
gamma       = 5;               % Aversión relativa al riesgo
f_anual     = 12;              % Factor de anualización (mensual)

% Estrategias
nombres_est = { ...
    'Equal_Weight', 'GMVP_Sample', 'GMVP_LW', 'DeMiguel_NC', 'IRW_Sample', ... % Benchmarks
    'LW_VIF', 'RMT_VIF', 'MahDepth_VIF', 'Hybrid_LF'}; % Propuestas

num_estrategias = length(nombres_est);
num_costos      = length(c_bps);

% =========================================================================
% 3. BUCLE PRINCIPAL
% =========================================================================
for d = 1:length(datasets)
    archivo_actual = datasets{d};
    path_carga     = fullfile(dir_datos, archivo_actual);
    
    if ~exist(path_carga, 'file')
        path_carga = archivo_actual;
        if ~exist(path_carga, 'file')
            warning('File %s not found. Skipping.', archivo_actual);
            continue;
        end
    end
    
    % Formateo de nombres para gráficos
    [~, nombre_base, ~] = fileparts(archivo_actual);
    nombre_limpio = strrep(nombre_base, '_Clean', '');
    nombre_titulo = strrep(nombre_limpio, '_', ' ');
    
    fprintf('\n========================================================================================\n');
    fprintf(' PROCESSING DATASET [%d/%d]: %s\n', d, length(datasets), nombre_limpio);
    fprintf('========================================================================================\n');
    
    % Carga de datos
    data_struct = load(path_carga);
    field_names = fields(data_struct);
    R_raw       = data_struct.(field_names{1});
    
    % --- Depuración de Fechas ---
    if istable(R_raw)
        nombres_var = R_raw.Properties.VariableNames;
        primera_col = R_raw{:, 1};
        
        es_fecha = strcmpi(nombres_var{1}, 'Date') || strcmpi(nombres_var{1}, 'Fecha') || ...
                   strcmpi(nombres_var{1}, 'Var1') || isdatetime(primera_col) || ...
                   (isnumeric(primera_col) && mean(primera_col, 'omitnan') > 1000);
               
        if es_fecha, R_raw(:, 1) = []; end
        cols_num = varfun(@isnumeric, R_raw, 'OutputFormat', 'uniform');
        R = table2array(R_raw(:, cols_num));
    else
        R = R_raw;
        if isnumeric(R) && mean(R(:, 1), 'omitnan') > 1000
            R(:, 1) = [];
        end
    end
    
    % --- Escala (Porcentaje a Decimal) ---
    if max(abs(R(:))) > 1.0
        R = R / 100;
    end
    
    [T, n]   = size(R);
    num_eval = T - tau;
    R_eval   = R(tau+1:T, :);
    
    if num_eval <= 0
        warning('Dataset %s has fewer observations (%d) than tau (%d). Skipping.', nombre_limpio, T, tau);
        continue;
    end
    
    W_hist = zeros(n, num_eval, num_estrategias);
    
    % --- Ventana Móvil (Independiente de los costos c) ---
    fprintf(' Computing portfolio optimization across %d periods...\n', num_eval);
    for t = 1:num_eval
        X_win = R(t : t + tau - 1, :);
        
        % 1. Covarianzas Base
        H_lw   = estimador_ledoit_wolf(X_win);
        H_rmt  = estimador_denoise(X_win);
        H_lc   = estimador_laniado_cabana(X_win); 
        H_mah  = estimador_mah_depth(X_win);
        
        % 2. Fusión Convexa
        H_hybrid_lf = fusion_convexa_dinamica({H_lw, H_lc, H_mah});
        
        % 3. Cálculo de Pesos
        w_eq        = validar_peso(pesos_eq(n), n);
        w_gmvp      = validar_peso(pesos_gmvp(X_win), n);
        w_gmvp_lw   = validar_peso(pesos_gmvp(X_win, H_lw), n);
        w_demiguel  = validar_peso(pesos_demiguel(cov(X_win)), n);
        w_irw       = validar_peso(pesos_irw(cov(X_win)), n);
        
        w_lw   = validar_peso(calcular_pesos_hibridos(H_lw), n);
        w_rmt  = validar_peso(calcular_pesos_hibridos(H_rmt), n);
        w_mah  = validar_peso(calcular_pesos_hibridos(H_mah), n);
        w_hlf  = validar_peso(calcular_pesos_hibridos(H_hybrid_lf), n);
        
        W_hist(:, t, :) = [w_eq, w_gmvp, w_gmvp_lw, w_demiguel, w_irw, w_lw, w_rmt, w_mah, w_hlf];
    end
    
    % --- Evaluación Out-of-Sample Multicosto ---
    resultados_metricas = struct();
    sharpe_matrix       = zeros(num_costos, num_estrategias);
    
    for idx_c = 1:num_costos
        c_actual = c_array(idx_c);
        c_etiqueta = sprintf('bps_%d', c_bps(idx_c));
        
        % Benchmark de referencia (Equal Weight como índice 1)
        res_bench   = evaluar_desempeno_os(R_eval, W_hist(:, :, 1), [], c_actual, gamma, f_anual);
        R_bench_net = res_bench.RetornosNetos;
        
        fprintf('\n OUT-OF-SAMPLE RESULTS: %s (Cost = %d bps)\n', nombre_limpio, c_bps(idx_c));
        fprintf('----------------------------------------------------------------------------------------\n');
        fprintf('%-18s | %-9s | %-8s | %-8s | %-11s | %-10s | %-10s\n', ...
            'Strategy', 'Net Ret.', 'Risk', 'Turnover', 'Net Sharpe', 'Max DD (%)', 'Delta_g(bps)');
        fprintf('----------------------------------------------------------------------------------------\n');
        
        for m = 1:num_estrategias
            nombre_m = nombres_est{m};
            W_m      = squeeze(W_hist(:, :, m));
            
            res_m = evaluar_desempeno_os(R_eval, W_m, R_bench_net, c_actual, gamma, f_anual);
            
            % Almacenar resultados por estrategia y nivel de costo
            resultados_metricas.(nombre_m).(c_etiqueta) = res_m;
            sharpe_matrix(idx_c, m) = res_m.SharpeNeto;
            
            fprintf('%-18s | %9.4f | %8.4f | %8.4f | %11.4f | %10.2f | %10.2f\n', ...
                nombre_m, res_m.RetornoNetoAnual, res_m.RiesgoAnual, res_m.TurnoverPromedio, ...
                res_m.SharpeNeto, res_m.MaxDrawdown, res_m.DeltaGamma_bps);
        end
    end
    fprintf('----------------------------------------------------------------------------------------\n');
    
    % Guardar Resultados .mat
    path_guardado = fullfile(dir_resultados, sprintf('res_%s.mat', nombre_base));
    save(path_guardado, 'resultados_metricas', 'sharpe_matrix', 'W_hist', 'R_eval', 'nombres_est', 'c_bps', 'gamma');
    fprintf('  -> Saved MAT results: %s\n', path_guardado);
    
    % --- FIGURAS DEL ARTÍCULO (Sharpe vs c, riqueza a 200 bp, pesos del activo 1) ---
    % Colores/estilos fijos por estrategia y exportación PDF/EPS vectorial + TIFF 600 dpi.
    % El costo de la figura de riqueza es 200 bp, igual que en el artículo (Fig. 2, Tabla 14).
    graficas_articulo(resultados_metricas, sharpe_matrix, W_hist, nombres_est, ...
                      c_bps, nombre_limpio, dir_resultados, 200, 1);

end

fprintf('\nEVALUATION AND REPORT GENERATION COMPLETED SUCCESSFULLY!\n');

function w_out = validar_peso(w, n)
    if isempty(w) || length(w(:)) ~= n || any(isnan(w)) || any(isinf(w))
        w_out = ones(n, 1) / n;
    else
        w_out = reshape(w, n, 1);
    end
end