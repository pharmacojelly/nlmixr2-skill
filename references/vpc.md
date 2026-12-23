# Advanced VPC Reference (`vpc` and `tidyvpc`)

On-demand reference for TAD/censored VPCs, full `vpcPlot()` arguments, and `tidyvpc` edge behaviors. Default cached `tidyvpc` VPC/pcVPC usage is in `SKILL.md`.

## Time-after-dose and censored VPCs

```r
library(nlmixr2plot)
vpcPlotTad(fit, method = "tidyvpc")   # x = time after dose
vpcCens(fit, method = "tidyvpc")      # censored (BLQ) VPC, x = time
vpcCensTad(fit, method = "tidyvpc")   # censored VPC, x = tad
```

`vpcCens*` default `lloq`/`uloq` from `fit$dataLloq` / `fit$dataUloq` with `cens = TRUE`.

## Key `vpcPlot()` arguments

| Argument | Default | Meaning |
|----------|---------|---------|
| `method` | `"vpc"` | `"vpc"` or `"tidyvpc"` (recommended default in this skill) |
| `data` | `NULL` (fitted data) | Observed data used to augment the VPC |
| `n` | `300` | Number of VPC simulations (ignored when a `vpcSim` object is supplied) |
| `bins` | `"jenks"` | `"jenks"`, `"ntile"`, `"equal"`, `"pretty"`, or numeric breakpoints (`"time"` is `vpc`-only) |
| `n_bins` | `"auto"` | Target number of bins for automatic binning |
| `bin_mid` | `"mean"` | `"mean"` or `"middle"` |
| `show` | `NULL` | `obs_dv`, `obs_ci`, `pi`, `pi_as_area`, `pi_ci`, `obs_median`, `sim_median`, `sim_median_ci` |
| `stratify` | `NULL` | 1–2 stratification variables |
| `pred_corr` | `FALSE` | Prediction-corrected VPC (requires `vpcSim(..., pred = TRUE)` when reusing sims) |
| `pred_corr_lower_bnd` | `0` | Lower bound for prediction correction |
| `pi` | `c(0.05, 0.95)` | Simulated prediction interval |
| `ci` | `c(0.05, 0.95)` | Confidence interval of observed percentiles (`ci[2] - ci[1]` = 90% by default) |
| `uloq`, `lloq` | from fit | Quantification limits |
| `log_y`, `log_y_min` | `FALSE`, `1e-3` | Log y-axis controls |
| `smooth` | `TRUE` | Connect bin midpoints (vs rectangular boxes) |
| `vpc_theme` | `NULL` | Theme from `vpc_theme()` |
| `facet`, `scales`, `labeller` | `"wrap"`, `"fixed"`, `NULL` | Faceting controls |
| `vpcdb` | `FALSE` | Return underlying binned VPC data instead of a plot |
| `seed` | `1009` | RNG seed for simulation |
| `idv` | `"time"` (`"tad"` for `*Tad`) | Independent variable |
| `cens` | `FALSE` | Censored VPC flag |

Extra `...` arguments pass through to `rxSolve()` (e.g., solver options, `nSub`, `nStud`). For `pred_corr = TRUE` with a supplied `vpcSim` object, pass the same `...` given to `vpcSim()`.

## `tidyvpc` specifics (`nlmixr2plot >= 5.2.0`)

- `data =` is honored by both simulated and observed data; records with `MDV = 1` are dropped even when `EVID` is present.
- Multi-endpoint fits match simulated and observed compartments by name without spurious `NA` panels.
- With `data =` on a non-normal endpoint, supply a numeric `CMT` column.
- `vpcdb = TRUE` lets you inspect binning before publishing.
- The `vpc` engine prints a harmless `No software packages matched for filtering values, not filtering` notice (`tidyvpc` does not).

## Upstream

- `vpcPlot()`: https://nlmixr2.github.io/nlmixr2plot/reference/vpcPlot.html
- `vpcSim()`: https://nlmixr2.github.io/nlmixr2est/reference/vpcSim.html
- `tidyvpc`: https://github.com/ronkeizer/tidyvpc
