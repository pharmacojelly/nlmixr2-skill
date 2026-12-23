# Reporting (default: Quarto `.qmd` to HTML)

Default reporting format for `nlmixr2` results: one Quarto document (`report.qmd`) rendered to HTML, containing only headings, figures, and tables. Do not add subjective interpretation, conclusions, or filler prose.

Start from `assets/report-template.qmd`.

## Required sections

Include all nine sections below in the default report:

1. `## Dataset and run summary`
   - `summarize_dataset(data, cov_cols, dose_col)` (`scripts/report_tables.R`): `N_sub`, `N_obs`, per-dose subject and observation counts, BLQ count and percentage (when `CENS` exists), and continuous covariate summaries (median `[min, max]`).
   - `summarize_run(fit)`: estimator, `fit$message`, `fit$covMethod`, and `fit$runInfo` warnings.
2. `## Model structure`
   - `modelDiagram(fit, engine = "ggplot2", labels = TRUE)` and aligned LaTeX equations (`fit`).
3. `## Parameter estimates`
   - Fixed effects (including residual-error SDs): `knitr::kable(fit$parFixedDf, digits = 3)`.
   - Random effects (Omega, full covariance): `knitr::kable(extract_omega_rse(fit), digits = 4, row.names = FALSE)` from `scripts/extract_omega_rse.R` (`Parameter`, `Scale`, `Estimate`, `BSV(CV%)`, `SE`, `%RSE`, `Shrink(SD)%`).
   - High parameter correlations (`|r| > 0.7`): `knitr::kable(extract_high_cor(fit, threshold = 0.7), digits = 3, row.names = FALSE)` from `scripts/report_tables.R`.
4. `## Objective function`
   - `fit$objDf` with `fit$covMethod` appended (`OBJF`, `AIC`, `BIC`, `Log-likelihood`, condition numbers, `CovMethod`).
5. `## GOF diagnostics`
   - 2x3 equal-sized GOF plot from `scripts/gof_plot.R` (`build_gof_plot(fit, ..., group_col = "auto")`). For multi-dose datasets, keep `DOSE` via `table = tableControl(keep = "DOSE")` so panels are colored by dose; single-dose datasets stay ungrouped.
6. `## Visual predictive checks`
   - Standard VPC and prediction-corrected VPC (`pred_corr = TRUE`) using `method = "tidyvpc"`, with `vpcSim(fit, n = 500, pred = TRUE)` cached in `cache/` via a closure registered with `saveFitRandom()` and `:=`.
7. `## ETA diagnostics`
   - `build_eta_dist_plot(fit)` and `build_eta_cov_plot(fit, cov_cols, dose_col)` from `scripts/diagnostic_plots.R`.
8. `## Individual fits`
   - `build_indiv_fits_plot(fit, n_per_dose = 3L, n_outliers = 2L, dose_col = "DOSE")` from `scripts/diagnostic_plots.R` (representative subjects across dose cohorts plus top `|CWRES|` outliers).
9. `## Reproducibility`
   - Compact one-row provenance table from `summarize_provenance(data_file)`: render timestamp, input data filename, R version, and `nlmixr2`, `nlmixr2est`, `nlmixr2plot`, `nlmixr2save`, and `rxode2` versions.

If a subsection truly does not apply (for example, no covariates or dose cohorts for `build_eta_cov_plot()`), omit that figure without adding filler text.

## Rules

- Format: `.qmd` with `format: html` (only render `.docx` or `.pdf` when explicitly requested; see `references/model-diagrams-equations.md`).
- Chunk options in YAML: `echo: false`, `warning: false`, `message: false`. Put setup, fitting, and caching inside a chunk with `#| include: false` so HTML never leaks R code blocks or `parameter labels from comments...` console notices.
- Cache fits and VPC simulations in `cache/` (`options(nlmixr2save.dir = "cache")` + `:=`).
- No prose paragraphs, no "the model fitted well", no recommendations, and no discussion. Only add interpretation when the user explicitly asks for it.

## Template

The ready-to-run template lives at `assets/report-template.qmd` (wired to `assets/example_pk.csv` and the four helper scripts in `scripts/`). Copy and adapt it for each analysis.

## Rendering

```sh
quarto render report.qmd --to html
```

```r
quarto::quarto_render("report.qmd")
```

## Notes

- Equations render natively in HTML via MathJax. The `align*` to `aligned` / drop-`&` fix-up is only needed for Word (`.docx`); see `references/model-diagrams-equations.md`.
- Tables default to `knitr::kable(...)`. Use `flextable` or `gt` only when requested.
