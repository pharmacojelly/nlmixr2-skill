# Saving, Caching, and Sharing nlmixr2 Fits (`nlmixr2save`)

Reference for archiving expensive fits as readable text/CSV bundles and skipping redundant runs. Requires `nlmixr2save >= 0.2.0` (verified with `0.2.1`).

```r
install.packages("nlmixr2save")
```

## Project Default

Use `nlmixr2save` in every `nlmixr2` fitting and simulation workflow:
- Set a dedicated cache directory first: `options(nlmixr2save.dir = "cache"); dir.create("cache", showWarnings = FALSE)`.
- Attach `library(nlmixr2save)` and write every fit and simulation with `:=` instead of `<-`.
- Archive kept fits with `saveFit()`, restore with `loadFit()`, and strip subject data with `nlmixr2saveShare()`.

This solves two problems: `saveRDS()` breaks when R or `nlmixr2`/`rxode2` internals change, and re-rendering reports or scripts otherwise re-runs expensive estimations unnecessarily.

## Text Archives: `saveFit()` / `loadFit()`

`saveFit()` decomposes a fit into readable R source (`fit.R`, `fit-ui.R`, `fit-foceiModel.R`, ...) and `.csv` tables (estimates, OFV, fit table, data), plus a few small `.rds` metadata files, bundled into one `.zip`:

```r
library(nlmixr2)
library(nlmixr2save)
options(nlmixr2save.dir = "cache")
dir.create("cache", showWarnings = FALSE)

fit := nlmixr2(one.cmt, pk_data, est = "focei", control = foceiControl(print = 0))
saveFit(fit, "fit_archive")          # writes fit_archive.zip
fit2 <- loadFit("fit_archive")       # rebuilds a working fit in R
```

A loaded fit is a **working** fit, not a static snapshot — plots, VPCs, and model piping all work:

```r
plot(fit2)
vpcPlot(fit2, method = "tidyvpc")
fit3 := fit2 |> model(ka <- exp(tka)) |> nlmixr2(est = "focei")
```

The archive records the `nlmixr2est` and `rxode2` versions used; loading under different versions warns that an exact rerun may differ.

## Caching with `:=`

Change `<-` to `:=` (comparison below):

```r
fit <- nlmixr2(one.cmt, pk_data, est = "saem")   # always re-runs
fit := nlmixr2(one.cmt, pk_data, est = "saem")   # runs once, then loads from cache/
```

How it works:
1. Hashes the model, simplified data, and estimation/table options (plus starting RNG seed for random calls).
2. If a matching cache exists, loads it and (for stochastic calls) restores the ending RNG state.
3. Otherwise runs the call and saves the result (`.zip` for `nlmixr2` fits, `.rds` for general functions).

### Dataset-Aware Caching

The data hash covers only estimation-relevant columns (standard NONMEM columns, model covariates, and `table$keep` columns):
- Adding an irrelevant column (e.g., `notes`) reuses the cached fit and updates `fit$origData`.
- Changing `DV`, `TIME`, dosing, a covariate, or a `table$keep` column invalidates the cache and refits.

### Seed-Aware Restores for Stochastic Calls

For random functions (`rxSolve`, `simulate`, `sim`, `mrgsim`, `predict`, `vpcSim`), `:=` stores the starting and ending RNG state. Register custom stochastic wrappers with `saveFitRandom("mySim")`.

Note on `rxSolve(..., nStud = 10)`: `nStud` sets the number of **virtual studies** used to propagate **parameter (estimation) uncertainty** by drawing parameter sets from `fit$thetaMat` (using `fit$dfSub`/`fit$dfObs`); default `nStud = 1` simulates from point estimates only.

### Why `rxSolve(fit, ...)` Re-Runs, and the Closure Fix

`:=` builds its cache key by hashing the call's **arguments** (`list(fit, nStud = 10)`). Because a fit object carries an internal `.foceiEnv` environment, `base::serialize(fit, NULL)` produces a different digest in every fresh R session, causing `:=` to miss the cache and re-run.

Verified across two fresh R sessions on the same saved fit:

| Hash Target | Run 1 | Run 2 | Stable? |
|-------------|-------|-------|---------|
| `sha1(stableLst(fit))` (column-wise) | `49d9a040...` | `49d9a040...` | yes |
| `sha1(serialize(fit, NULL))` | `bff7aa2f...` | `3e27b7a6...` | **no** |
| `sha1(stableLst(list(fit, nStud = 5)))` | `9d215e29...` | `5c73a456...` | **no** |
| `sha1(stableLst(list(nStud = 5)))` | `5ad8f0e0...` | `5ad8f0e0...` | yes |

`fit := nlmixr2(...)` does **not** have this problem because estimation calls use a dedicated hash path (model MD5 + simplified data + control/table).

**Fix — keep `fit` out of the cached call's arguments** by capturing it in a closure and registering the wrapper:

```r
fit := nlmixr2(one.cmt, pk_data, est = "focei", control = foceiControl(print = 0))

mySim <- function(nStud) rxSolve(fit, nStud = nStud)
saveFitRandom("mySim")

set.seed(42)
sim := mySim(10)   # cache key = list(nStud = 10) -> loads from cache/sim.rds on next run
```

Trade-off: because `fit` is outside the cache key, invalidate `cache/sim.rds` (`unlink("cache/sim.rds")` or `nlmixr2saveInvalidate()`) whenever `fit` changes.

### Caveats

- `:=` must see the target call **directly**: `suppressMessages(nlmixr2(...))` evaluates the inner call before `:=` can inspect the cache.
- Cache filenames come from the LHS variable name (e.g., `fitS` -> `cache/fitS.zip`).

## Options

Configure via `options(...)`:

| Option | Default | Effect |
|--------|---------|--------|
| `nlmixr2save.dir` | `"."` | Cache directory — **always set `"cache"`** in projects |
| `nlmixr2save.prefix` | `""` | Filename prefix (e.g., per report) |
| `nlmixr2save.check` | `TRUE` | `FALSE` trusts existing cache files without re-hashing (useful when committed to VCS) |
| `nlmixr2save.data` | `TRUE` | `FALSE` omits original subject data from saved fits |
| `nlmixr2save.checkVersion` | `TRUE` | Warns if a cache was built under different package versions |

> **Warning**: `nlmixr2saveInvalidate()` deletes every file in `nlmixr2save.dir` matching `nlmixr2save.prefix`. Always set `options(nlmixr2save.dir = "cache")` (or a dedicated prefix) so it never touches project files in `"."`.

## Sharing a Fit Without Subject Data

`nlmixr2saveShare()` writes a stripped copy alongside an existing archive without modifying the original:

```r
nlmixr2saveShare("fit_archive")                 # fit_archive-noData.zip (drops raw data; keeps diagnostics)
nlmixr2saveShare("fit_archive", noFit = TRUE)   # fit_archive-noData-noFit.zip (also drops per-obs table)
```

## References

- https://nlmixr2.github.io/nlmixr2save/
- Vignettes: `uses`, `sharing-fits`, `version-tracking`, `register-simulation-functions`
