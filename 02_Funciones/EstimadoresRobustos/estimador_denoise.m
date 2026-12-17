function H = estimador_denoise(X_win)
% ESTIMADOR_DENOISE Filtrado espectral de ruido basado en Marcenko-Pastur
% Entrada:
%   X_win - Matriz de rendimientos pasados (tau x n)
% Salida:
%   H     - Matriz de dispersión filtrada (n x n)

[N, p] = size(X_win);
S = cov(X_win);

% Descomposición espectral (Valores y Vectores Propios)
[V, D] = eig(S);
lambda = diag(D);

% Límite superior teórico de Marcenko-Pastur
q = N / p;
sigma2 = mean(lambda); 
lambda_max = sigma2 * (1 + sqrt(1/q))^2;

% Reemplazar valores propios dominados por el ruido por su promedio
es_ruido = lambda <= lambda_max;
if any(es_ruido)
    lambda(es_ruido) = mean(lambda(es_ruido));
end

% Reconstrucción de la matriz y simetrización exacta
H = V * diag(lambda) * V';
H = (H + H') / 2;
end