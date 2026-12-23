# nlmixr2 skill

An [Agent Skills](https://agentskills.io/) package for writing, fitting, diagnosing, and reporting `nlmixr2` population PK/PD models in R.

The skill sets `disable-model-invocation: true`, so agents only load it when you invoke it explicitly (for example, `/nlmixr2` or by asking for the `nlmixr2` skill). It is tested against `nlmixr2 7.0.1`, `nlmixr2est 7.2.1`, `nlmixr2plot 5.2.1`, `nlmixr2extra 5.0+`, `nlmixr2save 0.2.1`, and `rxode2 5.1.8` on R 4.5.

## What is included

Every fitting and reporting workflow follows four defaults:

1. Cache fits and simulations with `nlmixr2save` (`:=`) in a dedicated `cache/` folder.
2. Archive kept fits as readable text and CSV bundles using `saveFit()` and `loadFit()`.
3. Report full-covariance standard errors (`SE` and `%RSE`) for fixed effects, residual errors, and Omega variance/covariance terms.
4. Render one Quarto HTML report (`quarto render`) containing headings, figures, and tables only: dataset and run summary, model diagram and equations, parameter tables, high parameter correlations, objective function, 2x3 GOF plots (colored by dose when multiple doses exist), cached `tidyvpc` VPC/pcVPC, ETA diagnostics, individual fits, and software provenance.

## Repository layout

```text
.
├── SKILL.md                              # Main skill instructions and frontmatter
├── LICENSE                               # MIT License
├── README.md                             # Project documentation
├── scripts/
│   ├── generate_example_data.R           # Generates the synthetic 1-cmt oral PK dataset
│   ├── extract_omega_rse.R               # Full Omega table (Estimate, BSV CV%, SE, %RSE, Shrinkage)
│   ├── gof_plot.R                        # 2x3 equal-sized GOF plot builder with auto dose coloring
│   ├── report_tables.R                   # Dataset summary, run summary, |r| > 0.7 check, provenance
│   └── diagnostic_plots.R                # ETA distributions, ETA vs covariates/dose, individual fits
├── assets/
│   ├── example_pk.csv                    # Synthetic NONMEM-format PK dataset (24 subjects, 2 doses)
│   └── report-template.qmd               # Quarto HTML report template
└── references/
    ├── covariance.md                     # nlmixr2 7.0 full covariance step, Omega table, setCov()
    ├── gof.md                            # 2x3 GOF layout rules and multi-dose coloring
    ├── model-diagrams-equations.md       # modelDiagram(), knit_print(), Word/PDF/nlmixr2rpt
    ├── nlmixr2save.md                    # saveFit()/loadFit(), := caching, closure workaround
    ├── reporting.md                      # Default Quarto HTML report structure and rules
    └── vpc.md                            # vpcPlot()/vpcSim() with vpc and tidyvpc engines
```

## Installation

Install into your project with [`npx skills`](https://github.com/vercel-labs/skills):

```sh
npx skills add pharmacojelly/nlmixr2-skill
```

Or install globally across supported agents:

```sh
npx skills add pharmacojelly/nlmixr2-skill -g
```

To install manually, copy or symlink this repository into your agent's skills directory as `nlmixr2/`:

- Global (Antigravity / Codex / multi-agent): `~/.agents/skills/nlmixr2/`
- Global (Claude Code): `~/.claude/skills/nlmixr2/`
- Project-local: `<your-project>/.agents/skills/nlmixr2/`

## Requirements

- R (>= 4.4)
- R packages: `nlmixr2` (>= 7.0), `nlmixr2est` (>= 7.2), `nlmixr2plot` (>= 5.2), `nlmixr2extra` (>= 5.0), `nlmixr2save` (>= 0.2), `rxode2` (>= 5.1), `tidyvpc`, `ggplot2`, `patchwork`, `knitr`
- Quarto CLI for rendering `.qmd` reports to HTML

## Test the example

Regenerate the synthetic dataset (optional, since `assets/example_pk.csv` is already committed) and render the report template:

```sh
Rscript scripts/generate_example_data.R
quarto render assets/report-template.qmd --to html
```

## License

[MIT](LICENSE)
