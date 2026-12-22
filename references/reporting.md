# Reporting (Default: Quarto `.qmd` -> HTML)

Default reporting format for `nlmixr2` results: **one Quarto document (`report.qmd`) rendered to HTML**, containing the model structure, full-covariance parameter estimates (fixed effects + Omega), and objective function — **no conclusions, no interpretation, no filler prose**.

Start by copying `assets/report-template.qmd`.

## Required Sections (and Nothing Else)

1. **Model structure**: `modelDiagram(fit, engine = "ggplot2", labels = TRUE)` + aligned LaTeX equations (`fit`).
2. **Parameter estimates**:
   - Fixed effects (including residual-error SDs): `knitr::kable(fit$parFixedDf, digits = 3)`.
   - Random effects (Omega full-covariance `SE` and `%RSE`): `knitr::kable(extract_omega_rse(fit), digits = 4, row.names = FALSE)` via `scripts/extract_omega_rse.R`.
3. **Objective function**: `fit$objDf` with `fit$covMethod` appended (`OBJF`, `AIC`, `BIC`, `Log-likelihood`, condition numbers, covariance method).
4. **Optional (only when explicitly requested)**:
   - `# GOF Diagnostics` using `scripts/gof_plot.R` (`references/gof.md`).
   - `# VPC` using `vpcPlot(fit, method = "tidyvpc")` (`references/vpc.md`).

If a section has nothing to report, omit it. Never fill sections with prose.

## Rules

- Format: `.qmd` with `format: html` (only render `.docx` / `.pdf` if explicitly requested; see `references/model-diagrams-equations.md`).
- Chunk options: `echo: false`, `warning: false`, `message: false`.
- Cache fits in a dedicated `cache/` folder (`options(nlmixr2save.dir = "cache")` + `:=`).
- **No prose paragraphs, no "the model fitted well", no recommendations, no discussion.** Headings, figures, and tables only.
- Do not add unrequested analyses.

## Template

The verified, ready-to-run template lives at `assets/report-template.qmd` (pre-wired to `assets/example_pk.csv` and `scripts/extract_omega_rse.R`). Copy and adapt it for each analysis.

## Rendering

```sh
quarto render report.qmd --to html
```

```r
quarto::quarto_render("report.qmd")
```

Verified with Quarto CLI 1.9+: produces `report.html` with embedded PNG diagram, MathJax equations, and `kable` tables.

## Notes

- Equations render natively in HTML via MathJax; the `align*` -> `aligned` / drop-`&` wrapper is **only** needed for Word (`.docx`) — see `references/model-diagrams-equations.md`.
- Tables default to `knitr::kable(..., digits = 3)`; use `flextable` or `gt` only if requested.
- Add interpretation or conclusions only when the user explicitly asks for them.
