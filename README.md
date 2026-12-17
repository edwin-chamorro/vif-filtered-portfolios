# Redundancy-filtered inverse-risk portfolios

MATLAB code that reproduces the results of the article

> Chamorro, E. and Laniado, H., *Redundancy-filtered inverse-risk portfolios: a VIF-based approach with regularized dispersion matrices*. Submitted to *Quantitative Finance*.

The proposed rule weights each asset by its inverse volatility multiplied by its tolerance (the reciprocal of its variance inflation factor), both computed from a regularized dispersion matrix **H**:

w_i ∝ 1 / ( H_ii^{3/2} (H^{-1})_ii ),

and is evaluated out of sample against 1/n, inverse-risk weighting and three long-only minimum-variance rules on six Fama–French datasets, net of proportional transaction costs.

## Requirements

- MATLAB R2020a or later (the figures use `exportgraphics`).
- Optimization Toolbox (`quadprog`, used by the minimum-variance benchmarks).
- Statistics and Machine Learning Toolbox (`normcdf`, used by the Sharpe-ratio test).

## Data

The six datasets are monthly value-weighted returns from the Kenneth R. French Data Library,
<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>, downloaded on 24 September 2026:
`6_Portfolios_2x3`, `10_Industry_Portfolios`, `25_Portfolios_5x5`, `48_Industry_Portfolios`, `100_Portfolios_10x10` and `100_Portfolios_ME_INV_10x10`.

The cleaned monthly series used in the article (July 1963 – July 2026; datasets that start later are used from their first fully observed month) are provided in `01_Datos/Processed/` as `.mat` and `.csv` files. To rebuild them from the original files, download the CSV files from the library into `01_Datos/Raw/` and run `01_Datos/Procesar_Datos.m`. Please cite the data library if you use the data.

## How to reproduce the results

Run the scripts from the project root, in this order:

| Step | Script | Output | Article |
|---|---|---|---|
| 1 | `main_backtest.m` | `03_Resultados/res_*.mat`, figures, results printed for every cost | Tables 3–8; Figures 1–3 |
| 2 | `run_bootstrap_todos_cruces.m` | `03_Resultados/bootstrap_significancia_EW.csv` | Tables 12–13 |
| 3 | `tablas_articulo.m` | Summary tables printed in the Command Window | Tables 9–12, 14 and Holm correction |
| 4 | `contraste_RMT_vs_NC.m` | Head-to-head test RMT_VIF vs DeMiguel_NC | Section 6.4 |
| — | `regenerar_figuras_articulo.m` | Figures 1–3 rebuilt from the saved results, without re-running the backtest | Figures 1–3 |

`main_backtest.m` runs the full rolling-window backtest (estimation window of 120 months, costs from 50 to 600 bp) and can take several minutes for the 100-asset datasets. The bootstrap uses 10,000 resamples per test with a fixed seed, so the p-values are reproducible.

## Repository structure

```
setup_path.m                     adds all project folders to the MATLAB path
main_backtest.m                  rolling-window backtest of the nine strategies
run_bootstrap_todos_cruces.m     studentized stationary-bootstrap tests vs 1/n
tablas_articulo.m                summary tables of the article
contraste_RMT_vs_NC.m            head-to-head bootstrap test
regenerar_figuras_articulo.m     article figures from saved results
01_Datos/
    Procesar_Datos.m             cleaning of the raw French CSV files
    Processed/                   cleaned datasets used in the article
02_Funciones/
    EstimadoresRobustos/         Ledoit-Wolf, RMT denoising, Mahalanobis depth,
                                 Laniado-Cabana, condition-number-weighted fusion
    Optimizacion/                redundancy-filtered weights, 1/n, IRW,
                                 long-only minimum variance, norm-constrained rule
    Metricas/                    out-of-sample evaluation, turnover, costs,
                                 performance fee, Sharpe-ratio bootstrap test
    Utils/                       figure style and export
03_Resultados/                   created by the scripts
```

## Strategy labels

| Label | Rule |
|---|---|
| `Equal_Weight` | 1/n |
| `GMVP_Sample` | Long-only minimum variance, sample covariance |
| `GMVP_LW` | Long-only minimum variance, Ledoit–Wolf covariance |
| `DeMiguel_NC` | Long-only minimum variance, ridge-regularized covariance |
| `IRW_Sample` | Inverse-risk weighting, sample volatilities |
| `LW_VIF` | Redundancy filter on the Ledoit–Wolf matrix |
| `RMT_VIF` | Redundancy filter on the RMT-denoised matrix |
| `MahDepth_VIF` | Redundancy filter on the Mahalanobis-depth matrix |
| `Hybrid_LF` | Redundancy filter on the condition-number-weighted fusion |

## License

MIT License (see `LICENSE`).

## Citation

If you use this code, please cite the article above. Code DOI: [to be added after the Zenodo release].
