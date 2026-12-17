function H = estimador_ledoit_wolf(X_win)
% ESTIMADOR_LEDOIT_WOLF Calcula la matriz de covarianza por contraccion lineal
% Entrada:
%   X_win - Matriz de rendimientos pasados (tau x n)
% Salida:
%   H     - Matriz de dispersión robusta (n x n)

[N, p] = size(X_win);
X_win = X_win - mean(X_win);
S = (X_win' * X_win) / N;

% Matriz objetivo (prior) de varianza constante
var_mat = diag(S);
sqrt_var = sqrt(var_mat);
rBar = (sum(sum(S ./ (sqrt_var * sqrt_var'))) - p) / (p * (p - 1));
prior = rBar * (sqrt_var * sqrt_var');
prior(logical(eye(p))) = var_mat;

% Cálculo del parámetro óptimo de contracción (shrinkage)
y = X_win.^2;
phiMat = (y' * y) / N - S.^2;
phi = sum(sum(phiMat));

term1 = ((X_win.^3)' * X_win) / N;
term2 = repmat(var_mat, 1, p) .* S;
thetaMat = term1 - term2;
thetaMat(logical(eye(p))) = 0;
rho = sum(sum(thetaMat)) * rBar;

gamma = norm(S - prior, 'fro')^2;
kappa = (phi - rho) / gamma;
shrinkage = max(0, min(1, kappa / N));

% Combinación convexa
H = shrinkage * prior + (1 - shrinkage) * S;
end