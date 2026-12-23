---
name: nlmixr2
description: >-
  Write, fit, diagnose, and report nlmixr2 population PK/PD models in R:
  ini()/model() syntax, rxode2 ODEs, linCmt(), SAEM/FOCEi/nlme, 7.0 full
  covariance (SE/%RSE for fixed effects and Omega), nlmixr2save caching and
  archiving, model diagrams/equations, VPC/tidyvpc, 2x3 GOF plots, ETA and
  individual-fit diagnostics, and Quarto HTML reports. Only activate when
  explicitly invoked by the user (e.g., /nlmixr2 or explicitly requesting the
  nlmixr2 skill).
license: MIT
disable-model-invocation: true
compatibility: >-
  R (>= 4.4) with nlmixr2 (>= 7.0), nlmixr2est (>= 7.2), nlmixr2plot (>= 5.2),
  nlmixr2extra (>= 5.0), nlmixr2save (>= 0.2), rxode2 (>= 5.1), tidyvpc,
  ggplot2, patchwork, knitr, and Quarto CLI for HTML reporting.
---

# nlmixr2: model specification, fitting, diagnostics, and reporting

Scope: writing and fitting `nlmixr2` models in R, plus four on-demand references in `references/` and reusable scripts/templates in `scripts/` and `assets/`. Out of scope (defer to https://nlmixr2.org/): full BLQ/censoring likelihoods beyond `vpcCens()`, automated covariate search, and NONMEM-to-nlmixr2 conversion. If asked for something out of scope, share what you know and state that it is outside this skill.

Target versions: tested with `nlmixr2 7.0.1`, `nlmixr2est 7.2.1`, `nlmixr2plot 5.2.1`, `nlmixr2extra 5.0+`, `nlmixr2save 0.2.1`, and `rxode2 5.1.8` on R 4.5. `nlmixr2()` and `nlmixr()` are interchangeable aliases; prefer `nlmixr2()`.

## Bundled resources

Standard fitting and HTML reporting require only `SKILL.md` and `assets/report-template.qmd`. Read `references/` files **only when needed** for advanced options or alternative formats. Source or copy scripts and templates directly instead of retyping them:

| Path | When to use |
|------|-------------|
| `assets/report-template.qmd` | Single source of truth for the default 9-section Quarto HTML report. |
| `assets/example_pk.csv` | Synthetic NONMEM-format 1-cmt oral PK dataset (24 subjects, 100/300 mg, `WT`). |
| `scripts/extract_omega_rse.R` | `extract_omega_rse(fit)`: full Omega table (`Estimate`, `BSV(CV%)`, `SE`, `%RSE`, `Shrink(SD)%`). |
| `scripts/gof_plot.R` | `build_gof_plot()`: 2x3 equal-sized GOF figure with unified blue/orange palette. |
| `scripts/report_tables.R` | `summarize_dataset()`, `summarize_run()`, `extract_high_cor()`, `summarize_provenance()`, `update_run_log()`. |
| `scripts/diagnostic_plots.R` | `build_eta_dist_plot()`, `build_eta_cov_plot()`, `build_indiv_fits_plot()`. |
| `scripts/generate_example_data.R` | Reproducible base-R generator for `assets/example_pk.csv`. |
| `references/covariance.md` | On demand: `setCov("sa"/"imp")`, `foceiControl()`/`rsControl()` covariance tuning, accessors. |
| `references/nlmixr2save.md` | On demand: `saveFit()`/`loadFit()`/`nlmixr2saveShare()`, cache options, hash troubleshooting. |
| `references/vpc.md` | On demand: `vpcPlotTad()`, `vpcCens()`, full `vpcPlot()` argument table, `tidyvpc` edge cases. |
| `references/model-diagrams-equations.md` | On demand: `modelDiagram()` engines/`modelGraph()`, Word/PDF Pandoc fix-up, `nlmixr2rpt`. |

## Default workflow (fitting and reporting)

Apply all five defaults when running fits, simulations, or delivering analysis results unless the user overrides them. Skip caching, archiving, `Models/runXXX/` versioning, and `.qmd` reporting when the user only asks a syntax question or wants a short code snippet.

1. **Cache every fit and simulation with `:=` in `cache/`**:
   ```r
   library(nlmixr2save)
   options(nlmixr2save.dir = "cache")
   dir.create("cache", showWarnings = FALSE)

   # Keep DOSE whenever multiple dose cohorts exist for ETA and individual-fit diagnostics
   fit := nlmixr2(
     one.cmt, pk_data, est = "focei",
     control = foceiControl(print = 0),
     table = tableControl(keep = "DOSE")
   )

   # Capture `fit` in a closure for simulations (fit environments hash unstably across sessions)
   myVpcSim <- function(n, pred = TRUE) vpcSim(fit, n = n, pred = pred)
   saveFitRandom("myVpcSim")
   set.seed(1009)
   vpc_sim := myVpcSim(500, pred = TRUE)   # pred = TRUE required for pred_corr = TRUE
   ```
   `:=` must see the estimation or simulation call directly (never wrap it in `suppressMessages(...)`). Use `<-` only for cheap previews like `nlmixr2(model_fn)`. Invalidate `cache/vpc_sim.rds` if `fit` changes.

2. **Archive kept fits with `nlmixr2save`**: call `saveFit(fit)` for portable text/CSV `.zip` archives, `loadFit()` to restore a working fit, and `nlmixr2saveShare()` to strip subject data.

3. **Report full-covariance `SE` and `%RSE` for every parameter**: keep `covFull = TRUE` (default) so `fit$cov` covers structural thetas, residual-error SDs, and Omega. Report `fit$parFixedDf`, `extract_omega_rse(fit)`, and `extract_high_cor(fit, 0.7)`. Expected `NA` RSEs (`fix()`, IOV, mixture probability) are not failures — note them and continue.

4. **Render one Quarto `.qmd` to HTML**: start from `assets/report-template.qmd` (which implements all 9 default sections) and run `quarto render report.qmd --to html` (or `quarto::quarto_render("report.qmd")`).
   - YAML options: `format: html`, `echo: false`, `warning: false`, `message: false`; put setup/fitting/caching inside `#| include: false`.
   - Headings, figures, and tables only — no subjective interpretation, conclusions, or filler prose. Omit inapplicable subsections (e.g., no covariates) without filler text.
   - **GOF gotchas**: use `scripts/gof_plot.R` (`build_gof_plot()`, unified blue `#0072B2` / orange `#D55E00` palette by default, recommended export `10.8 x 7.6`; pass `group_col` only if grouping is explicitly requested). For SAEM or estimators without `CWRES`, run `fit <- addCwres(fit)` once. If building custom patchwork GOF panels, use `aspect.ratio = 1` + `coord_cartesian()`, never `coord_equal()` (which breaks equal column widths).
   - **VPC gotchas**: use `method = "tidyvpc"` (reuses `vpc_sim` for both VPC and `pred_corr = TRUE`). `tidyvpc` does not support `bins = "time"` — use `"jenks"` (default), `"ntile"`, `"equal"`, `"pretty"`, or numeric breakpoints.

5. **Version each model iteration under `Models/runXXX/` and log to `run_log.csv`**:
   - Place every model run in its own numbered folder (`Models/run001/`, `Models/run002/`, ...) with run-prefixed code and report files (`run001_model.R`, `run001_report.qmd`, `run001_report.html`) and an isolated `cache/` subfolder (`fit.zip`, `vpc_sim.rds`).
   - Never overwrite an earlier run's directory when iterating; create the next `Models/runXXX/` folder and either adapt the parent `.qmd`/`.R` script or load `loadFit("../run001/cache/fit")` for model piping.
   - Update the project-level `run_log.csv` via `update_run_log(fit, run_id = "run001", parent_run = NA, description = "Base 1-cmt oral PK", log_path = "../../run_log.csv")` (`scripts/report_tables.R`), which records `OBJF`, `dOBJF` vs `parent_run`, `AIC`, `BIC`, and `Condition#(Cov)` (upserting by `Run` on re-renders).

## Model anatomy

An `nlmixr2` model is a zero-argument R function with `ini({...})` (analogous to `$THETA`/`$OMEGA`/`$SIGMA`) and `model({...})` (`$PK`/`$PRED`/`$ERROR`):

```r
library(nlmixr2)
library(nlmixr2save)
options(nlmixr2save.dir = "cache")
dir.create("cache", showWarnings = FALSE)

pk_data <- read.csv("assets/example_pk.csv")

one.cmt <- function() {
  ini({
    tka <- log(1.1); label("log Ka (1/h)")
    tcl <- log(3.0); label("log CL (L/h)")
    tv  <- log(30);  label("log V (L)")
    covWtCl <- 0.75; label("WT power on CL")
    eta.ka ~ 0.1
    eta.cl ~ 0.1
    eta.v  ~ 0.1
    prop.sd <- 0.1;  label("Proportional error")
    add.sd  <- 0.05; label("Additive error (mg/L)")
  })
  model({
    ka <- exp(tka + eta.ka)
    cl <- exp(tcl + eta.cl + covWtCl * log(WT / 70))
    v  <- exp(tv  + eta.v)
    linCmt() ~ prop(prop.sd) + add(add.sd)
  })
}

fit := nlmixr2(
  one.cmt, pk_data, est = "focei",
  control = foceiControl(print = 0),
  table = tableControl(keep = "DOSE")
)
```

## `ini()` syntax

- Population parameters (thetas and residual SDs): use `<-` or `=` (never `~`).
  ```r
  tcl <- log(3.0); label("log CL (L/h)")
  tka <- log(c(0, 1.2, 50))     # c(lower, est, upper); c(lower, est) sets upper = Inf
  prop.sd <- c(0, 0.1, 1)       # bounds are honored by focei only (saem/nlme ignore bounds)
  ```
- Between-subject variability (etas): use `~` on the variance scale. Recognized prefixes/suffixes: `eta`, `ppv`, `psv`, `iiv`, `bsv`, `bpv`.
  ```r
  eta.ka ~ 0.1
  eta.cl + eta.v ~ c(0.1,
                     0.02, 0.1)  # lower-triangular row-major; no comments or labels inside
  ```
- Fixing parameters:
  - Inside `ini({...})`: `covWtCl <- fix(0.75)` or `eta.ka ~ fix(0.1)`.
  - Via model piping: `fit %>% ini(tka = fix)` or `fit %>% ini(tka = fix(0.5))`.
- Naming rules: case-sensitive (`CL` != `Cl`); never start names with `_`, `rx`, `rx_`, or `nlmixr`.

## `model()` syntax

Define individual parameters first, then dynamics (ODE or `linCmt()`), then residual error line(s).

### ODE vs `linCmt()`
```r
model({
  ka <- exp(tka + eta.ka); cl <- exp(tcl + eta.cl); v <- exp(tv + eta.v)
  d/dt(depot)  <- -ka * depot
  d/dt(center) <-  ka * depot - (cl / v) * center
  cp <- center / v
  cp ~ prop(prop.sd) + add(add.sd)
})
```
`linCmt()` auto-detects 1/2/3-compartment systems from parameter names: `ka` (absorption), `cl` + `v`/`vc` (or `kel` + `v`), `q`/`cld` + `vp`/`v2` (2-cmt), `q2` + `vp2`/`v3` (3-cmt), `tlag` (lag). Do not mix clearance (`cl`/`v`) and micro-constant (`k12`/`k21`) names.

### Dosing and initial-condition modifiers
Attach directly to compartment names inside `model()`:
```r
f(depot)     <- expit(tf)        # bioavailability
alag(depot)  <- exp(tlag)        # absorption lag time
dur(center)  <- exp(tdur)        # zero-order infusion duration (with RATE = -2)
rate(center) <- exp(trate)       # zero-order infusion rate (with RATE = -1)
effect(0)    <- kin / kout       # initial condition
```

### Error models and multiple endpoints (PK/PD)
```r
cp ~ add(add.sd)
cp ~ prop(prop.sd)
cp ~ prop(prop.sd) + add(add.sd)
cp ~ lnorm(lnorm.sd)             # lognormal residual error
```
For multi-endpoint or PK/PD models, add one `~` line per endpoint and match the dataset's `DVID` column to the endpoint name (e.g., `cp ~ prop(prop.sd) | cp` and `eff ~ add(eff.sd) | eff`).

### SAEM constraint and covariates
Any variable in `model()` absent from `ini()` must exist as a column in the dataset. SAEM requires additive mu-referencing inside `exp(...)`:
```r
cl <- exp(tcl + eta.cl + covWtCl * log(WT / 70))   # OK for SAEM and FOCEi
cl <- exp(tcl + eta.cl) * (WT / 70)^covWtCl        # FOCEi only (not valid for SAEM)
```

## Fitting with `nlmixr2()`

```r
fit := nlmixr2(one.cmt, pk_data, est = "focei",
               control = foceiControl(print = 0),
               table = tableControl(keep = "DOSE"))
fit := nlmixr2(one.cmt, pk_data, est = "saem",
               control = saemControl(n.burn = 250, n.em = 350, print = 0),
               table = tableControl(keep = "DOSE"))
fit := nlmixr2(one.cmt, pk_data, est = "nlme", control = nlmeControl(pnlsTol = 0.5))
fit := nlmixr2(prior_fit, est = "posthoc")           # individual EBEs only, no re-estimation
nlmixr2(one.cmt)                                     # cheap model-parser preview
```
- FOCEi: default for standard PK/PD; honors bounds; fastest analytic gradient with `linCmt()`.
- SAEM: complex models, many random effects, identifiability issues, or mixture models; requires additive mu-referencing.
- nlme: simple fallback for small models.

## NONMEM data format

| Column | Required | Meaning |
|--------|----------|---------|
| `ID`, `TIME`, `DV`, `AMT`, `EVID`, `CMT` | yes | Subject ID, monotonic time, observation, dose (`0` on obs), event (`0`=obs, `1`=dose, `2`=other, `3`=reset, `4`=reset+dose), compartment name or number (`1`/`"depot"`, `2`/`"central"` for oral `linCmt()`) |
| `MDV`, `DVID`, `RATE`, `ADDL`, `II`, `CENS` | optional | Missing DV (`1` on non-obs), endpoint ID (multi-endpoint), infusion rate (`-1`/`-2` for modeled rate/dur), additional doses, inter-dose interval, censoring |

## Model piping

Piped refits ending in `nlmixr2()` cache stably with `:=` because `nlmixr2save` hashes the resulting model specification and simplified dataset rather than the input fit environment:

```r
fit2 := fit %>% ini(covWtCl = fix(0.75)) %>% nlmixr2(est = "focei")
fit2 := fit %>% model(ka <- exp(tka)) %>% nlmixr2(est = "focei")            # drop eta.ka
fit2 := fit %>% model({ka <- exp(tka + bsv.ka)}) %>% ini(bsv.ka = 0.1) %>% nlmixr2(est = "focei")
fit2 := fit %>% model({cp ~ add(add.sd) + prop(prop.sd)}) %>% ini(prop.sd = 0.1) %>% nlmixr2(est = "focei")
```
Metadata-only edits (labels or reordering) do not run estimation, so plain assignment is fine: `fit %>% ini(tka <- label("Absorption rate"))`.

## Completion checklist and troubleshooting

Inspect `print(fit)` before declaring any fit complete:

1. Convergence: `fit$message` indicates successful minimization (FOCEi) or clean SAEM completion without non-convergence warnings.
2. Condition numbers: `` fit$objDf$`Condition#(Cov)` `` and `` fit$objDf$`Condition#(Cor)` `` are finite and `< 1000` (note: `fit$conditionNumber` does not exist).
3. Full standard errors and correlations: report fixed effects (`fit$parFixedDf`), full Omega table (`extract_omega_rse(fit)`), and high correlations (`extract_high_cor(fit, 0.7)`). Note any expected `NA` (`fix()`, IOV, mixture probability) and continue.
4. Shrinkage: `` Shrink(SD)% `` ideally `< 30%` for interpreted etas.
5. Run info: review `fit$runInfo` for warnings.

| Symptom | Likely cause / action |
|---------|-----------------------|
| `Condition#(Cov)` > 1000 or `S not PD` | Over-parameterized model, scale mismatch, or correlated etas; simplify IIV, fix poorly informed parameters, or try `setCov(fit, "imp")` / `setCov(fit, "sa")`. |
| `"ETAs reset to zero"` in `fit$runInfo` | Poor initial theta estimates; adjust starting values or run SAEM first, then pipe into FOCEi. |
| High shrinkage (`> 30%`) | Sparse sampling for that eta; drop the IIV term if data do not support it. |
| Missing `CWRES` in GOF | Estimator (e.g. SAEM) omitted CWRES; run `fit <- addCwres(fit)` once. |
| Labels missing in `Rscript` batch runs | Non-interactive R strips `# comment` labels; always use explicit `; label("...")`. |

If convergence or identifiability fails, stop and report the failure mode instead of declaring success.

## Upstream references

- Hub: https://nlmixr2.org/
- Packages: https://nlmixr2.github.io/nlmixr2/ · https://nlmixr2.github.io/nlmixr2est/ · https://nlmixr2.github.io/rxode2/ · https://nlmixr2.github.io/nlmixr2plot/ · https://nlmixr2.github.io/nlmixr2extra/ · https://nlmixr2.github.io/nlmixr2save/
