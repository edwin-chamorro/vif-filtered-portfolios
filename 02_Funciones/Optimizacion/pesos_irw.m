function w = pesos_irw(H)
% PESOS_IRW Calcula los pesos del portafolio mediante Inverse Risk Weighting (IRW / PIR)
% Ref: Kirby & Ostdiek (2012), Puerta & Laniado (2010)
%
% Entradas:
%   H - Matriz de covarianza o dispersión (n x n)
% Salida:
%   w - Vector columna de pesos (n x 1) tal que sum(w) = 1

n = size(H, 1);

% Extracción de desviaciones estándar (volatilidad individual)
sigma = sqrt(diag(H));

% Control defensivo contra valores nulos o negativos
sigma(sigma <= 0 | isnan(sigma)) = mean(sigma(sigma > 0), 'omitnan');
if isempty(sigma) || all(isnan(sigma))
    w = ones(n, 1) / n;
    return;
end

% Ponderación Inversa al Riesgo: w_i = (1 / sigma_i) / sum(1 / sigma_j)
inv_sigma = 1 ./ sigma;
w = inv_sigma / sum(inv_sigma);

% Garantizar formato vector columna (n x 1)
w = reshape(w, n, 1);
end