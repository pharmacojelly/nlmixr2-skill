# ETA diagnostics and individual-fit plot builders for nlmixr2 Quarto reports.
#
# Functions:
#   build_eta_dist_plot(fit)
#   build_eta_cov_plot(fit, cov_cols = c("WT"), dose_col = "DOSE")
#   build_indiv_fits_plot(fit, n_per_dose = 3L, n_outliers = 2L,
#                         dose_col = "DOSE", time_col = "TIME",
#                         xlab_time = "Time", dv_unit = "")

library(ggplot2)

.theme_diag <- theme_bw(base_size = 10) +
  theme(
    panel.grid.minor = element_blank(),
    plot.title = element_text(size = 11, face = "bold", hjust = 0.5),
    strip.background = element_rect(fill = "grey94"),
    legend.position = "bottom"
  )

build_eta_dist_plot <- function(fit, title_txt = "ETA Distributions") {
  eta_df <- as.data.frame(fit$eta)
  eta_cols <- setdiff(names(eta_df), "ID")
  if (length(eta_cols) == 0L) {
    stop("No ETA columns found in fit$eta.", call. = FALSE)
  }

  long_list <- lapply(eta_cols, function(col) {
    data.frame(
      ID    = eta_df$ID,
      ETA   = col,
      Value = as.numeric(eta_df[[col]]),
      stringsAsFactors = FALSE
    )
  })
  long_df <- do.call(rbind, long_list)
  long_df$ETA <- factor(long_df$ETA, levels = eta_cols)

  # Theoretical N(0, omega) reference curves per ETA
  omega <- fit$omega
  ref_list <- lapply(eta_cols, function(col) {
    vals <- long_df$Value[long_df$ETA == col]
    sd_om <- if (!is.null(omega) && col %in% rownames(omega) && omega[col, col] > 0) {
      sqrt(as.numeric(omega[col, col]))
    } else {
      stats::sd(vals, na.rm = TRUE)
    }
    rng <- range(c(vals, -3 * sd_om, 3 * sd_om), na.rm = TRUE)
    x_seq <- seq(rng[1], rng[2], length.out = 120L)
    data.frame(
      ETA     = factor(col, levels = eta_cols),
      x       = x_seq,
      density = stats::dnorm(x_seq, mean = 0, sd = sd_om),
      stringsAsFactors = FALSE
    )
  })
  ref_df <- do.call(rbind, ref_list)

  ggplot(long_df, aes(x = Value)) +
    geom_histogram(aes(y = after_stat(density)), bins = 12,
                   fill = "#0072B2", alpha = 0.25, colour = "#0072B2", linewidth = 0.35) +
    geom_density(colour = "#0072B2", linewidth = 0.75) +
    geom_line(data = ref_df, aes(x = x, y = density),
              linetype = 2, colour = "#D55E00", linewidth = 0.7) +
    geom_vline(xintercept = 0, colour = "grey35", linewidth = 0.45) +
    facet_wrap(~ ETA, scales = "free") +
    labs(title = title_txt, x = "ETA", y = "Density") +
    .theme_diag
}

build_eta_cov_plot <- function(fit, cov_cols = c("WT"), dose_col = "DOSE") {
  eta_df <- as.data.frame(fit$eta)
  eta_cols <- setdiff(names(eta_df), "ID")
  if (length(eta_cols) == 0L) {
    stop("No ETA columns found in fit$eta.", call. = FALSE)
  }

  fit_df <- as.data.frame(fit)
  subj_df <- fit_df[!duplicated(fit_df$ID), , drop = FALSE]
  eta_df$ID <- as.character(eta_df$ID)
  subj_df$ID <- as.character(subj_df$ID)
  merged <- merge(eta_df, subj_df[, setdiff(names(subj_df), eta_cols), drop = FALSE],
                  by = "ID", all.x = TRUE)

  plots <- list()

  # Continuous covariates
  for (col in cov_cols) {
    if (col %in% names(merged) && is.numeric(merged[[col]])) {
      long_df <- do.call(rbind, lapply(eta_cols, function(ec) {
        data.frame(
          ETA   = factor(ec, levels = eta_cols),
          Cov   = as.numeric(merged[[col]]),
          Value = as.numeric(merged[[ec]]),
          stringsAsFactors = FALSE
        )
      }))
      plots[[length(plots) + 1L]] <- ggplot(long_df, aes(x = Cov, y = Value)) +
        geom_hline(yintercept = 0, colour = "grey35", linewidth = 0.45) +
        geom_point(shape = 1, size = 2.0, stroke = 0.85, colour = "#0072B2") +
        geom_smooth(method = "lm", se = FALSE, colour = "#CC0000", linewidth = 0.75) +
        facet_wrap(~ ETA, scales = "free_y") +
        labs(title = sprintf("ETA vs %s", col), x = col, y = "ETA") +
        .theme_diag
    }
  }

  # Dose cohort comparison (when multiple doses exist)
  if (!is.null(dose_col) && dose_col %in% names(merged)) {
    dose_lvls <- sort(unique(stats::na.omit(merged[[dose_col]])))
    if (length(dose_lvls) > 1L) {
      long_dose <- do.call(rbind, lapply(eta_cols, function(ec) {
        data.frame(
          ETA   = factor(ec, levels = eta_cols),
          Dose  = factor(merged[[dose_col]], levels = dose_lvls),
          Value = as.numeric(merged[[ec]]),
          stringsAsFactors = FALSE
        )
      }))
      plots[[length(plots) + 1L]] <- ggplot(long_dose, aes(x = Dose, y = Value)) +
        geom_hline(yintercept = 0, colour = "grey35", linewidth = 0.45) +
        geom_boxplot(fill = "#0072B2", alpha = 0.2, outlier.shape = NA, width = 0.5) +
        geom_jitter(width = 0.12, shape = 1, size = 2.0, stroke = 0.85, colour = "#0072B2") +
        facet_wrap(~ ETA, scales = "free_y") +
        labs(title = sprintf("ETA vs %s", dose_col), x = dose_col, y = "ETA") +
        .theme_diag
    }
  }

  if (length(plots) == 0L) {
    return(NULL)
  }
  if (length(plots) == 1L) {
    return(plots[[1L]])
  }
  if (requireNamespace("patchwork", quietly = TRUE)) {
    return(Reduce(`/`, plots))
  }
  gridExtra::arrangeGrob(grobs = plots, ncol = 1L)
}

