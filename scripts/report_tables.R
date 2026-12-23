# Summary and provenance table builders for nlmixr2 Quarto HTML reports.
#
# Functions:
#   summarize_dataset(data, cov_cols, dose_col)
#   summarize_run(fit)
#   extract_high_cor(fit, threshold = 0.7)
#   summarize_provenance(data_file)
#   update_run_log(fit, run_id, parent_run = NA_character_, description = "", log_path = "../../run_log.csv")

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

update_run_log <- function(fit, run_id, parent_run = NA_character_,
                           description = "", log_path = "../../run_log.csv") {
  obj_df <- fit$objDf
  get_num <- function(col) {
    if (!is.null(obj_df) && col %in% names(obj_df)) {
      val <- suppressWarnings(as.numeric(obj_df[[col]][1L]))
      if (length(val) == 1L && is.finite(val)) return(round(val, 3))
    }
    NA_real_
  }

  objf <- get_num("OBJF")
  aic  <- get_num("AIC")
  bic  <- get_num("BIC")
  cond <- get_num("Condition#(Cov)")

  est_val <- if (!is.null(fit$est)) as.character(fit$est)[1L] else NA_character_
  cov_val <- if (!is.null(fit$covMethod)) as.character(fit$covMethod)[1L] else NA_character_
  msg_val <- if (!is.null(fit$message)) paste(fit$message, collapse = "; ") else NA_character_
  parent_val <- if (is.null(parent_run) || is.na(parent_run) || !nzchar(trimws(parent_run))) {
    NA_character_
  } else {
    as.character(parent_run)[1L]
  }

  if (file.exists(log_path)) {
    log_df <- utils::read.csv(log_path, stringsAsFactors = FALSE, check.names = FALSE)
  } else {
    log_df <- data.frame(
      Run               = character(0),
      Parent            = character(0),
      Description       = character(0),
      Estimator         = character(0),
      OBJF              = numeric(0),
      dOBJF             = numeric(0),
      AIC               = numeric(0),
      BIC               = numeric(0),
      `Condition#(Cov)` = numeric(0),
      CovMethod         = character(0),
      Message           = character(0),
      Updated           = character(0),
      check.names       = FALSE,
      stringsAsFactors  = FALSE
    )
  }

  dobjf <- NA_real_
  if (!is.na(parent_val) && !is.na(objf) && nrow(log_df) > 0L) {
    idx_p <- which(log_df$Run == parent_val)
    if (length(idx_p) >= 1L) {
      p_objf <- suppressWarnings(as.numeric(log_df$OBJF[idx_p[1L]]))
      if (is.finite(p_objf)) dobjf <- round(objf - p_objf, 3)
    }
  }

  new_row <- data.frame(
    Run               = as.character(run_id)[1L],
    Parent            = parent_val,
    Description       = as.character(description)[1L],
    Estimator         = est_val,
    OBJF              = objf,
    dOBJF             = dobjf,
    AIC               = aic,
    BIC               = bic,
    `Condition#(Cov)` = cond,
    CovMethod         = cov_val,
    Message           = msg_val,
    Updated           = format(Sys.time(), "%Y-%m-%d %H:%M"),
    check.names       = FALSE,
    stringsAsFactors  = FALSE
  )

  idx <- which(log_df$Run == new_row$Run)
  if (length(idx) >= 1L) {
    log_df[idx[1L], ] <- new_row
  } else {
    log_df <- rbind(log_df, new_row)
  }

  dir.create(dirname(log_path), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(log_df, log_path, row.names = FALSE)
  invisible(log_df)
}
