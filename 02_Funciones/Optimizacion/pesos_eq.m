function w = pesos_eq(R_in)
% PESOS_EQ Calcula el portafolio 1/N (Naïve Benchmark)
N = size(R_in, 2);
w = ones(N, 1) / N;
end