build_indiv_fits_plot <- function(fit, n_per_dose = 3L, n_outliers = 2L,
                                  dose_col = "DOSE", time_col = "TIME",
                                  xlab_time = "Time", dv_unit = "",
                                  title_txt = "Individual Fits (Representative Subjects and Outliers)") {
  df <- as.data.frame(fit)
  if ("EVID" %in% names(df)) df <- df[df$EVID == 0, , drop = FALSE]
  if ("MDV" %in% names(df))  df <- df[df$MDV == 0, , drop = FALSE]
  df$ID_chr <- as.character(df$ID)

  # Identify top |CWRES| outlier subjects
  outlier_ids <- character(0)
  if ("CWRES" %in% names(df) && n_outliers > 0L) {
    max_cw <- tapply(abs(df$CWRES), df$ID_chr, max, na.rm = TRUE)
    max_cw <- sort(max_cw, decreasing = TRUE)
    outlier_ids <- names(max_cw)[seq_len(min(n_outliers, length(max_cw)))]
  }

  # Select evenly spaced representative subjects per dose cohort
  rep_ids <- character(0)
  has_dose <- !is.null(dose_col) && dose_col %in% names(df)
  if (has_dose) {
    dose_lvls <- sort(unique(stats::na.omit(df[[dose_col]])))
    for (d in dose_lvls) {
      ids_d <- unique(df$ID_chr[df[[dose_col]] == d])
      k <- min(n_per_dose, length(ids_d))
      idx <- unique(round(seq(1, length(ids_d), length.out = k)))
      rep_ids <- c(rep_ids, ids_d[idx])
    }
  } else {
    ids_all <- unique(df$ID_chr)
    k <- min(n_per_dose * 2L, length(ids_all))
    idx <- unique(round(seq(1, length(ids_all), length.out = k)))
    rep_ids <- ids_all[idx]
  }

  selected_ids <- unique(c(rep_ids, outlier_ids))
  sub_df <- df[df$ID_chr %in% selected_ids, , drop = FALSE]

  # Build informative facet labels ordered by dose and numeric ID
  meta <- sub_df[!duplicated(sub_df$ID_chr), , drop = FALSE]
  id_num <- suppressWarnings(as.numeric(meta$ID_chr))
  ord <- if (has_dose) {
    order(meta[[dose_col]], ifelse(is.na(id_num), 0, id_num), meta$ID_chr)
  } else {
    order(ifelse(is.na(id_num), 0, id_num), meta$ID_chr)
  }
  meta <- meta[ord, , drop = FALSE]

  facet_labels <- vapply(seq_len(nrow(meta)), function(i) {
    id_i <- meta$ID_chr[i]
    base_lbl <- if (has_dose) {
      sprintf("ID %s (Dose %s)", id_i, as.character(meta[[dose_col]][i]))
    } else {
      sprintf("ID %s", id_i)
    }
    if (id_i %in% outlier_ids) paste0(base_lbl, " [Outlier]") else base_lbl
  }, character(1))
  names(facet_labels) <- meta$ID_chr

  sub_df$Facet <- factor(facet_labels[sub_df$ID_chr], levels = facet_labels)
  unit_tag <- if (nzchar(dv_unit)) paste0(" (", dv_unit, ")") else ""

  ggplot(sub_df, aes(x = .data[[time_col]])) +
    geom_line(aes(y = PRED, linetype = "PRED"), colour = "grey45", linewidth = 0.7) +
    geom_line(aes(y = IPRED, linetype = "IPRED"), colour = "#0072B2", linewidth = 0.85) +
    geom_point(aes(y = DV, shape = "DV"), colour = "#000000", size = 1.9) +
    scale_linetype_manual(name = NULL, values = c("IPRED" = "solid", "PRED" = "dashed")) +
    scale_shape_manual(name = NULL, values = c("DV" = 16)) +
    facet_wrap(~ Facet, scales = "free_y") +
    labs(title = title_txt, x = xlab_time, y = paste0("Concentration", unit_tag)) +
    .theme_diag
}
