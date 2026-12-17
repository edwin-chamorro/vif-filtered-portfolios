function res = evaluar_desempeno_os(R_eval, W_hist, R_benchmark, c, gamma, f_anual, Rf)
% EVALUAR_DESEMPENO_OS Evaluación Out-of-Sample según el ítem 3.3
% Entradas:
%   R_eval      - Matriz de retornos fuera de muestra (num_eval x N)
%   W_hist      - Matriz de pesos históricos aplicados (N x num_eval)
%   R_benchmark - Vector de retornos netos de la estrategia base 1/N (num_eval x 1)
%   c           - Costo de transacción proporcional (ej. 0.0050 para 50 bps)
%   gamma       - Nivel de aversión relativa al riesgo (ej. 5)
%   f_anual     - Factor de anualización (12 para mensual, 252 para diario)
%   Rf          - Vector o escalar de tasa libre de riesgo (por defecto 0)

if nargin < 7 || isempty(Rf), Rf = zeros(size(R_eval, 1), 1); end
if nargin < 6 || isempty(f_anual), f_anual = 12; end
if nargin < 5 || isempty(gamma), gamma = 5; end
if nargin < 4 || isempty(c), c = 0.0050; end

% Convertir a matriz numérica si viene como tabla
if istable(R_eval), R_eval = table2array(R_eval); end


[num_eval, N] = size(R_eval);
if isscalar(Rf), Rf = repmat(Rf, num_eval, 1); end

tau_t   = zeros(num_eval, 1);
R_p_raw = zeros(num_eval, 1);
R_p_net = zeros(num_eval, 1);

% --- 1. Cálculo de Turnover con Deriva de Precios y Retornos ---
for t = 1:num_eval
    w_t = W_hist(:, t);
    R_i = R_eval(t, :)';

    % Retorno bruto del portafolio en t
    R_p_raw(t) = w_t' * R_i;

    if t == 1
        % Primer periodo: costo de entrada
        tau_t(t) = sum(abs(w_t));
    else
        w_prev = W_hist(:, t-1);
        R_i_prev = R_eval(t-1, :)';

        % Peso antes del rebalanceo debido a la deriva de precios (Eq. Secc 3.3)
        denom = sum(w_prev .* (1 + R_i_prev)) + (1 - sum(w_prev)) * (1 + Rf(t-1));
        w_tilde = (w_prev .* (1 + R_i_prev)) / denom;

        % Turnover ajustado (Eq. 4)
        tau_t(t) = sum(abs(w_t - w_tilde)) + abs(sum(w_t) - sum(w_tilde));
    end

    % Retorno neto ajustado por costos de transacción (Eq. 5)
    R_p_net(t) = (1 + R_p_raw(t)) * (1 - tau_t(t) * c) - 1;
end

% --- 2. Estadísticas de Desempeño ---
mu_hat_net = mean(R_p_net);
sigma_hat  = std(R_p_net);

ret_neto_anual = mu_hat_net * f_anual;
vol_anual      = sigma_hat * sqrt(f_anual);

sharpe_bruto = (mean(R_p_raw) * f_anual) / (std(R_p_raw) * sqrt(f_anual));
sharpe_neto  = ret_neto_anual / vol_anual;

% --- 3. Maximum Drawdown ---
cum_wealth = cumprod(1 + R_p_net);
peak       = cummax(cum_wealth);
drawdown   = (cum_wealth - peak) ./ peak;
max_dd     = abs(min(drawdown)) * 100;

% --- 4. Utilidad Cuadrática y Tarifa Delta_gamma ---
U_pj = (1 + R_p_net) - 0.5 * (gamma / (1 + gamma)) * ((1 + R_p_net).^2);

delta_gamma_bps = NaN;
if nargin >= 3 && ~isempty(R_benchmark)
    U_pi = (1 + R_benchmark) - 0.5 * (gamma / (1 + gamma)) * ((1 + R_benchmark).^2);

    E_Upj = mean(U_pj);
    E_Upi = mean(U_pi);

    % Performance fee of Kirby & Ostdiek (2012): Delta solves
    %   mean(U(1 + R_p_net - Delta)) = mean(U(1 + R_benchmark)),
    % with U(x) = x - (theta/2) x^2 and theta = gamma/(1+gamma).
    % Expanding gives (theta/2) Delta^2 + b Delta - dU = 0, whose root that
    % vanishes at dU = 0 is Delta = (-b + sqrt(b^2 + 2 theta dU)) / theta,
    % where b = 1 - theta*E[1 + R_p_net] and dU = E[U_pj] - E[U_pi].
    % (Same expression as eq. (deltag) of the article.)
    theta     = gamma / (1 + gamma);
    b_coef    = 1 - theta * mean(1 + R_p_net);
    dU        = E_Upj - E_Upi;
    term_sqrt = b_coef^2 + 2 * theta * dU;

    if term_sqrt >= 0
        delta_gamma     = (-b_coef + sqrt(term_sqrt)) / theta;
        delta_gamma_bps = delta_gamma * f_anual * 10000;
    end
end

% --- Guardar Resultados ---
res.RetornoNetoAnual = ret_neto_anual;
res.RiesgoAnual      = vol_anual;
res.TurnoverPromedio = mean(tau_t);
res.SharpeBruto      = sharpe_bruto;
res.SharpeNeto       = sharpe_neto;
res.MaxDrawdown      = max_dd;
res.DeltaGamma_bps   = delta_gamma_bps;
res.RetornosNetos    = R_p_net;
res.RiquezaAcumulada = cum_wealth;
end

