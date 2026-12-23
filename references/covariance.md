# The nlmixr2 7.0 covariance step

Reference for reporting full-covariance standard errors and parameter correlations from an `nlmixr2` fit. Applies to `nlmixr2` 7.0+ (tested with `nlmixr2 7.0.1` / `nlmixr2est 7.2.1`).

## Default requirement

Keep `covFull = TRUE` (default; `covMethod` reads `"r,s (full)"`) so `fit$cov` covers structural thetas, covariate thetas, residual-error SDs, and Omega:

- Fixed effects (including residual-error SDs): `fit$parFixedDf` (`Estimate`, `SE`, `%RSE`, back-transformed estimate and 95% CI).
- Random effects (Omega variances and covariances): `scripts/extract_omega_rse.R` combines `fit$omega`, `BSV(CV%)`, `fit$cov` (`SE` / `%RSE`), and `fit$shrink` (`Shrink(SD)%`) into one table.
- Parameter correlations: `extract_high_cor(fit, threshold = 0.7)` in `scripts/report_tables.R` flags pairs with `|r| > 0.7` from `fit$cor`.

A missing RSE is not a failure. It is expected for `fix()`ed, IOV, and mixture-probability parameters (see [Not covered](#not-covered)). Report what is available and note anything missing.

## What changed in 7.0

Before 7.0, the default covariance step covered structural thetas only; residual-error SDs like `add.sd` had no `SE`, `%RSE`, or CI. From 7.0 onward, the full covariance step covers the theta + residual + Omega system:

```r
library(nlmixr2)
library(nlmixr2save)
options(nlmixr2save.dir = "cache")
dir.create("cache", showWarnings = FALSE)

fit := nlmixr2(one.cmt, pk_data, est = "focei",
               control = foceiControl(print = 0),
               table = tableControl(keep = "DOSE"))
print(fit)
```

## Accessors

| Object | What it holds |
|--------|----------------|
| `fit$parFixedDf` / `fit$parFixed` | `Estimate`, `SE`, `%RSE`, `Back-transformed`, `CI Lower`, `CI Upper`, `BSV(CV%)`, `Shrink(SD)%` |
| `fit$cov` | Full covariance matrix: thetas (structural, covariate, residual) and Omega rows |
| `fit$covMethod` | Covariance method installed, e.g. `"r,s (full)"` |
| `fit$objDf` | `OBJF`, `AIC`, `BIC`, `Log-likelihood`, `` `Condition#(Cov)` ``, `` `Condition#(Cor)` `` |
| `fit$covRS`, `fit$covR` | R and S matrices when a sandwich covariance was computed |
| `fit$cor` | Parameter correlation matrix (off-diagonals are correlations `r`; diagonals store parameter SDs, not `1`) |
| `fit$shrink` | Per-eta distribution stats including `var shrinkage (%)` and `sd shrinkage (%)` |

Omega rows in `fit$cov` are named explicitly: `om.<eta>` for the variance of `<eta>` (e.g., `om.eta.cl`), and `cov.<eta1>.<eta2>` for off-diagonal covariances (e.g., `cov.eta.v.eta.cl`).

## Full random-effects table (`scripts/extract_omega_rse.R`)

`fit$parFixedDf` shows `BSV(CV%)` and `Shrink(SD)%` without Omega `SE` or `%RSE`. Omega `SE` values in `fit$cov` are on the variance/covariance scale, so `%RSE = 100 * SE / |estimate|`. Always align by name rather than matrix position:

```r
source("scripts/extract_omega_rse.R")
extract_omega_rse(fit)
#>   Parameter    Scale Estimate BSV(CV%)     SE  %RSE Shrink(SD)%
#> 1 om.eta.ka Variance   0.0727    27.45 0.0246 33.80        5.38
#> 2 om.eta.cl Variance   0.0517    23.04 0.0128 24.78        0.13
#> 3  om.eta.v Variance   0.0815    29.13 0.0189 23.24        0.20
```

Off-diagonal `cov.<eta1>.<eta2>` rows are included automatically with `BSV(CV%)` and `Shrink(SD)%` set to `NA`.

## High parameter correlations (`fit$cor`)

In `nlmixr2` 7.0+, `fit$cor` includes both fixed effects and `om.*` terms, with parameter SDs on the diagonal. Scan the strict upper triangle (`i < j`) using `extract_high_cor()` in `scripts/report_tables.R`:

```r
source("scripts/report_tables.R")
extract_high_cor(fit, threshold = 0.7)
```

## Not covered

The covariance step does not report standard errors for:
- `fix()`ed parameters,
- inter-occasion variability (IOV) parameters,
- mixture-probability parameters (on the mlogit scale).

An `NA` `SE` on these is expected.

## Any covariance on any estimator

`covMethod` is decoupled from the estimation method. `"sa"` (SAEM Louis stochastic-approximation FIM) and `"imp"` (importance-sampling Monte Carlo observed information) can be computed post-fit on any mixed-effects fit without refitting:

```r
setCov(fit, "sa")     # SAEM Louis FIM on a focei fit
setCov(fit, "imp")    # importance-sampling covariance
setCov(fit, "r,s")    # restore R + S sandwich
```

`setCov()` reuses previously computed components at the same estimates and settings. On an `saem` fit, `setCov(fit, "sa")` continues the fit's MCMC chains (`saControl(warmStart = FALSE)` forces a cold start).

## Controlling the covariance step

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
