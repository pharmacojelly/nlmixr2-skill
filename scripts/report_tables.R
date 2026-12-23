# Summary and provenance table builders for nlmixr2 Quarto HTML reports.
#
# Functions:
#   summarize_dataset(data, cov_cols, dose_col)
#   summarize_run(fit)
#   extract_high_cor(fit, threshold = 0.7)
#   summarize_provenance(data_file)

summarize_dataset <- function(data, cov_cols = c("WT"), dose_col = "DOSE") {
  df <- as.data.frame(data)
  obs <- df
  if ("EVID" %in% names(obs)) {
    obs <- obs[obs$EVID == 0, , drop = FALSE]
  }
  if ("MDV" %in% names(obs)) {
    obs <- obs[obs$MDV == 0, , drop = FALSE]
  }

  n_sub <- length(unique(df$ID))
  n_obs <- nrow(obs)

  rows <- list(
    data.frame(Metric = "Subjects (N_sub)", Value = as.character(n_sub), stringsAsFactors = FALSE),
    data.frame(Metric = "Valid observations (N_obs)", Value = as.character(n_obs), stringsAsFactors = FALSE)
  )

  # Dose cohort breakdown
  if (!is.null(dose_col) && dose_col %in% names(df)) {
    dose_lvls <- sort(unique(stats::na.omit(df[[dose_col]])))
    cohort_txt <- vapply(dose_lvls, function(d) {
      n_s <- length(unique(df$ID[df[[dose_col]] == d]))
      n_o <- sum(obs[[dose_col]] == d, na.rm = TRUE)
      sprintf("%s: %d subjects (%d obs)", as.character(d), n_s, n_o)
    }, character(1))
    rows[[length(rows) + 1L]] <- data.frame(
      Metric = sprintf("Dose cohorts (%s)", dose_col),
      Value  = paste(cohort_txt, collapse = "; "),
      stringsAsFactors = FALSE
    )
  }

  # BLQ summary (if CENS column exists)
  if ("CENS" %in% names(obs)) {
    n_blq <- sum(obs$CENS != 0, na.rm = TRUE)
    pct_blq <- if (n_obs > 0L) 100 * n_blq / n_obs else 0
    blq_val <- sprintf("%d / %d (%.1f%%)", n_blq, n_obs, pct_blq)
  } else {
    blq_val <- "Not applicable (no CENS column)"
  }
  rows[[length(rows) + 1L]] <- data.frame(
    Metric = "BLQ observations",
    Value  = blq_val,
    stringsAsFactors = FALSE
  )

  # Key continuous covariates (subject-level median [min, max])
  subj_df <- df[!duplicated(df$ID), , drop = FALSE]
  for (col in cov_cols) {
    if (col %in% names(subj_df) && is.numeric(subj_df[[col]])) {
      vals <- stats::na.omit(subj_df[[col]])
      if (length(vals) > 0L) {
        rows[[length(rows) + 1L]] <- data.frame(
          Metric = sprintf("%s (median [min, max])", col),
          Value  = sprintf("%.1f [%.1f, %.1f]", stats::median(vals), min(vals), max(vals)),
          stringsAsFactors = FALSE
        )
      }
    }
  }

  do.call(rbind, rows)
}

summarize_run <- function(fit) {
  est_val <- if (!is.null(fit$est)) as.character(fit$est) else NA_character_
  msg_val <- if (!is.null(fit$message)) paste(fit$message, collapse = "; ") else NA_character_
  cov_val <- if (!is.null(fit$covMethod)) as.character(fit$covMethod) else NA_character_
  info_val <- if (!is.null(fit$runInfo) && length(fit$runInfo) > 0L) {
    paste(fit$runInfo, collapse = "; ")
  } else {
    "None"
  }

  data.frame(
    Field = c("Estimator", "Minimization message", "Covariance method", "Run warnings"),
    Value = c(est_val, msg_val, cov_val, info_val),
    stringsAsFactors = FALSE
  )
}

extract_high_cor <- function(fit, threshold = 0.7) {
  cor_mat <- fit$cor
  if (is.null(cor_mat) || !is.matrix(cor_mat) || nrow(cor_mat) < 2L) {
    return(data.frame(
      Parameter1  = "None",
      Parameter2  = "-",
      Correlation = NA_real_,
      Note        = "Correlation matrix not available",
      stringsAsFactors = FALSE
    ))
  }

  nms <- rownames(cor_mat)
  if (is.null(nms)) nms <- colnames(cor_mat)
  n <- nrow(cor_mat)

  # Scan strict upper triangle only (in nlmixr2 7.0+, diagonal holds SDs, not 1)
  pairs <- list()
  for (i in seq_len(n - 1L)) {
    for (j in (i + 1L):n) {
      r <- as.numeric(cor_mat[i, j])
      if (!is.na(r) && abs(r) > threshold) {
        pairs[[length(pairs) + 1L]] <- data.frame(
          Parameter1  = nms[i],
          Parameter2  = nms[j],
          Correlation = r,
          Note        = sprintf("|r| > %.2f", threshold),
          stringsAsFactors = FALSE
        )
      }
    }
  }

  if (length(pairs) == 0L) {
    return(data.frame(
      Parameter1  = "None",
      Parameter2  = "-",
      Correlation = NA_real_,
      Note        = sprintf("No parameter pairs with |r| > %.2f", threshold),
      stringsAsFactors = FALSE
    ))
  }

  out <- do.call(rbind, pairs)
  out[order(-abs(out$Correlation)), , drop = FALSE]
}

summarize_provenance <- function(data_file = NA_character_) {
  pkg_ver <- function(pkg) {
    if (requireNamespace(pkg, quietly = TRUE)) {
      as.character(utils::packageVersion(pkg))
    } else {
      "not installed"
    }
  }

  data_label <- if (!is.na(data_file) && nzchar(data_file)) basename(data_file) else "-"

  data.frame(
    Rendered     = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"),
    Data         = data_label,
    R            = paste0(R.version$major, ".", R.version$minor),
    nlmixr2      = pkg_ver("nlmixr2"),
    nlmixr2est   = pkg_ver("nlmixr2est"),
    nlmixr2plot  = pkg_ver("nlmixr2plot"),
    nlmixr2save  = pkg_ver("nlmixr2save"),
    rxode2       = pkg_ver("rxode2"),
    check.names = FALSE,
    stringsAsFactors = FALSE
  )
}
