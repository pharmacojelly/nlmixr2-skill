# VPCs with `vpc` and `tidyvpc`

Reference for visual predictive checks in `nlmixr2`. `nlmixr2plot` ships two VPC engines selected with `method =`:

- `"vpc"`: the `vpc` package (default when installed).
- `"tidyvpc"`: the `tidyvpc` package (default in this skill's Quarto report template; recommended for reliability on newer package versions).

Both engines return a `ggplot` object and accept the same core arguments. Tested with `nlmixr2plot 5.2.1`, `vpc 1.2.2`, and `tidyvpc 1.6.0`.

## Basic usage

```r
library(nlmixr2plot)

vpcPlot(fit)                                          # default engine
vpcPlot(fit, method = "tidyvpc")                      # tidyvpc engine
vpcPlot(fit, method = "tidyvpc", pred_corr = TRUE)    # prediction-corrected VPC
```

Because both return `ggplot` objects, add themes with `+` and export with `ggplot2::ggsave()`.

## Time-after-dose and censored VPCs

```r
vpcPlotTad(fit, method = "tidyvpc")   # x = time after dose
vpcCens(fit, method = "tidyvpc")      # censored (BLQ) VPC, x = time
vpcCensTad(fit, method = "tidyvpc")   # censored VPC, x = tad
```

`vpcCens*` use `lloq`/`uloq` (defaulting to `fit$dataLloq` / `fit$dataUloq`) and `cens = TRUE`.

## Key arguments

| Argument | Default | Meaning |
|----------|---------|---------|
| `method` | `"vpc"` | `"vpc"` or `"tidyvpc"` |
| `data` | `NULL` (fitted data) | Observed data used to augment the VPC |
| `n` | `300` | Number of VPC simulations (ignored when a `vpcSim` object is supplied) |
| `bins` | `"jenks"` | `"density"`, `"time"`, `"data"`, `"none"`, a `classInterval()` method, or numeric breakpoints |
| `n_bins` | `"auto"` | Target number of bins for automatic binning |
| `bin_mid` | `"mean"` | `"mean"` or `"middle"` |
| `show` | `NULL` | `obs_dv`, `obs_ci`, `pi`, `pi_as_area`, `pi_ci`, `obs_median`, `sim_median`, `sim_median_ci` |
| `stratify` | `NULL` | 1–2 stratification variables |
| `pred_corr` | `FALSE` | Prediction-corrected VPC |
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

Extra `...` arguments pass through to `rxSolve()` (e.g., solver options, `nSub`, `nStud`).

## Reusing and caching simulations (default in reports)

Pass a `vpcSim()` object as `fit` so plotting both VPC and pcVPC (or tweaking plot aesthetics) reuses one simulation. Cache `vpcSim()` with `:=` in `cache/` using a closure wrapper so `fit` stays out of the cache key (see `references/nlmixr2save.md`):

```r
library(nlmixr2save)
options(nlmixr2save.dir = "cache")
dir.create("cache", showWarnings = FALSE)

myVpcSim <- function(n, pred = TRUE) vpcSim(fit, n = n, pred = pred)
saveFitRandom("myVpcSim")

set.seed(1009)
vpc_sim := myVpcSim(500, pred = TRUE)                 # pred = TRUE required for pred_corr
vpcPlot(vpc_sim, method = "tidyvpc")
vpcPlot(vpc_sim, method = "tidyvpc", pred_corr = TRUE)
```

For `pred_corr = TRUE`, pass the same `...` given to `vpcSim()`. Supplying both a `vpcSim` object and `n` warns that `n` is ignored.

## `tidyvpc`-specific behavior (`nlmixr2plot >= 5.2.0`)

- Confidence-band width is `ci[2] - ci[1]` (`c(0.05, 0.95)` = 90% band).
- A supplied `vpcSim()` object is reused rather than re-simulated.
- `data =` is honored by both simulated and observed data; records with `MDV = 1` are dropped even when `EVID` is present.
- Multi-endpoint fits match simulated and observed compartments by name without spurious `NA` panels.
- With `data =` on a non-normal endpoint, supply a numeric `CMT` column.
- `pred_corr = TRUE` with a supplied simulation requires `vpcSim(..., pred = TRUE)`.

## Practical notes

- The `vpc` engine prints `No software packages matched for filtering values, not filtering` (harmless; `tidyvpc` does not).
- `bins = "jenks"` (default) works in both engines. For `method = "tidyvpc"`, use `"jenks"`, `"ntile"`, `"equal"`, `"pretty"`, or explicit numeric breakpoints (`bins = "time"` is supported by the `vpc` engine only).
- `vpcdb = TRUE` lets you inspect binning before publishing.

## References

- `vpcPlot()`: https://nlmixr2.github.io/nlmixr2plot/reference/vpcPlot.html
- `vpcSim()`: https://nlmixr2.github.io/nlmixr2est/reference/vpcSim.html
- Blog: https://blog.nlmixr2.org/blog/2026-02-27-tidyvpc/
- `tidyvpc`: https://github.com/ronkeizer/tidyvpc
