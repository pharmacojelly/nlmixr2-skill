# Model Diagrams and Equations (`nlmixr2plot`, `nlmixr2extra`, `nlmixr2rpt`)

Reference for generating compartment diagrams and LaTeX model equations directly from the `nlmixr2` model so documentation never drifts from fitted code.

- `modelDiagram()` / `modelGraph()` require **nlmixr2plot >= 5.2.0**.
- LaTeX equations (`knit_print()`) live in **nlmixr2extra**.
- **nlmixr2rpt >= 0.2.3** embeds both into its default Word/PowerPoint report.

```r
library(nlmixr2plot)
library(nlmixr2extra)
```

## Compartment Diagrams

Any model function, `rxode2` model, `rxode2` UI object, or fitted `nlmixr2` object can be diagrammed:

```r
two.cmt <- function() {
  ini({
    tka <- log(1.5); tcl <- log(3); tv <- log(20)
    tq  <- log(2);   tvp <- log(40); add.sd <- 0.2
  })
  model({
    ka <- exp(tka); cl <- exp(tcl); v <- exp(tv)
    q <- exp(tq);   vp <- exp(tvp)
    d/dt(depot)   <- -ka * depot
    d/dt(central) <- ka * depot - cl / v * central - q / v * central + q / vp * periph
    d/dt(periph)  <- q / v * central - q / vp * periph
    cp <- central / v
    cp ~ add(add.sd)
  })
}

modelDiagram(two.cmt, engine = "ggplot2")
modelDiagram(two.cmt, engine = "ggplot2", labels = TRUE)   # rate terms on arrows
plot(rxode2::rxode2(two.cmt), engine = "ggplot2")          # same diagram from rxUi
modelDiagram(fit)                                          # a fit keeps plot() for GOF
```

Layout follows pharmacometric conventions automatically: dosing compartment (heavy border) on top, peripheral compartments left, elimination downward, PD compartments right.

### Engines (`engine =`)

| Engine | Returns | Best For |
|--------|---------|----------|
| `"DiagrammeR"` | Interactive Graphviz widget | HTML reports and Quarto dashboards (default if installed) |
| `"ggplot2"` | `ggplot` object | Theming, `ggsave()`, `patchwork`; works in HTML, PDF, and Word |
| `"dot"` | Graphviz DOT source string | Manual layout edits with external Graphviz tools |

Set a session default with `options(nlmixr2plot.diagram.engine = "ggplot2")`.

### Inspecting the Parsed Graph

`modelGraph()` returns `$nodes` and `$edges`:

```r
g <- modelGraph(two.cmt)
plot(g, engine = "ggplot2")
modelDiagram(g, engine = "ggplot2")
```

Each `d/dt()` equation is split into signed additive terms and classified as:
- **transfer**: same term subtracted from one compartment and added to another (first-order, zero-order, enzyme-driven, TMDD binding/unbinding).
- **elimination**: remaining loss depending on the compartment's own amount or no compartment.
- **input**: remaining gain depending on no other compartment.
- **interaction**: term depending on another compartment without moving mass (effect compartments, stimulation/inhibition/modulation), drawn dashed/dotted.

Intermediate variables, `if/else`, `ifelse()`, `delay()`, `linCmt()` (via `rxode2::linToOde()`), transit compartments, turnover models, and TMDD are supported. Dosing properties (`lag()`/`alag()`, `f()`/`F()`, `rate()`, `dur()`) appear as annotations; initial conditions (`central(0) <- 0`) do not alter the diagram.

### Limitations

- A transfer scaled differently in the two equations (e.g., volume/stoichiometric conversion) is drawn as elimination + interaction rather than a single transfer.
- A gain driven only by another compartment (e.g., `ke0 * cp`) appears as a dashed interaction arrow.
- For manual publication tweaks, start from `engine = "dot"` or customize the `ggplot` object.

## Model Equations (`knit_print()`)

`nlmixr2extra` provides a `knit_print()` method for `rxode2::rxode2(fun)` and `nlmixr2` fits. As the last expression in a Quarto or R Markdown chunk, it renders **aligned LaTeX equations**:

```r
rxode2::rxode2(two.cmt)   # renders aligned LaTeX equations
fit                       # renders equations in knitted output
```

To get plain R console output inside a knitted document, call `print(fit)` explicitly. To extract raw LaTeX:

```r
cat(knitr::knit_print(rxode2::rxode2(two.cmt)))
```

## Multi-Format Reports (Word / PDF — Only When Requested)

> The skill's default report is a single Quarto `.qmd` rendered to HTML (`references/reporting.md` and `assets/report-template.qmd`). Use the Word/PDF recipe below only when the user explicitly requests `.docx` or `.pdf`.

Two details keep one source working across HTML, PDF, and Word:
- **Equations**: Pandoc drops bare `\begin{align*}` in `.docx`. Wrapping as `$$\begin{aligned} ... \end{aligned}$$` produces native editable Word equations; stripping unescaped `&` prevents Word/LibreOffice alignment garbling.
- **Diagram**: use `engine = "ggplot2"` so every format embeds a static image.

```r
modelEquations <- function(x) {
  eq <- knitr::knit_print(x)
  if (knitr::pandoc_to("docx")) eq <- gsub("(?<!\\\\)&", "", eq, perl = TRUE)
  eq <- sub("\\begin{align*}",  "$$\n\\begin{aligned}", eq, fixed = TRUE)
  eq <- sub("\\end{align*}",    "\\end{aligned}\n$$",  eq, fixed = TRUE)
  knitr::asis_output(eq)
}
```

Render with `quarto render report.qmd --to docx` (or `--to pdf`, which requires a LaTeX distribution such as `tinytex::install_tinytex()`).

## `nlmixr2rpt`

From `nlmixr2rpt >= 0.2.3`, `report_fit()` automatically opens its Word/PowerPoint report with `modelDiagram()` and native math equations via `gen_eqn_table(fit, obnd)`. Custom YAML configuration snippet:

```yaml
figures:
  model_diagram:
    cmd: |-
      p_res <- nlmixr2plot::modelDiagram(fit, engine = "ggplot2", labels = TRUE)
tables:
  model_equations:
    cmd: |-
      t_res <- list(ft = list(gen_eqn_table(fit, obnd)))
```

Note: PowerPoint slides use native math with no fallback image, so LibreOffice Impress may display that slide blank.

## References

- Model diagrams vignette: https://nlmixr2.github.io/nlmixr2plot/articles/model-diagrams.html
- `nlmixr2plot`: https://nlmixr2.github.io/nlmixr2plot/ · `nlmixr2extra`: https://nlmixr2.github.io/nlmixr2extra/ · `nlmixr2rpt`: https://nlmixr2.github.io/nlmixr2rpt/
