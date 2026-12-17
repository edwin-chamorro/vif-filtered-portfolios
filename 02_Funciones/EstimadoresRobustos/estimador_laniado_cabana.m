function H = estimador_laniado_cabana(X_win, alpha_param)
% ESTIMADOR_LANIADO_CABANA Estimador de dispersión regularizado por profundidad (Laniado & Cabana, 2022)
% Entrada:
%   X_win       - Matriz de rendimientos pasados (tau x n)
%   alpha_param - Parámetro de ajuste de escala espectral en [0, 1] (por defecto 0.5)
% Salida:
%   H           - Matriz de dispersión robusta Laniado-Cabana (n x n)

    if nargin < 2
        alpha_param = 0.5;
    end

    [T, n] = size(X_win);
    mu_R = median(X_win)'; % Localización robusta (vector mediano)
    
    % Covarianza base y pseudoinversa para medir distancias
    S_0 = cov(X_win);
    inv_S0 = pinv(S_0);
    
    % Cálculo de la profundidad de datos (Mahalanobis depth)
    depth_vals = zeros(T, 1);
    for t = 1:T
        diff_t = (X_win(t, :)' - mu_R);
        depth_vals(t) = 1 / (1 + diff_t' * inv_S0 * diff_t);
    end
    
    % Matriz Sigma_depth ponderada por la profundidad de datos
    suma_depth = sum(depth_vals);
    Sigma_depth = zeros(n, n);
    for t = 1:T
        diff_t = (X_win(t, :)' - mu_R);
        Sigma_depth = Sigma_depth + depth_vals(t) * (diff_t * diff_t');
    end
    Sigma_depth = Sigma_depth / suma_depth;
    
    % Regularización hacia la matriz diagonal
    H = alpha_param * Sigma_depth + (1 - alpha_param) * diag(diag(Sigma_depth));
    
    % Simetrización exacta
    H = (H + H') / 2;
end