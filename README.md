# nlmixr2 Agent Skill

[![Validate Skill](https://github.com/pharmacojelly/nlmixr2-skill/actions/workflows/validate-skill.yml/badge.svg)](https://github.com/pharmacojelly/nlmixr2-skill/actions/workflows/validate-skill.yml)
[![Agent Skills](https://img.shields.io/badge/Agent_Skills-compatible-2563EB?style=flat-square)](https://agentskills.io/)
[![nlmixr2](https://img.shields.io/badge/nlmixr2-7.0%2B-0D9488?style=flat-square)](https://nlmixr2.org/)
[![R](https://img.shields.io/badge/R-%3E%3D%204.4-276DC3?style=flat-square)](https://www.r-project.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-64748B?style=flat-square)](LICENSE)

An [Agent Skills](https://agentskills.io/) package for writing, fitting, diagnosing, and reporting `nlmixr2` population PK/PD models in R — with `nlmixr2` 7.0 full-covariance `%RSE`, automatic `nlmixr2save` caching, publication-ready 2×3 GOF / `tidyvpc` / individual-fit diagnostics, and clean Quarto HTML reports.

## Coverage

| Module | Covered features |
|:-------|:-----------------|
| **Model Specification (`rxode2` / `nlmixr2`)** | `ini()`/`model()` syntax, `linCmt()` & ODE systems, dosing modifiers (`f()`, `alag()`, `dur()`, `rate()`), additive/proportional/combined/lognormal error, multi-endpoint PK/PD (`DVID`), SAEM mu-referencing, and model piping |
| **Estimation & 7.0 Full Covariance** | `FOCEi`, `SAEM`, `nlme`, and `posthoc` EBEs; `nlmixr2` 7.0 `covFull = TRUE` (`SE` / `%RSE` for fixed effects, residual SDs, and Omega variances/covariances), high-correlation checks (`\|r\| > 0.7`), and post-fit `setCov("sa" / "imp" / "r,s")` |
| **Caching & Archiving (`nlmixr2save`)** | Dataset- and seed-aware `:=` caching in `cache/`, stable closure wrappers for `rxSolve()`/`vpcSim()`, portable text/CSV `.zip` archives (`saveFit()`/`loadFit()`), and de-identified sharing (`nlmixr2saveShare()`) |
| **Diagnostics & VPC (`nlmixr2plot` / `tidyvpc`)** | Equal-sized 2×3 square GOF with automatic multi-dose coloring, cached `tidyvpc` VPC/pcVPC, TAD & censored BLQ VPCs (`vpcPlotTad()`, `vpcCens()`), ETA diagnostics, and representative + outlier individual fits |
| **Diagrams, Equations & Reporting** | Compartment diagrams (`modelDiagram()`/`modelGraph()`), aligned LaTeX equations (`knit_print()`), single-file Quarto HTML reports (`assets/report-template.qmd`), plus on-demand Word/PDF and `nlmixr2rpt` export |

## Installation

Install into your project with [`npx skills`](https://github.com/vercel-labs/skills):

```sh
npx skills add pharmacojelly/nlmixr2-skill
```

Or install globally across supported agents:

```sh
npx skills add pharmacojelly/nlmixr2-skill -g
```

<details>
<summary>Manual installation paths</summary>

Copy or symlink this repository into your agent's skills directory as `nlmixr2/`:

- **Global (Antigravity / Codex / multi-agent):** `~/.agents/skills/nlmixr2/`
- **Global (Claude Code):** `~/.claude/skills/nlmixr2/`
- **Project-local:** `<your-project>/.agents/skills/nlmixr2/`

</details>

## Usage

```text
Fit a 1-compartment oral PK model with WT on CL to pk_data.csv using FOCEi
and render the full Quarto HTML diagnostic report.
```

```text
Load my archived fit, compute importance-sampling covariance with setCov("imp"),
and generate a prediction-corrected tidyvpc plus 2x3 GOF colored by DOSE.
```

```text
How do I write a 2-compartment model with absorption lag and combined error in nlmixr2?
```

## Output Showcase

Generated directly from the bundled synthetic 1-compartment oral PK example (`assets/example_pk.csv`, 24 subjects, 100 / 300 mg, `WT` covariate) via `assets/report-template.qmd`.

### Objective Function & Run Summary

| Estimator | OBJF | AIC | BIC | Log-likelihood | Condition#(Cov) | Condition#(Cor) | CovMethod |
|:----------|-----:|----:|----:|---------------:|----------------:|----------------:|:----------|
| FOCEi | -252.811 | 162.171 | 192.548 | -72.085 | 6893.827 | 12.892 | `r,s (full)` |

### Parameter Estimates

**Fixed Effects** (`fit$parFixedDf`)

| Term | Parameter | Estimate | SE | %RSE | Back-transformed | 95% CI | BSV (CV%) | Shrink (SD)% |
|:-----|:----------|---------:|---:|-----:|-----------------:|-------:|----------:|-------------:|
| `tka` | log Ka (1/h) | 0.242 | 0.060 | 24.7 | 1.273 | [1.133, 1.431] | 27.5 | 5.4 |
| `tcl` | log CL (L/h) | 1.135 | 0.056 | 4.9 | 3.111 | [2.790, 3.469] | 23.0 | 0.1 |
| `tv` | log V (L) | 3.567 | 0.060 | 1.7 | 35.424 | [31.523, 39.807] | 29.1 | 0.2 |
| `covWtCl` | WT power on CL | 0.538 | 0.271 | 50.5 | 0.538 | [0.006, 1.069] | — | — |
| `prop.sd` | Proportional error | 0.089 | 0.005 | 5.4 | 0.089 | [0.079, 0.098] | — | — |
| `add.sd` | Additive error (mg/L) | 0.021 | 0.012 | 58.7 | 0.021 | [-0.003, 0.044] | — | — |

**Random Effects — Full Omega Covariance** (`extract_omega_rse(fit)`)

| Parameter | Scale | Estimate | BSV (CV%) | SE | %RSE | Shrink (SD)% |
|:----------|:------|---------:|----------:|---:|-----:|-------------:|
| `om.eta.ka` | Variance | 0.0727 | 27.45 | 0.0246 | 33.80 | 5.38 |
| `om.eta.cl` | Variance | 0.0517 | 23.04 | 0.0128 | 24.78 | 0.13 |
| `om.eta.v` | Variance | 0.0815 | 29.13 | 0.0189 | 23.24 | 0.20 |

### Goodness-of-Fit (2×3 Equal-Sized, Auto Multi-Dose Coloring)

![2x3 Goodness-of-Fit Diagnostics](docs/images/gof.png)

### Visual Predictive Checks & Individual Fits

<table>
  <tr>
    <td width="49%" valign="top">
      <img src="docs/images/vpc.png" alt="VPC and pcVPC (tidyvpc)" />
    </td>
    <td width="51%" valign="top">
      <img src="docs/images/indiv_fits.png" alt="Individual Fits (Representative Subjects and Outliers)" />
    </td>
  </tr>
</table>

## Requirements & Tested Versions

- **R:** `>= 4.4` (tested on `4.5.2`)
- **Quarto CLI:** required for rendering `.qmd` reports to HTML
- **Invocation:** configured with `disable-model-invocation: true` so it loads only on explicit invocation

| Package | Required | Tested |
|:--------|:---------|:-------|
| `nlmixr2` | `>= 7.0` | `7.0.1` |
| `nlmixr2est` | `>= 7.2` | `7.2.1` |
| `nlmixr2plot` | `>= 5.2` | `5.2.1` |
| `nlmixr2extra` | `>= 5.0` | `5.0+` |
| `nlmixr2save` | `>= 0.2` | `0.2.1` |
| `rxode2` | `>= 5.1` | `5.1.8` |
| `tidyvpc`, `ggplot2`, `patchwork`, `knitr` | latest CRAN | — |

## License

[MIT](LICENSE)
