function resultado = test_sharpe_bootstrap(ret_A, ret_B, nombre_A, nombre_B, varargin)
% TEST_SHARPE_BOOTSTRAP  Test de bootstrap ESTACIONARIO (Politis & Romano,
% 1994) STUDENTIZADO (Ledoit & Wolf, 2008) para la diferencia de Sharpe
% ratios entre dos series de retornos netos PAREADAS (mismos meses).
%
%   H0: SR(ret_A) = SR(ret_B)      (dos colas)
%
% Reemplaza el bootstrap de test_bootstrap_crucesm.m (bloques de tamano
% FIJO, sin wrap-around) por dos mejoras metodologicas:
%
%   1) BOOTSTRAP ESTACIONARIO: la longitud de cada bloque es aleatoria
%      (geometrica, media = BlockLen) y el muestreo es circular (envuelve
%      al llegar al final de la serie). Esto evita que el principio de la
%      muestra se remuestree con mas frecuencia que el final, que es lo
%      que ocurre con un bloque de tamano fijo cuando el punto de inicio
%      se restringe a [1, T-block_size+1].
%   2) STUDENTIZACION: en cada replica se recalcula tambien el error
%      estandar (formula de Jobson-Korkie/Memmel) y se compara el
%      estadistico studentizado, no la diferencia cruda. Esto es
%      precisamente la contribucion de Ledoit & Wolf (2008) sobre el
%      bootstrap "ingenuo", y es valido incluso con retornos de colas
%      pesadas o heterocedasticos.
%
% Se reportan TRES p-valores para comparar: el asintotico (delta-method),
% el bootstrap studentizado (recomendado) y el bootstrap simple (el mismo
% criterio que test_bootstrap_crucesm.m, para ver cuanto cambia).
%
% USO
%   r = test_sharpe_bootstrap(ret_A, ret_B, 'RMT_VIF', 'DeMiguel_NC');
%   r = test_sharpe_bootstrap(ret_A, ret_B, 'RMT_VIF', 'Equal_Weight', ...
%           'NumBoot', 10000, 'BlockLen', 6, 'Seed', 1);
%
% PARAMETROS OPCIONALES (Name-Value)
%   'NumBoot'    - numero de replicas bootstrap B (default 5000)
%   'BlockLen'   - longitud ESPERADA de bloque L. Si se deja vacio ([]),
%                  se usa la regla automatica round(1.75*T^(1/3)), un
%                  valor tipico ~9 para T=637 (similar en espiritu al
%                  block_size=5 del script original, pero adaptado a T).
%   'Annualize'  - factor de anualizacion del Sharpe mensual, default
%                  sqrt(12) (igual convencion que SharpeNeto en tus
%                  structs: Sharpe_anual = sqrt(12) * media/std mensual).
%   'Seed'       - semilla RNG para reproducibilidad (default 0).
%
% SALIDA: struct con los campos
%   EstrategiaA, EstrategiaB        - nombres (para armar tablas)
%   SharpeA, SharpeB, Delta         - Sharpe anualizado y su diferencia
%   SE_asintotico, z_asintotico     - error estandar y estadistico z
%   p_asintotico                    - p-valor delta-method (2 colas)
%   p_bootstrap                     - p-valor bootstrap studentizado (recomendado)
%   p_bootstrap_simple              - p-valor bootstrap NO studentizado
%                                      (mismo criterio que el script original)
%   BlockLen, NumBoot, T
%
% REFERENCIAS
%   Politis, D.N. & Romano, J.P. (1994). The Stationary Bootstrap.
%     Journal of the American Statistical Association, 89(428), 1303-1313.
%   Ledoit, O. & Wolf, M. (2008). Robust performance hypothesis testing
%     with the Sharpe ratio. Journal of Empirical Finance, 15(5), 850-859.
%   Memmel, C. (2003). Performance Hypothesis Testing with the Sharpe
%     Ratio. Finance Letters, 1, 21-23. (correccion de Jobson & Korkie, 1981)

    p = inputParser;
    addParameter(p, 'NumBoot', 5000);
    addParameter(p, 'BlockLen', []);
    addParameter(p, 'Annualize', sqrt(12));
    addParameter(p, 'Seed', 0);
    parse(p, varargin{:});
    B       = p.Results.NumBoot;
    L       = p.Results.BlockLen;
    annFac  = p.Results.Annualize;
    semilla = p.Results.Seed;

    ret_A = ret_A(:); ret_B = ret_B(:);
    T = length(ret_A);
    if length(ret_B) ~= T
        error('test_sharpe_bootstrap:tam', ...
            'ret_A y ret_B deben tener la misma longitud (meses pareados).');
    end
    if isempty(L)
        L = max(1, round(1.75 * T^(1/3)));
    end

    rng(semilla);

    % --- Estadistico observado y error estandar asintotico ---
    [delta_obs, se_obs, SR_A, SR_B] = jk_delta_se(ret_A, ret_B, annFac);
    z_obs   = delta_obs / se_obs;
    p_asint = 2 * (1 - normcdf(abs(z_obs)));

    % --- Bootstrap estacionario ---
    T_boot    = zeros(B, 1);   % estadistico studentizado por replica
    diff_boot = zeros(B, 1);   % diferencia cruda por replica

    for b = 1:B
        idx  = indices_bootstrap_estacionario(T, L);
        rA_b = ret_A(idx);
        rB_b = ret_B(idx);
        [delta_b, se_b] = jk_delta_se(rA_b, rB_b, annFac);
        diff_boot(b) = delta_b;
        T_boot(b)    = (delta_b - delta_obs) / se_b;
    end

    p_boot        = mean(abs(T_boot) >= abs(z_obs));
    diff_centrada = diff_boot - delta_obs;
    p_boot_simple = mean(abs(diff_centrada) >= abs(delta_obs));

    % --- Empaquetar resultado ---
    resultado = struct();
    resultado.EstrategiaA        = nombre_A;
    resultado.EstrategiaB        = nombre_B;
    resultado.SharpeA            = SR_A;
    resultado.SharpeB            = SR_B;
    resultado.Delta              = delta_obs;
    resultado.SE_asintotico      = se_obs;
    resultado.z_asintotico       = z_obs;
    resultado.p_asintotico       = p_asint;
    resultado.p_bootstrap        = p_boot;
    resultado.p_bootstrap_simple = p_boot_simple;
    resultado.BlockLen           = L;
    resultado.NumBoot            = B;
    resultado.T                  = T;

    fprintf('\n=== %s vs %s ===\n', nombre_A, nombre_B);
    fprintf('Sharpe %-14s : %.4f\n', nombre_A, SR_A);
    fprintf('Sharpe %-14s : %.4f\n', nombre_B, SR_B);
    fprintf('Delta (anualizado)      : %.4f\n', delta_obs);
    fprintf('SE asintotico           : %.4f   (z = %.3f)\n', se_obs, z_obs);
    fprintf('p-valor asintotico      : %.4f\n', p_asint);
    fprintf('p-valor bootstrap (stud): %.4f   <-- recomendado\n', p_boot);
    fprintf('p-valor bootstrap simple: %.4f   (criterio del script original)\n', p_boot_simple);
    fprintf('Bloque esperado L = %d, B = %d replicas, T = %d\n', L, B, T);
