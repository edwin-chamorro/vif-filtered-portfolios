% Contraste directo RMT_VIF vs DeMiguel_NC en 100_Portfolios_ME_INV_10x10
% Ejecutar desde la raiz del proyecto, despues de main_backtest.m
% Run from the project root: configure paths
try
    cd(fileparts(mfilename('fullpath')));
catch
end
setup_path;
S = load(fullfile('03_Resultados','res_100_Portfolios_ME_INV_10x10_Clean.mat'));
rm = S.resultados_metricas;
for costo = {'bps_300','bps_400'}
    c = costo{1};
    r = test_sharpe_bootstrap(rm.RMT_VIF.(c).RetornosNetos, rm.DeMiguel_NC.(c).RetornosNetos, ...
        'RMT_VIF','DeMiguel_NC','NumBoot',10000,'BlockLen',[],'Seed',0);
    fprintf('%s: Delta=%.3f z=%.3f p_asint=%.4f p_boot=%.4f\n', c, r.Delta, r.z_asintotico, r.p_asintotico, r.p_bootstrap);
end