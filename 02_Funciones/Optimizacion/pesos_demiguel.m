function w = pesos_demiguel(R_or_H, gamma)
% PESOS_DEMIGUEL Pesos optimizados con restricción de no ventas en corto (NC) y norma L2
% Ref: DeMiguel, Garlappi, Nogales & Uppal (2009). Management Science.
%
% Entradas:
%   R_or_H - Matriz de retornos (tau x N / N x tau) O matriz de covarianza (N x N)
%   gamma  - Factor de penalización L2 / Shrinkage de pesos (por defecto: 1e-4)
% Salida:
%   w      - Vector columna de pesos (N x 1)

    if nargin < 2 || isempty(gamma), gamma = 1e-4; end
    
    % 1. Detectar si el insumo son retornos R o covarianza H
    [filas, cols] = size(R_or_H);
    
    if filas ~= cols
        % Es una matriz de retornos R
        if filas < cols
            R = R_or_H'; % Transponer a formato (tau x N)
        else
            R = R_or_H;
        end
        H = cov(R); % Calcular la matriz de covarianza (N x N)
    else
        % Ya es una matriz de covarianza H (N x N)
        H = R_or_H;
    end

    n = size(H, 1);
    
    % 2. Matriz H modificada con penalización de norma L2 (Ridge)
    H_mod = 2 * (H + gamma * eye(n));
    
    % Restricciones de Igualdad: sum(w) = 1
    Aeq = ones(1, n);
    beq = 1;
    
    % Restricciones de Cota (No ventas en corto: 0 <= w_i <= 1)
    lb = zeros(n, 1);
    ub = ones(n, 1);
    
    % Configuración silenciosa para quadprog
    options = optimoptions('quadprog', 'Display', 'off', 'Algorithm', 'interior-point-convex');
    
    f = zeros(n, 1);
    
    try
        [w, ~, exitflag] = quadprog(H_mod, f, [], [], Aeq, beq, lb, ub, [], options);
        if exitflag ~= 1 || isempty(w) || any(isnan(w))
            w = ones(n, 1) / n;
        end
    catch
        w = ones(n, 1) / n;
    end
    
    w = reshape(w, n, 1);
end
