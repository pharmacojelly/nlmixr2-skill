---
name: nlmixr2
description: >-
  Write, fit, diagnose, and report nlmixr2 population PK/PD models in R —
  ini()/model() syntax, rxode2 ODEs, linCmt(), SAEM/FOCEi/nlme, 7.0 full
  covariance (SE/%RSE for fixed effects and Omega), nlmixr2save caching and
  archiving, model diagrams/equations, VPC/tidyvpc, 2x3 GOF plots, and
  Quarto HTML reports. Only activate when explicitly invoked by the user
  (e.g., /nlmixr2 or explicitly requesting the nlmixr2 skill).
license: MIT
disable-model-invocation: true
compatibility: >-
  R (>= 4.4) with nlmixr2 (>= 7.0), nlmixr2est (>= 7.2), nlmixr2plot (>= 5.2),
  nlmixr2extra (>= 5.2), nlmixr2save (>= 0.2), rxode2 (>= 5.1), and Quarto CLI
  for HTML reporting.
---

# nlmixr2 — Model Specification, Fitting, Diagnostics, and Reporting

Scope: writing and fitting `nlmixr2` models in R, plus six companion topics in `references/` and reusable helpers in `scripts/` and `assets/`. Out of scope (defer to https://nlmixr2.org/): full BLQ/censoring likelihoods beyond `vpcCens()`, automated covariate search, and NONMEM-to-nlmixr2 conversion. If asked for something out of scope, provide what you know and state that it is outside this skill.

Target versions: verified with `nlmixr2 7.0.1`, `nlmixr2est 7.2.1`, `nlmixr2plot 5.2.0`, `nlmixr2extra 5.2.1`, `nlmixr2save 0.2.1`, and `rxode2 5.1.8` on R 4.5. `nlmixr2()` and `nlmixr()` are interchangeable aliases; this skill prefers `nlmixr2()`.

## Bundled Resources

Read only the reference file needed for the current subtask; source or copy scripts/templates directly instead of retyping them:

| Path | Purpose |
|------|---------|
| `references/covariance.md` | 7.0 full covariance step, `$parFixedDf`, `$cov`, `covMethod`, `setCov()`, Omega `%RSE`. |
| `references/nlmixr2save.md` | `saveFit()`/`loadFit()`, `:=` caching, `nlmixr2saveShare()`, closure workaround for `rxSolve(fit)`. |
| `references/model-diagrams-equations.md` | `modelDiagram()`/`modelGraph()`, `knit_print()` LaTeX equations, Word/PDF/nlmixr2rpt recipes. |
| `references/vpc.md` | `vpcPlot()`/`vpcSim()`, `vpc` vs `tidyvpc` engines, `vpcPlotTad`, `vpcCens`, simulation caching. |
| `references/gof.md` | Layout conventions and usage for 2x3 equal-sized GOF plots. |
| `references/reporting.md` | Default Quarto `.qmd` -> HTML reporting rules and render commands. |
| `scripts/extract_omega_rse.R` | `extract_omega_rse(fit)`: name-aligned Omega variance & covariance `SE`/`%RSE` table. |
| `scripts/gof_plot.R` | `build_gof_plot()`: reusable 2x3 equal-sized `ggplot2` + `patchwork` GOF figure. |
| `scripts/generate_example_data.R` | Reproducible base-R generator for `assets/example_pk.csv`. |
| `assets/example_pk.csv` | Synthetic NONMEM-format 1-cmt oral PK dataset (24 subjects, 100/300 mg, `WT` covariate). |
| `assets/report-template.qmd` | Ready-to-render Quarto HTML report template following all four defaults. |

## Mandatory Defaults (Fitting & Reporting Workflows)

Apply all four defaults whenever running model fits, simulations, or delivering analysis results (unless the user explicitly overrides them). Skip archiving and `.qmd` report generation when the user only asks a syntax question or requests a short standalone code snippet.

1. **Cache every fit and simulation with `:=` in a dedicated `cache/` folder.**
   ```r
   library(nlmixr2save)
   options(nlmixr2save.dir = "cache")
   dir.create("cache", showWarnings = FALSE)

   fit := nlmixr2(one.cmt, pk_data, est = "focei", control = foceiControl(print = 0))

   # Keep `fit` out of cached simulation arguments (fit environments hash unstably)
   mySim <- function(nStud) rxSolve(fit, nStud = nStud)
   saveFitRandom("mySim")
   sim := mySim(10)
   ```
   `:=` must see the estimation/simulation call directly (never wrap it in `suppressMessages(...)`). Use `<-` only for cheap non-estimation previews like `nlmixr2(model_fn)`. See `references/nlmixr2save.md`.

2. **Archive kept fits with `nlmixr2save`.** Use `saveFit(fit)` to persist portable text/CSV `.zip` archives, `loadFit()` to restore a working fit, and `nlmixr2saveShare()` to share without subject data.

3. **Compute and report full-covariance `SE` and `%RSE` for every parameter.** Keep `covFull = TRUE` (default) so `fit$cov` covers structural thetas, residual-error SDs, and Omega. Read fixed-effect `SE`/`%RSE` from `fit$parFixedDf` and Omega variance/covariance `SE`/`%RSE` via `scripts/extract_omega_rse.R`. A missing RSE is expected for `fix()`ed, IOV, and mixture-probability parameters — note it and continue. See `references/covariance.md`.

4. **Report via one Quarto `.qmd` rendered to HTML.** Start from `assets/report-template.qmd` and render with `quarto render report.qmd --to html` (or `quarto::quarto_render("report.qmd")`). Include only headings, figures, and tables (model structure, fixed effects, Omega `%RSE`, objective function + `covMethod`) — no filler prose or unsolicited interpretation. See `references/reporting.md`.

## Model Anatomy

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

fit := nlmixr2(one.cmt, pk_data, est = "focei", control = foceiControl(print = 0))
```

## `ini()` Syntax

- **Population parameters (thetas & residual SDs)**: use `<-` or `=` (never `~`).
  ```r
  tcl <- log(3.0); label("log CL (L/h)")
  tka <- log(c(0, 1.2, 50))     # c(lower, est, upper); c(lower, est) -> upper = Inf
  prop.sd <- c(0, 0.1, 1)       # bounds honored by focei only (saem/nlme ignore bounds)
  ```
- **Between-subject variability (etas)**: use `~` on the variance scale. Recognized prefixes/suffixes: `eta`, `ppv`, `psv`, `iiv`, `bsv`, `bpv`.
  ```r
  eta.ka ~ 0.1
  eta.cl + eta.v ~ c(0.1,
                     0.02, 0.1)  # lower-triangular row-major; no comments or labels inside
  ```
- **Fixing parameters**:
  - Inside `ini({...})`: `covWtCl <- fix(0.75)` or `eta.ka ~ fix(0.1)`.
  - Via model piping: `fit %>% ini(tka = fix)` or `fit %>% ini(tka = fix(0.5))`.
- **Naming rules**: case-sensitive (`CL` != `Cl`); never start names with `_`, `rx`, `rx_`, or `nlmixr`.

## `model()` Syntax

Define individual parameters first, then dynamics (ODE or `linCmt()`), then residual error line(s).

### ODE vs `linCmt()`
```r
# Explicit ODE form
model({
  ka <- exp(tka + eta.ka); cl <- exp(tcl + eta.cl); v <- exp(tv + eta.v)
  d/dt(depot)  <- -ka * depot
  d/dt(center) <-  ka * depot - (cl / v) * center
  cp <- center / v
  cp ~ prop(prop.sd) + add(add.sd)
})
```
`linCmt()` auto-detects 1/2/3-compartment systems from parameter names: `ka` (absorption), `cl` + `v`/`vc` (or `kel` + `v`), `q`/`cld` + `vp`/`v2` (2-cmt), `q2` + `vp2`/`v3` (3-cmt), `tlag` (lag). Do not mix clearance (`cl`/`v`) and micro-constant (`k12`/`k21`) names.

### Dosing & Initial-Condition Modifiers
Attach directly to compartment names inside `model()`:
```r
f(depot)    <- expit(tf)         # bioavailability
alag(depot) <- exp(tlag)         # absorption lag time
dur(center) <- exp(tdur)         # zero-order infusion duration (with RATE = -2)
rate(center) <- exp(trate)       # zero-order infusion rate (with RATE = -1)
effect(0)   <- kin / kout        # initial condition
```

### Error Models & Multiple Endpoints (PK/PD)
```r
cp ~ add(add.sd)
cp ~ prop(prop.sd)
cp ~ prop(prop.sd) + add(add.sd)
cp ~ lnorm(lnorm.sd)             # lognormal residual error
```
For multi-endpoint / PK-PD models, add one `~` line per endpoint and match the `DVID` column in the dataset to the endpoint name (e.g., `cp ~ prop(prop.sd) | cp` and `eff ~ add(eff.sd) | eff`).

### SAEM Constraint & Covariates
Any variable in `model()` absent from `ini()` must exist as a column in the dataset.
- **SAEM requires additive mu-referencing** inside `exp(...)`:
  ```r
  cl <- exp(tcl + eta.cl + covWtCl * log(WT / 70))   # OK for SAEM and FOCEi
  cl <- exp(tcl + eta.cl) * (WT / 70)^covWtCl        # FOCEi only (NOT OK for SAEM)
  ```

## Fitting with `nlmixr2()`

```r
fit := nlmixr2(one.cmt, pk_data, est = "focei", control = foceiControl(print = 0))
fit := nlmixr2(one.cmt, pk_data, est = "saem",
               control = saemControl(n.burn = 250, n.em = 350, print = 0))
fit := nlmixr2(one.cmt, pk_data, est = "nlme", control = nlmeControl(pnlsTol = 0.5))
fit := nlmixr2(prior_fit, est = "posthoc")           # individual EBEs only, no re-estimation
nlmixr2(one.cmt)                                     # cheap model-parser preview (no `:=` needed)
```
- **FOCEi**: default for standard PK/PD; honors bounds; fastest analytic gradient with `linCmt()`.
- **SAEM**: complex models, many random effects, identifiability issues, mixture models; requires additive mu-referencing.
- **nlme**: simple fallback / smoke-testing.

## NONMEM Data Format

| Column | Required | Meaning |
|--------|----------|---------|
| `ID`, `TIME`, `DV`, `AMT`, `EVID`, `CMT` | yes | Subject ID, monotonic time, observation, dose (`0` on obs), event (`0`=obs, `1`=dose, `2`=other, `3`=reset, `4`=reset+dose), compartment name or number (`1`/`"depot"`, `2`/`"central"` for oral `linCmt()`) |
| `MDV`, `DVID`, `RATE`, `ADDL`, `II`, `CENS` | optional | Missing DV (`1` on non-obs), endpoint ID (multi-endpoint), infusion rate (`-1`/`-2` for modeled rate/dur), additional doses, inter-dose interval, censoring |

## Model Piping

Piped refits ending in `nlmixr2()` cache stably with `:=` because `nlmixr2save` hashes the resulting model specification and simplified dataset rather than the input fit environment:

```r
fit2 := fit %>% ini(covWtCl = fix(0.75)) %>% nlmixr2(est = "focei")
fit2 := fit %>% model(ka <- exp(tka)) %>% nlmixr2(est = "focei")            # drop eta.ka
fit2 := fit %>% model({ka <- exp(tka + bsv.ka)}) %>% ini(bsv.ka = 0.1) %>% nlmixr2(est = "focei")
fit2 := fit %>% model({cp ~ add(add.sd) + prop(prop.sd)}) %>% ini(prop.sd = 0.1) %>% nlmixr2(est = "focei")
```
Metadata-only edits (labels/reordering) do not run estimation, so plain assignment is fine: `fit %>% ini(tka <- label("Absorption rate"))`.

## Companion Workflows (Quick Pointers)

- **Caching & archiving** (`references/nlmixr2save.md`): `options(nlmixr2save.dir = "cache")`, `:=`, `saveFit()`, `loadFit()`, `nlmixr2saveShare()`, closure wrapper for `rxSolve(fit)` / `vpcSim(fit)`.
- **Covariance & Omega RSE** (`references/covariance.md`, `scripts/extract_omega_rse.R`): `fit$parFixedDf`, `extract_omega_rse(fit)`, `setCov(fit, "sa" | "imp" | "r,s")`.
- **Diagrams & equations** (`references/model-diagrams-equations.md`): `modelDiagram(fit, engine = "ggplot2", labels = TRUE)`, `modelGraph(fit)`, `knit_print()` in Quarto/R Markdown, `modelEquations()` fix-up for `.docx`.
- **Default reporting** (`references/reporting.md`, `assets/report-template.qmd`): single Quarto `.qmd` -> HTML via `quarto render report.qmd --to html`, zero filler prose.
- **VPCs** (`references/vpc.md`): `vpcPlot(fit, method = "tidyvpc")`, `pred_corr = TRUE`, `vpcPlotTad()`, `vpcCens()`, cache `vpcSim()` via closure + `saveFitRandom()`.
- **GOF plots** (`references/gof.md`, `scripts/gof_plot.R`): source `scripts/gof_plot.R` and call `build_gof_plot(fit, title_txt = "<Model> — GOF")` (run `fit <- addCwres(fit)` first for SAEM).

## Completion Checklist & Troubleshooting

Inspect `print(fit)` before declaring any fit complete:

1. **Convergence**: `fit$message` indicates successful minimization (FOCEi) or clean SAEM completion without non-convergence warnings.
2. **Condition numbers**: `` fit$objDf$`Condition#(Cov)` `` and `` fit$objDf$`Condition#(Cor)` `` are finite and `< 1000` (note: `fit$conditionNumber` does not exist).
3. **Full standard errors**: report `SE`/`%RSE` from `fit$parFixedDf` **and** `extract_omega_rse(fit)`. Note any expected `NA` (`fix()`, IOV, mixture probability) and continue.
4. **Shrinkage**: `` fit$parFixedDf$`Shrink(SD)%` `` ideally `< 30%` for interpreted etas.
5. **Run info**: review `fit$runInfo` for warnings.

| Symptom | Likely Cause / Action |
|---------|-----------------------|
| `Condition#(Cov)` > 1000 or `S not PD` | Over-parameterized model or correlated etas; simplify IIV, fix poorly informed parameters, or try `setCov(fit, "imp")` / `setCov(fit, "sa")`. |
| `"ETAs reset to zero"` in `fit$runInfo` | Poor initial theta estimates; re-estimate rough starting values or run SAEM first, then pipe into FOCEi. |
| High shrinkage (`> 30%`) | Sparse sampling for that eta; remove the IIV term if not supported by data. |
| Missing `CWRES` in GOF | Estimator (e.g. SAEM) omitted CWRES; run `fit <- addCwres(fit)` once. |
| Labels missing in `Rscript` batch runs | Non-interactive R strips `# comment` labels; always use explicit `; label("...")`. |

If convergence or identifiability fails, stop and report the failure mode — do not declare success.

## Upstream References

- Hub: https://nlmixr2.org/
- Packages: https://nlmixr2.github.io/nlmixr2/ · https://nlmixr2.github.io/nlmixr2est/ · https://nlmixr2.github.io/rxode2/ · https://nlmixr2.github.io/nlmixr2plot/ · https://nlmixr2.github.io/nlmixr2extra/ · https://nlmixr2.github.io/nlmixr2save/
