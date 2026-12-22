# The nlmixr2 7.0 Covariance Step

Reference for reporting full-covariance standard errors from an `nlmixr2` fit. Applies to `nlmixr2` 7.0+ (verified with `nlmixr2 7.0.1` / `nlmixr2est 7.2.1`).

## Default Requirement

Keep `covFull = TRUE` (the default; `covMethod` reads `"r,s (full)"`) so the covariance covers structural thetas, covariate thetas, residual-error SDs, and Omega — then report `SE` and `%RSE` for every parameter that has one:

- **Fixed effects (including residual-error SDs)**: `fit$parFixedDf` (columns `SE`, `%RSE`).
- **Omega (BSV variances and covariances)**: `fit$cov` (`om.<eta>` and `cov.<eta1>.<eta2>` rows), extracted via `scripts/extract_omega_rse.R`.

Reporting is required; **a missing RSE is not a failure**. It is expected for `fix()`ed, IOV, and mixture-probability parameters (see [Not Covered](#not-covered)). Compute and report what is available and note anything missing.

## What Changed in 7.0

Before 7.0, the default covariance step covered only structural thetas; residual-error SDs such as `add.sd` had no `SE`, `%RSE`, or CI. From 7.0 onward, the full covariance step covers the whole theta + residual + Omega system:

```r
library(nlmixr2)
library(nlmixr2save)
options(nlmixr2save.dir = "cache")
dir.create("cache", showWarnings = FALSE)

fit := nlmixr2(one.cmt, pk_data, est = "focei", control = foceiControl(print = 0))
print(fit)
#>   Population Parameters ($parFixed or $parFixedDf):
#>           Est.      SE  %RSE Back-transformed(95%CI) BSV(CV%) Shrink(SD)%
#> tka     ...      ...    ...
#> add.sd  0.048  0.0110  22.9     0.048 (0.026, 0.070)
```

## Accessors

| Object | What It Holds |
|--------|----------------|
| `fit$parFixedDf` / `fit$parFixed` | `Estimate`, `SE`, `%RSE`, `Back-transformed`, `CI Lower`, `CI Upper`, `BSV(CV%)`, `Shrink(SD)%` |
| `fit$cov` | Full covariance matrix: thetas (structural, covariate, residual) **and** Omega rows |
| `fit$covMethod` | Covariance method actually installed, e.g. `"r,s (full)"` |
| `fit$objDf` | `OBJF`, `AIC`, `BIC`, `Log-likelihood`, `` `Condition#(Cov)` ``, `` `Condition#(Cor)` `` |
| `fit$covRS`, `fit$covR` | The R and S matrices when a sandwich covariance was computed |
| `fit$cor` | Fixed-parameter correlation matrix |

Omega rows in `fit$cov` are named explicitly: `om.<eta>` for the variance of `<eta>` (e.g., `om.eta.cl`), and `cov.<eta1>.<eta2>` for off-diagonal covariances (e.g., `cov.eta.v.eta.cl`).

## Omega (BSV) Standard Errors and `%RSE`

`fit$parFixedDf` displays random effects as `BSV(CV%)` and `Shrink(SD)%` without an Omega `%RSE` column. The Omega `SE`s in `fit$cov` are on the **variance / covariance scale**, so `%RSE = 100 * SE / |estimate|`.

Always align by name (never assume positional order matches `diag(fit$omega)`), or source the bundled helper `scripts/extract_omega_rse.R` (which also handles off-diagonal `cov.<eta1>.<eta2>` terms and `NA` values):

```r
source("scripts/extract_omega_rse.R")
extract_omega_rse(fit)
#>   Parameter    Scale Estimate     SE  %RSE
#> 1 om.eta.ka Variance   0.0891 0.0312 35.02
#> 2 om.eta.cl Variance   0.0845 0.0274 32.43
#> 3  om.eta.v Variance   0.0562 0.0198 35.23
```

Inline equivalent for diagonal Omega terms only:

```r
se        <- sqrt(diag(fit$cov))
om_keys   <- grep("^om\\.", names(se), value = TRUE)
eta_names <- sub("^om\\.", "", om_keys)
omega_var <- diag(fit$omega)[eta_names]
rse       <- 100 * se[om_keys] / abs(omega_var)
```

`fit$shrink` provides `var shrinkage (%)` and `sd shrinkage (%)` per eta.

## Not Covered

The covariance step does **not** report a standard error for:
- `fix()`ed parameters,
- inter-occasion variability (IOV) parameters,
- mixture-probability parameters (on the mlogit scale).

An `NA` `SE` on these is expected, not a failure.

## Any Covariance on Any Estimator

`covMethod` is decoupled from the estimation method. `"sa"` (SAEM Louis stochastic-approximation FIM) and `"imp"` (importance-sampling Monte Carlo observed information) can be computed post-fit on **any** mixed-effects fit without refitting:

```r
setCov(fit, "sa")     # SAEM Louis FIM on a focei fit
setCov(fit, "imp")    # importance-sampling covariance
setCov(fit, "r,s")    # restore R + S sandwich
```

`setCov()` reuses previously computed components at the same estimates and settings. On an `saem` fit, `setCov(fit, "sa")` continues the fit's MCMC chains (`saControl(warmStart = FALSE)` forces a cold start).

## Controlling the Covariance Step

Useful `foceiControl()` / `rsControl()` arguments:

| Argument | Default | Meaning |
|----------|---------|---------|
| `covMethod` | `"r,s"` for FOCEi | Covariance method (`"r,s"`, `"r"`, `"s"`, `"analytic"`, `"sa"`, `"imp"`, ...) |
| `covFull` | `TRUE` | One finite-difference pass computes full theta + residual + Omega covariance. Set `FALSE` for theta-only. |
| `covFallback` | method-specific | Named list of fallback methods when a covariance is not usable |
| `covPrecursor` | `NULL` | Seed a full finite-difference covariance from `"fd"` or `"analytic"` |
| `covShortcut` | `FALSE` | Opt-in: predict full R from its diagonal + a precursor |

Notes:
- With `covFull = TRUE`, the covariance columns of `$scaleInfo` read `"Not Assessed"` because no separate theta-only step search runs.
- A residual variance crossing `sqrt(.Machine$double.eps)` is floored rather than replaced by 1.
- `nlminbControl(solveType = "hessian")` computes covariance via central differences of the analytic gradient (`covMethod = "nlminb"`, labelled `"r (nlminb)"`).
- Check `fit$runInfo` for fallback notes such as `"r,s" not usable (S not PD); installed "r"`.

For uncertainty simulations, draw `omega`/`sigma` from an inverse-Wishart distribution rather than from their normal-approximation SEs; the residual-error and Omega SEs are for reporting and diagnostics.
