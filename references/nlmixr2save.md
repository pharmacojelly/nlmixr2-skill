# Archiving, Sharing, and Cache Internals (`nlmixr2save`)

On-demand reference for `saveFit()`/`loadFit()`, `nlmixr2saveShare()`, cache options, and hash stability. Default `:=` caching rules are in `SKILL.md`.

## Text Archives: `saveFit()` / `loadFit()`

`saveFit()` decomposes a fit into readable R source (`fit.R`, `fit-ui.R`, `fit-foceiModel.R`, ...) and `.csv` tables (estimates, OFV, fit table, data) bundled into one `.zip`:

```r
saveFit(fit, "fit_archive")          # writes fit_archive.zip
fit2 <- loadFit("fit_archive")       # rebuilds a working fit (plots, VPCs, piping all work)
```

Archives record `nlmixr2est` and `rxode2` versions; loading under different versions warns that an exact rerun may differ.

## Sharing Without Subject Data

`nlmixr2saveShare()` writes a stripped copy alongside an existing archive without modifying the original:

```r
nlmixr2saveShare("fit_archive")                 # fit_archive-noData.zip (drops raw data; keeps diagnostics)
nlmixr2saveShare("fit_archive", noFit = TRUE)   # fit_archive-noData-noFit.zip (also drops per-obs table)
```

## Dataset- and Seed-Aware Caching

- **Data hashing**: covers only estimation-relevant columns (standard NONMEM columns, model covariates, `table$keep`). Adding an unrelated column reuses the cache and updates `fit$origData`; changing `DV`, `TIME`, dosing, a covariate, or a `table$keep` column invalidates the cache.
- **Stochastic calls**: `:=` stores starting/ending RNG state for `rxSolve`, `simulate`, `sim`, `mrgsim`, `predict`, `vpcSim`, and any custom wrapper registered via `saveFitRandom("fnName")`.
- Note on `rxSolve(..., nStud = 10)`: `nStud` sets the number of virtual studies used to propagate parameter uncertainty from `fit$thetaMat` (default `nStud = 1` uses point estimates only).

## Why `rxSolve(fit, ...)` Misses Cache

`:=` hashes the call's arguments. Because `fit` carries an internal `.foceiEnv`, `base::serialize(fit, NULL)` produces a different digest in every fresh R session (unlike `nlmixr2()`, which uses a dedicated model-MD5 + simplified-data hash):

| Hash Target | Run 1 | Run 2 | Stable? |
|-------------|-------|-------|---------|
| `sha1(stableLst(fit))` (column-wise) | `49d9a040...` | `49d9a040...` | yes |
| `sha1(serialize(fit, NULL))` | `bff7aa2f...` | `3e27b7a6...` | **no** |
| `sha1(stableLst(list(fit, nStud = 5)))` | `9d215e29...` | `5c73a456...` | **no** |
| `sha1(stableLst(list(nStud = 5)))` | `5ad8f0e0...` | `5ad8f0e0...` | yes |

Keep `fit` out of the cached call's arguments via a registered closure (shown in `SKILL.md`), and invalidate the `.rds` cache (`unlink("cache/sim.rds")` or `nlmixr2saveInvalidate()`) whenever `fit` changes.

## Options

| Option | Default | Effect |
|--------|---------|--------|
| `nlmixr2save.dir` | `"."` | Cache directory — **always set `"cache"`** in projects |
| `nlmixr2save.prefix` | `""` | Filename prefix (e.g., per report) |
| `nlmixr2save.check` | `TRUE` | `FALSE` trusts existing cache files without re-hashing |
| `nlmixr2save.data` | `TRUE` | `FALSE` omits original subject data from saved fits |
| `nlmixr2save.checkVersion` | `TRUE` | Warns if cache was built under different package versions |

> **Warning**: `nlmixr2saveInvalidate()` deletes every file in `nlmixr2save.dir` matching `nlmixr2save.prefix`. Always set `options(nlmixr2save.dir = "cache")` so it never touches project files in `"."`.

## Upstream

- https://nlmixr2.github.io/nlmixr2save/ (vignettes: `uses`, `sharing-fits`, `version-tracking`, `register-simulation-functions`)
