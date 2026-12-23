# nlmixr2 Agent Skill

[![Validate Skill](https://github.com/pharmacojelly/nlmixr2-skill/actions/workflows/validate-skill.yml/badge.svg)](https://github.com/pharmacojelly/nlmixr2-skill/actions/workflows/validate-skill.yml)
[![E2E Report](https://github.com/pharmacojelly/nlmixr2-skill/actions/workflows/e2e-report.yml/badge.svg)](https://github.com/pharmacojelly/nlmixr2-skill/actions/workflows/e2e-report.yml)
[![Agent Skills](https://img.shields.io/badge/Agent_Skills-compatible-2563EB?style=flat-square)](https://agentskills.io/)
[![nlmixr2](https://img.shields.io/badge/nlmixr2-7.0%2B-0D9488?style=flat-square)](https://nlmixr2.org/)
[![R](https://img.shields.io/badge/R-%3E%3D%204.4-276DC3?style=flat-square)](https://www.r-project.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-64748B?style=flat-square)](LICENSE)

An [Agent Skills](https://agentskills.io/) package for population PK/PD modeling in R with `nlmixr2`. It guides coding agents through the complete pharmacometric workflow — model specification, estimation and convergence checks, caching and archiving, goodness-of-fit and VPC diagnostics, and single-file Quarto HTML reporting.

Built for the latest `nlmixr2` ecosystem (7.0+), it natively supports full-covariance standard errors and %RSE across fixed effects, residual errors, and Omega terms, post-fit covariance switching, dataset- and seed-aware caching via `nlmixr2save`, native `tidyvpc` integration, and automated compartment diagrams and LaTeX model equations.

## Coverage

| Task | What it covers | Packages |
|:-----|:---------------|:---------|
| **Model specification** | Author and modify compartment and ODE PK/PD models, dosing and absorption modifiers, residual error models, multi-endpoint data, covariates, and model piping | [`nlmixr2`](https://nlmixr2.github.io/nlmixr2/), [`rxode2`](https://nlmixr2.github.io/rxode2/) |
| **Estimation & covariance** | Fit models with FOCEi, SAEM, nlme, and posthoc EBEs; compute 7.0 full-covariance standard errors and %RSE across fixed effects, residual errors, and Omega terms; screen high parameter correlations and switch covariance methods post-fit | [`nlmixr2`](https://nlmixr2.github.io/nlmixr2/), [`nlmixr2est`](https://nlmixr2.github.io/nlmixr2est/) |
| **Caching & archiving** | Cache expensive fits and stochastic simulations with dataset- and seed-aware invalidation, organize iterations in per-run folders with a central run log, archive portable text and CSV bundles, and share fits without subject data | [`nlmixr2save`](https://nlmixr2.github.io/nlmixr2save/) |
| **Diagnostics & VPC** | Build equal-sized 2×3 goodness-of-fit grids, standard and prediction-corrected VPCs, time-after-dose and censored BLQ VPCs, ETA distributions, covariate diagnostics, and individual fits | [`nlmixr2plot`](https://nlmixr2.github.io/nlmixr2plot/), [`tidyvpc`](https://github.com/ronkeizer/tidyvpc), [`ggplot2`](https://ggplot2.tidyverse.org/), [`patchwork`](https://patchwork.data-imaginist.com/) |
| **Diagrams, equations & reporting** | Generate compartment diagrams and aligned LaTeX model equations directly from fitted models into single-file Quarto HTML reports, with optional Word, PDF, and presentation export | [`nlmixr2plot`](https://nlmixr2.github.io/nlmixr2plot/), [`nlmixr2extra`](https://nlmixr2.github.io/nlmixr2extra/), [`knitr`](https://yihui.org/knitr/), [Quarto](https://quarto.org/) |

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

## Output Showcase

Generated directly from the bundled synthetic 1-compartment oral PK example (`assets/example_pk.csv`, 24 subjects, 100 / 300 mg, `WT` covariate) via `assets/report-template.qmd`.

### Model Structure

<p align="center">
  <img src="docs/images/model_diagram.png" alt="One-Compartment Oral PK Model Diagram" width="520" />
</p>

### Objective Function

![Objective Function](docs/images/ofv.png)

### Goodness-of-Fit (2×3 Equal-Sized)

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

### Parameter Estimates

![Fixed Effects Parameter Estimates](docs/images/fixed_effects.png)

### Random Effects (Full Omega Covariance)

![Random Effects Full Omega Covariance](docs/images/random_effects.png)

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

## Maintenance & CI

This skill is under active development and continuously evolving to keep pace with the latest `nlmixr2` features and releases. Two GitHub Actions workflows run automatically to keep instructions, scripts, and templates reliable:

- **Validate Skill** (on every push and pull request): checks `SKILL.md` frontmatter and size, verifies all internal script, template, and asset paths, parses every R helper script, and confirms the example dataset generator runs cleanly.
- **E2E Report** (every Monday and whenever `scripts/` or `assets/` change): installs the latest CRAN releases of the `nlmixr2` modeling stack and Quarto CLI on a fresh runner, then renders `assets/report-template.qmd` end-to-end to catch upstream API changes early.

## License

[MIT](LICENSE)
