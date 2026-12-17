function w = pesos_gmvp(R_in, Sigma)
% PESOS_GMVP Calcula los pesos del Portafolio de Mínima Varianza Global
%
% Entradas:
%   R_in  - Matriz (M x N) de retornos dentro de la muestra
%   Sigma - (Opcional) Matriz de covarianza (N x N). Si no se provee, usa la muestral.

[~, N] = size(R_in);

if nargin < 2 || isempty(Sigma)
    Sigma = cov(R_in);
end

% Resolver optimización cuadrática con restricción de no venta en corto
% min (1/2) * w' * Sigma * w   s.t.   sum(w) = 1,  w >= 0
H = Sigma;
f = zeros(N, 1);
Aeq = ones(1, N);
beq = 1;
lb = zeros(N, 1);
ub = ones(N, 1);

options = optimoptions('quadprog', 'Display', 'off');
w = quadprog(H, f, [], [], Aeq, beq, lb, ub, [], options);

if isempty(w)
    w = ones(N, 1) / N; % Fallback a 1/N si la optimización no converge
end
end