end

% ------------------------------------------------------------------
function [delta, se, SR1, SR2] = jk_delta_se(r1, r2, annFac)
% Diferencia de Sharpe anualizada y su error estandar asintotico
% (Jobson & Korkie, 1981; correccion de Memmel, 2003).
    T   = length(r1);
    mu1 = mean(r1); mu2 = mean(r2);
    s1  = std(r1);  s2  = std(r2);
    cv  = cov(r1, r2); s12 = cv(1,2);

    SR1 = annFac * mu1 / s1;
    SR2 = annFac * mu2 / s2;
    delta = SR1 - SR2;

    rho   = s12 / (s1 * s2);
    theta = (1/T) * ( 2 - 2*rho ...
                       + 0.5*(mu1^2/s1^2) + 0.5*(mu2^2/s2^2) ...
                       - (mu1*mu2/(s1*s2)) * rho^2 );
    se = annFac * sqrt(max(theta, eps));
end

% ------------------------------------------------------------------
function idx = indices_bootstrap_estacionario(T, L)
% Generador de indices del bootstrap ESTACIONARIO (Politis & Romano,
% 1994): bloques de longitud aleatoria geometrica (media L), muestreo
% circular (sin sesgo de borde), preservando el apareamiento entre series.
    idx = zeros(T, 1);
    p_reinicio = 1 / L;
    t = randi(T);
    idx(1) = t;
    for k = 2:T
        if rand() < p_reinicio
            t = randi(T);
        else
            t = t + 1;
            if t > T
                t = 1;
            end
        end
        idx(k) = t;
    end
end