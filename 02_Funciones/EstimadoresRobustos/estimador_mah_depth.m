function H = estimador_mah_depth(X_win)
% ESTIMADOR_MAH_DEPTH Estimador ponderado por la función de profundidad Mahalanobis
% Entrada:
%   X_win - Matriz de rendimientos pasados (tau x n)
% Salida:
%   H     - Matriz de dispersión robusta (n x n)

[T, n] = size(X_win);
mu_0 = median(X_win)';

% Estimación inicial de dispersión
H_0 = cov(X_win);
inv_H0 = pinv(H_0);

% Cálculo de la Profundidad Mahalanobis Robustecida D_M(X_t)
D_M = zeros(T, 1);
for t = 1:T
    diff_t = (X_win(t, :)' - mu_0);
    mahal_dist = diff_t' * inv_H0 * diff_t;
    D_M(t) = 1 / (1 + mahal_dist);
end

% Media y covarianza ponderadas por profundidad
suma_pesos = sum(D_M);
mu_depth = sum(X_win .* D_M, 1)' / suma_pesos;

H = zeros(n, n);
for t = 1:T
    diff_t = (X_win(t, :)' - mu_depth);
    H = H + D_M(t) * (diff_t * diff_t');
end
H = H / suma_pesos;

H = (H + H') / 2;
end