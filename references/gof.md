# GOF Diagnostic Plots (2 x 3 Equal-Sized Layout)

Standard goodness-of-fit (GOF) diagnostics for `nlmixr2` fits using `scripts/gof_plot.R` (`ggplot2` + `patchwork`, with a `gridExtra` fallback).

## Layout Conventions

- **Section / figure title**: name the report section `GOF Diagnostics` (or `GOF`) and the figure title `<Model> — GOF` (do not append `"6-Panel"`).
- **Grid**: **2 rows x 3 columns**, all 6 panels strictly **equal-sized squares**:
  1. `DV vs PRED` — observed vs population prediction, `y = x` dashed reference + linear trend (`method = "lm", se = FALSE`).
  2. `DV vs IPRED` — observed vs individual prediction, `y = x` dashed reference + linear trend (`method = "lm", se = FALSE`).
  3. `CWRES vs TIME` — conditional weighted residuals vs time, `y = 0` solid line, `y = ±2` dashed lines + linear trend.
  4. `CWRES vs PRED` — conditional weighted residuals vs population prediction, `y = 0` solid line, `y = ±2` dashed lines + linear trend.
  5. `CWRES Q-Q Plot` — `stat_qq()` vs $N(0,1)$ theoretical quantiles, `y = x` dashed reference + `stat_qq_line()`.
  6. `CWRES Density` — histogram + kernel density curve + $N(0,1)$ dashed reference (`stat_function(fun = dnorm)`).
- **Equal panel sizing**: set `aspect.ratio = 1` in the shared theme and use `coord_cartesian(xlim = ..., ylim = ...)` on `DV vs PRED` / `DV vs IPRED`. Never use `coord_equal()`, which shrinks columns 1–2 relative to column 3 in `patchwork`. Pass `widths = c(1, 1, 1), heights = c(1, 1), guides = "collect"` to `patchwork::plot_layout()`.
- **Trend line**: use a straight linear regression line (`geom_smooth(aes(group = 1), method = "lm", se = FALSE)`) rather than default quadratic LOESS, which oscillates across discrete sampling times. Choose a `trend_col` that contrasts clearly with the group palette.

## Data Requirements

- `FOCEi` fits already include `DV`, `PRED`, `IPRED`, and `CWRES` (and `nlmixr2save` archives store them in `<stem>.csv`).
- For estimators that omit `CWRES` by default (e.g., `saem`), run `fit <- addCwres(fit)` once before plotting.

## Usage (`scripts/gof_plot.R`)

Source `scripts/gof_plot.R` instead of retyping the plotting code:

```r
source("scripts/gof_plot.R")

# Single-group GOF
g <- build_gof_plot(
  df        = fit,
  title_txt = "One-Compartment Oral PK — GOF",
  xlab_time = "Time (h)",
  dv_unit   = "mg/L"
)

# Stratified by dose group (pass `table = tableControl(keep = "DOSE")` to `nlmixr2()`)
g_dose <- build_gof_plot(
  df        = fit,
  title_txt = "One-Compartment Oral PK — GOF",
  group_col = "DOSE",
  pal       = c("100" = "#0072B2", "300" = "#009E73"),
  xlab_time = "Time (h)",
  dv_unit   = "mg/L",
  trend_col = "#CC0000"
)

# Recommended export dimensions for 2x3 equal squares + bottom legend
ggplot2::ggsave("fit_gof.png", g, width = 10.8, height = 7.6, dpi = 300)
ggplot2::ggsave("fit_gof.pdf", g, width = 10.8, height = 7.6)
```
