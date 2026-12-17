function [H_fusion, lambdas] = fusion_convexa_dinamica(matrices_cell)
% FUSION_CONVEXA_DINAMICA Fusiona matrices de dispersión según número de condición
% Entrada:
%   matrices_cell - Cell array con las matrices H_m {H1, H2, ..., Hk}
% Salida:
%   H_fusion      - Matriz resultante de la fusión convexa (n x n)
%   lambdas       - Vector de ponderaciones espectrales (k x 1)

k = length(matrices_cell);
inv_kappas = zeros(k, 1);

% Cálculo del inverso del número de condición para cada estimador
for m = 1:k
    cond_num = cond(matrices_cell{m});
    if isinf(cond_num) || isnan(cond_num) || cond_num == 0
        inv_kappas(m) = 1e-10;
    else
        inv_kappas(m) = 1 / cond_num;
    end
end

% Normalización de pesos espectrales (lambda_m)
lambdas = inv_kappas / sum(inv_kappas);

% Combinación convexa
[n, ~] = size(matrices_cell{1});
H_fusion = zeros(n, n);
for m = 1:k
    H_fusion = H_fusion + lambdas(m) * matrices_cell{m};
end

% Simetrización exacta
H_fusion = (H_fusion + H_fusion') / 2;
end
