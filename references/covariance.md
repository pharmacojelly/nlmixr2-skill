# Advanced Covariance Reference (`nlmixr2` 7.0+)

On-demand reference for covariance accessors, `setCov()`, and `foceiControl()`/`rsControl()` tuning. Default full-covariance reporting rules are in `SKILL.md`.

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

Omega rows in `fit$cov` are named `om.<eta>` (variance) and `cov.<eta1>.<eta2>` (off-diagonal covariance). Always align by name rather than matrix position; `%RSE = 100 * SE / |estimate|` on the variance/covariance scale. `scripts/extract_omega_rse.R` and `extract_high_cor()` (`scripts/report_tables.R`) handle this automatically.

## Post-fit covariance switching (`setCov()`)

`covMethod` is decoupled from estimation. Compute `"sa"` (SAEM Louis stochastic-approximation FIM) or `"imp"` (importance-sampling Monte Carlo observed information) on any fit without refitting:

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
| `covMethod` | `"r,s"` (FOCEi) | Covariance method (`"r,s"`, `"r"`, `"s"`, `"analytic"`, `"sa"`, `"imp"`, ...) |
| `covFull` | `TRUE` | One finite-difference pass computes full theta + residual + Omega covariance. Set `FALSE` for theta-only. |
| `covFallback` | method-specific | Named list of fallback methods when a covariance is not usable |
| `covPrecursor` | `NULL` | Seed a full finite-difference covariance from `"fd"` or `"analytic"` |
| `covShortcut` | `FALSE` | Opt-in: predict full R from its diagonal + a precursor |

## Edge cases

- Expected `NA` standard errors: `fix()`ed parameters, IOV parameters, and mixture-probability parameters (mlogit scale).
- With `covFull = TRUE`, covariance columns of `$scaleInfo` read `"Not Assessed"` (no separate theta-only step search).
- Residual variances crossing `sqrt(.Machine$double.eps)` are floored rather than replaced by 1.
- `nlminbControl(solveType = "hessian")` computes covariance via central differences of the analytic gradient (`covMethod = "nlminb"`, labelled `"r (nlminb)"`).
- Check `fit$runInfo` for fallback notes such as `"r,s" not usable (S not PD); installed "r"`.
- For uncertainty simulations, draw `omega`/`sigma` from an inverse-Wishart distribution rather than normal-approximation SEs; Omega/residual SEs are for reporting and diagnostics.
