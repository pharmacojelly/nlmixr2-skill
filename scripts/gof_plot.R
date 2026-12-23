# Standard 2 x 3 equal-sized GOF diagnostic plot builder for nlmixr2 fits.
#
# Uses aspect.ratio = 1 + coord_cartesian() (never coord_equal()) so columns 1-2
# stay identical in size to column 3 under patchwork, and straight linear trend
# lines (method = "lm", se = FALSE) instead of oscillating LOESS curves.
# Defaults to a unified blue (#0072B2) + orange (#D55E00) palette across all 6
# panels; pass `group_col = "DOSE"` (or another column) to color by group.

library(ggplot2)

theme_gof <- theme_bw(base_size = 10.5) +
  theme(
    panel.grid.minor = element_blank(),
    plot.title = element_text(size = 11, face = "bold", hjust = 0.5),
    legend.position = "bottom",
    aspect.ratio = 1
  )

.gof_default_palette <- c(
  "#0072B2", "#009E73", "#E69F00", "#CC79A7",
  "#56B4E9", "#D55E00", "#7F7F7F", "#000000"
)

build_gof_plot <- function(df, title_txt, group_col = NULL, pal = NULL,
                           time_col = "TIME", xlab_time = "Time",
                           dv_unit = "", point_col = "#0072B2",
                           trend_col = "#D55E00") {
  df <- as.data.frame(df)
  if ("EVID" %in% names(df)) {
    df <- df[df$EVID == 0, , drop = FALSE]
  }
  if ("MDV" %in% names(df)) {
    df <- df[df$MDV == 0, , drop = FALSE]
  }

  req_cols <- c("DV", "PRED", "IPRED", "CWRES", time_col)
  missing_cols <- setdiff(req_cols, names(df))
  if (length(missing_cols) > 0L) {
    hint <- if ("CWRES" %in% missing_cols) {
      " Run `fit <- addCwres(fit)` before plotting."
    } else {
      ""
    }
    stop(
      sprintf("Missing required column(s): %s.%s", paste(missing_cols, collapse = ", "), hint),
      call. = FALSE
    )
  }

  if (identical(group_col, "auto")) {
    if ("DOSE" %in% names(df) && length(unique(stats::na.omit(df$DOSE))) > 1L) {
      group_col <- "DOSE"
    } else {
      group_col <- NULL
    }
  }

  if (!is.null(group_col)) {
    if (!(group_col %in% names(df))) {
      stop(
        sprintf(
          "Grouping column '%s' not found in fit data. Pass `table = tableControl(keep = \"%s\")` to `nlmixr2()`.",
          group_col, group_col
        ),
        call. = FALSE
      )
    }
    if (length(unique(stats::na.omit(df[[group_col]]))) <= 1L) {
      group_col <- NULL
    } else {
      if (!is.factor(df[[group_col]])) {
        df[[group_col]] <- factor(df[[group_col]])
      }
      if (is.null(pal)) {
        lvls <- levels(df[[group_col]])
        if (length(lvls) <= length(.gof_default_palette)) {
          pal <- stats::setNames(.gof_default_palette[seq_along(lvls)], lvls)
        }
      }
    }
  }

  lim_tv <- c(0, max(c(df$DV, df$PRED, df$IPRED), na.rm = TRUE) * 1.05)
  lim_cw <- max(3.2, max(abs(df$CWRES), na.rm = TRUE) * 1.1)
  unit_tag <- if (nzchar(dv_unit)) paste0(" (", dv_unit, ")") else ""

  pt_aes <- function(x_col, y_col) {
    if (!is.null(group_col)) {
      aes(x = .data[[x_col]], y = .data[[y_col]], colour = .data[[group_col]])
    } else {
      aes(x = .data[[x_col]], y = .data[[y_col]])
    }
  }

  add_scale <- function(p) {
    if (!is.null(group_col) && !is.null(pal)) {
      p + scale_colour_manual(values = pal, name = group_col)
    } else {
      p
    }
  }

  pt_layer <- function() {
    if (!is.null(group_col)) {
      geom_point(shape = 1, size = 1.9, stroke = 0.85, alpha = 0.9)
    } else {
      geom_point(shape = 1, size = 1.9, stroke = 0.85, alpha = 0.9, colour = point_col)
    }
  }

  p1 <- add_scale(
    ggplot(df, pt_aes("PRED", "DV")) +
      geom_abline(slope = 1, intercept = 0, linetype = 2, colour = "grey45") +
      pt_layer() +
      geom_smooth(aes(group = 1), method = "lm", se = FALSE,
                  colour = trend_col, linewidth = 0.75) +
      coord_cartesian(xlim = lim_tv, ylim = lim_tv) +
      labs(title = "DV vs PRED",
           x = paste0("PRED", unit_tag), y = paste0("DV", unit_tag)) +
      theme_gof
  )

  p2 <- add_scale(
    ggplot(df, pt_aes("IPRED", "DV")) +
      geom_abline(slope = 1, intercept = 0, linetype = 2, colour = "grey45") +
      pt_layer() +
      geom_smooth(aes(group = 1), method = "lm", se = FALSE,
                  colour = trend_col, linewidth = 0.75) +
      coord_cartesian(xlim = lim_tv, ylim = lim_tv) +
      labs(title = "DV vs IPRED",
           x = paste0("IPRED", unit_tag), y = paste0("DV", unit_tag)) +
      theme_gof
  )

  p3 <- add_scale(
    ggplot(df, pt_aes(time_col, "CWRES")) +
      geom_hline(yintercept = 0, colour = "grey35", linewidth = 0.5) +
      geom_hline(yintercept = c(-2, 2), linetype = 2, colour = "grey55") +
      pt_layer() +
      geom_smooth(aes(group = 1), method = "lm", se = FALSE,
                  colour = trend_col, linewidth = 0.75) +
      coord_cartesian(ylim = c(-lim_cw, lim_cw)) +
      labs(title = "CWRES vs TIME", x = xlab_time, y = "CWRES") +
      theme_gof
  )

  p4 <- add_scale(
    ggplot(df, pt_aes("PRED", "CWRES")) +
      geom_hline(yintercept = 0, colour = "grey35", linewidth = 0.5) +
      geom_hline(yintercept = c(-2, 2), linetype = 2, colour = "grey55") +
      pt_layer() +
      geom_smooth(aes(group = 1), method = "lm", se = FALSE,
                  colour = trend_col, linewidth = 0.75) +
      coord_cartesian(ylim = c(-lim_cw, lim_cw)) +
      labs(title = "CWRES vs PRED", x = paste0("PRED", unit_tag), y = "CWRES") +
      theme_gof
  )

  p5 <- ggplot(df, aes(sample = CWRES)) +
    geom_abline(slope = 1, intercept = 0, linetype = 2, colour = "grey45") +
    stat_qq(shape = 1, size = 1.9, stroke = 0.85, colour = "#0072B2") +
    stat_qq_line(colour = "#D55E00", linewidth = 0.65) +
    labs(title = "CWRES Q-Q Plot",
         x = "Theoretical Quantiles (N(0,1))", y = "Sample Quantiles (CWRES)") +
    theme_gof

  p6 <- ggplot(df, aes(x = CWRES)) +
    geom_histogram(aes(y = after_stat(density)), bins = 18,
                   fill = "#0072B2", alpha = 0.25, colour = "#0072B2", linewidth = 0.35) +
    geom_density(colour = "#0072B2", linewidth = 0.8) +
    stat_function(fun = dnorm, args = list(mean = 0, sd = 1),
                  linetype = 2, colour = "#D55E00", linewidth = 0.75) +
    coord_cartesian(xlim = c(-lim_cw, lim_cw)) +
    labs(title = "CWRES Density", x = "CWRES", y = "Density") +
    theme_gof

  if (requireNamespace("patchwork", quietly = TRUE)) {
    return(
      (p1 | p2 | p3) / (p4 | p5 | p6) +
        patchwork::plot_layout(widths = c(1, 1, 1), heights = c(1, 1), guides = "collect") +
        patchwork::plot_annotation(
          title = title_txt,
          theme = theme(
            plot.title = element_text(size = 13, face = "bold", hjust = 0.5),
            legend.position = "bottom"
          )
        )
    )
  }

  gridExtra::arrangeGrob(
    p1 + theme(legend.position = "none"),
    p2 + theme(legend.position = "none"),
    p3 + theme(legend.position = "none"),
    p4 + theme(legend.position = "none"),
    p5, p6,
    ncol = 3,
    top = grid::textGrob(title_txt, gp = grid::gpar(fontsize = 13, fontface = "bold"))
  )
}
