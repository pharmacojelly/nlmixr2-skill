# Extract Omega (BSV) variance and covariance SE / %RSE from an nlmixr2 7.0+ fit.
#
# In nlmixr2 7.0+ with covFull = TRUE, fit$cov includes om.<eta> (variance scale)
# and cov.<eta1>.<eta2> (covariance scale) entries, while fit$parFixedDf reports
# fixed effects only. This helper aligns entries by name rather than position.

extract_omega_rse <- function(fit) {
  omega <- fit$omega
  if (is.null(omega) || length(omega) == 0L) {
    return(data.frame(
      Parameter = character(0),
      Scale     = character(0),
      Estimate  = numeric(0),
      SE        = numeric(0),
      `%RSE`    = numeric(0),
      check.names = FALSE,
      stringsAsFactors = FALSE
    ))
  }

  eta_names <- rownames(omega)
  if (is.null(eta_names)) {
    eta_names <- colnames(omega)
  }

  cov_mat <- fit$cov
  se_vec <- if (!is.null(cov_mat) && is.matrix(cov_mat)) {
    d <- diag(cov_mat)
    stats::setNames(ifelse(d >= 0, sqrt(d), NA_real_), rownames(cov_mat))
  } else {
    numeric(0)
  }

  out_rows <- list()

  # Diagonal variance terms: om.<eta>
  for (nm in eta_names) {
    key <- paste0("om.", nm)
    est <- as.numeric(omega[nm, nm])
    se  <- if (key %in% names(se_vec)) as.numeric(se_vec[[key]]) else NA_real_
    rse <- if (!is.na(se) && !is.na(est) && est != 0) 100 * se / abs(est) else NA_real_
    out_rows[[length(out_rows) + 1L]] <- data.frame(
      Parameter = key,
      Scale     = "Variance",
      Estimate  = est,
      SE        = se,
      `%RSE`    = rse,
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  }

  # Off-diagonal covariance terms: cov.<eta1>.<eta2> (lower triangle)
  n_eta <- length(eta_names)
  if (n_eta >= 2L) {
    for (i in 2L:n_eta) {
      for (j in 1L:(i - 1L)) {
        est <- as.numeric(omega[i, j])
        key1 <- paste0("cov.", eta_names[i], ".", eta_names[j])
        key2 <- paste0("cov.", eta_names[j], ".", eta_names[i])
        key <- if (key1 %in% names(se_vec)) {
          key1
        } else if (key2 %in% names(se_vec)) {
          key2
        } else {
          NULL
        }
        if (!is.null(key) || (!is.na(est) && est != 0)) {
          se  <- if (!is.null(key)) as.numeric(se_vec[[key]]) else NA_real_
          rse <- if (!is.na(se) && !is.na(est) && est != 0) 100 * se / abs(est) else NA_real_
          out_rows[[length(out_rows) + 1L]] <- data.frame(
            Parameter = if (!is.null(key)) key else key1,
            Scale     = "Covariance",
            Estimate  = est,
            SE        = se,
            `%RSE`    = rse,
            check.names = FALSE,
            stringsAsFactors = FALSE
          )
        }
      }
    }
  }

  do.call(rbind, out_rows)
}
