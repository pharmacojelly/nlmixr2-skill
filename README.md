# nlmixr2 Agent Skill

An [Agent Skills](https://agentskills.io/) skill for writing, fitting, diagnosing, and reporting **nlmixr2** population PK/PD (NLME) models in R.

## Highlights

- **Explicit-only activation**: configured with `disable-model-invocation: true` so the skill is only loaded when you explicitly invoke it (e.g., `/nlmixr2` or by requesting the `nlmixr2` skill).
- **nlmixr2 7.x ready**: verified against `nlmixr2 7.0.1`, `nlmixr2est 7.2.1`, `nlmixr2plot 5.2.0`, `nlmixr2extra 5.2.1`, `nlmixr2save 0.2.1`, and `rxode2 5.1.8` on R 4.5.
- **Reproducible defaults**:
  1. Cache fits and simulations with `nlmixr2save` (`:=`) in a dedicated `cache/` directory.
  2. Archive fits as portable text/CSV bundles (`saveFit()` / `loadFit()`).
  3. Compute and report full-covariance standard errors (`SE` / `%RSE`) for fixed effects, residual errors, **and** Omega variance/covariance terms.
  4. Render concise, prose-free Quarto HTML reports (`quarto render`).
- **Bundled helpers & synthetic test data**: includes reusable R scripts for Omega `%RSE` extraction and 2x3 equal-sized GOF plots, a ready-to-render Quarto report template, and a self-contained synthetic PK dataset (`assets/example_pk.csv`).

## Repository Layout

```text
.
├── SKILL.md                              # Main skill entry point (frontmatter + core syntax)
├── LICENSE                               # MIT License
├── README.md                             # Project documentation
├── scripts/
│   ├── generate_example_data.R           # Generates the synthetic 1-cmt oral PK dataset
│   ├── extract_omega_rse.R               # Name-aligned Omega variance/covariance SE & %RSE helper
│   └── gof_plot.R                        # Reusable 2x3 equal-sized GOF diagnostic plot builder
├── assets/
│   ├── example_pk.csv                    # Synthetic NONMEM-format PK dataset (24 subjects, 2 doses)
│   └── report-template.qmd               # Verified Quarto HTML report template
└── references/
    ├── covariance.md                     # nlmixr2 7.0 full covariance step & setCov()
    ├── gof.md                            # GOF layout rules & usage for scripts/gof_plot.R
    ├── model-diagrams-equations.md       # modelDiagram(), knit_print(), Word/PDF/nlmixr2rpt
    ├── nlmixr2save.md                    # saveFit()/loadFit(), := caching, closure workaround
    ├── reporting.md                      # Default Quarto HTML reporting rules
    └── vpc.md                            # vpcPlot()/vpcSim() with vpc and tidyvpc engines
```

## Installation

### Recommended (via `skills` CLI)

Install into your project with [`npx skills`](https://github.com/vercel-labs/skills):

```sh
npx skills add pharmacojelly/nlmixr2-skill
```

Install globally across supported agents:

```sh
npx skills add pharmacojelly/nlmixr2-skill -g
```

### Manual Installation

Copy or symlink this repository into your agent's skills directory as `nlmixr2/`:

- **Global (Antigravity / Codex / multi-agent)**: `~/.agents/skills/nlmixr2/`
- **Global (Claude Code)**: `~/.claude/skills/nlmixr2/`
- **Project-local**: `<your-project>/.agents/skills/nlmixr2/`

Because `disable-model-invocation: true` is set, invoke it explicitly when needed (for example, `/nlmixr2` or *"use the nlmixr2 skill to fit a 1-compartment model to my PK dataset"*).

## Requirements

- **R** (>= 4.4)
- **R packages**: `nlmixr2` (>= 7.0), `nlmixr2est` (>= 7.2), `nlmixr2plot` (>= 5.2), `nlmixr2extra` (>= 5.2), `nlmixr2save` (>= 0.2), `rxode2` (>= 5.1), `ggplot2`, `patchwork`, `knitr`
- **Quarto CLI** (for rendering `.qmd` reports to HTML)

## Quick Smoke Test

Regenerate the synthetic dataset (optional — `assets/example_pk.csv` is already included) and render the example report:

```sh
Rscript scripts/generate_example_data.R
quarto render assets/report-template.qmd --to html
```

## License

[MIT](LICENSE)
