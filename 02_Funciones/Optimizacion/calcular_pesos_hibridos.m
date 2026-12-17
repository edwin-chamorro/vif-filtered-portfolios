function w = calcular_pesos_hibridos(H)
% CALCULAR_PESOS_HIBRIDOS Asigna pesos incorporando tolerancia VIF y riesgo individual
% Entrada:
%   H - Matriz de dispersión (n x n)
% Salida:
%   w - Vector de pesos óptimos del portafolio (n x 1)

    n = size(H, 1);
    inv_H = pinv(H); % Pseudoinversa para estabilidad numérica
    
    diag_H = diag(H);
    diag_invH = diag(inv_H);
    
    % Funcional unnormalized weight phi_i = 1 / (H_ii^(3/2) * (H^-1)_ii)
    phi = 1 ./ ((diag_H .^ 1.5) .* diag_invH);
    
    % Manejo de posibles inestabilidades numéricas
    phi(isnan(phi) | isinf(phi)) = 0;
    
    if sum(phi) == 0
        w = ones(n, 1) / n; % Respaldo 1/n si la matriz colapsa
    else
        w = phi / sum(phi); % Normalización
    end
end