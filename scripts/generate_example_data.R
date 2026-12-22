# Generate a synthetic NONMEM-format 1-compartment oral PK dataset for testing
# nlmixr2 workflows (fitting, full-covariance Omega RSE, 2x3 GOF, VPC, Quarto).
#
# True generative model:
#   ka = 1.2 * exp(eta.ka),                    omega_ka = 0.09 (30% CV)
#   cl = 3.5 * (WT / 70)^0.75 * exp(eta.cl),   omega_cl = 0.09 (30% CV)
#   v  = 35  * exp(eta.v),                     omega_v  = 0.06 (25% CV)
#   Residual error: combined proportional (10%) + additive (0.02 mg/L)
#
# Usage:
#   Rscript scripts/generate_example_data.R [output_csv_path]

args <- commandArgs(trailingOnly = TRUE)
out_path <- if (length(args) >= 1L) args[1L] else file.path("assets", "example_pk.csv")

set.seed(2026L)

n_subj <- 24L
doses <- rep(c(100, 300), each = n_subj / 2L)
sample_times <- c(0.25, 0.5, 1, 2, 4, 6, 8, 12, 24)

wt <- round(pmin(pmax(rnorm(n_subj, mean = 70, sd = 12), 45), 110), 1)
eta_ka <- rnorm(n_subj, mean = 0, sd = sqrt(0.09))
eta_cl <- rnorm(n_subj, mean = 0, sd = sqrt(0.09))
eta_v  <- rnorm(n_subj, mean = 0, sd = sqrt(0.06))

tv_ka <- 1.2
tv_cl <- 3.5
tv_v  <- 35.0
prop_sd <- 0.10
add_sd  <- 0.02

rows <- vector("list", n_subj)

for (i in seq_len(n_subj)) {
  ka_i <- tv_ka * exp(eta_ka[i])
  cl_i <- tv_cl * (wt[i] / 70)^0.75 * exp(eta_cl[i])
  v_i  <- tv_v  * exp(eta_v[i])
  kel_i <- cl_i / v_i
  dose_i <- doses[i]

  # Analytical 1-compartment first-order absorption concentration (mg/L)
  cp_true <- (dose_i * ka_i / (v_i * (ka_i - kel_i))) *
    (exp(-kel_i * sample_times) - exp(-ka_i * sample_times))
  err_sd <- sqrt((prop_sd * cp_true)^2 + add_sd^2)
  dv_obs <- pmax(cp_true + rnorm(length(sample_times), mean = 0, sd = err_sd), 0.01)

  dose_row <- data.frame(
    ID   = i,
    TIME = 0,
    DV   = 0,
    AMT  = dose_i,
    EVID = 1L,
    CMT  = 1L,
    MDV  = 1L,
    WT   = wt[i],
    DOSE = dose_i
  )

  obs_rows <- data.frame(
    ID   = i,
    TIME = sample_times,
    DV   = round(dv_obs, 4),
    AMT  = 0,
    EVID = 0L,
    CMT  = 2L,
    MDV  = 0L,
    WT   = wt[i],
    DOSE = dose_i
  )

  rows[[i]] <- rbind(dose_row, obs_rows)
}

pk_df <- do.call(rbind, rows)
rownames(pk_df) <- NULL

dir.create(dirname(out_path), recursive = TRUE, showWarnings = FALSE)
write.csv(pk_df, out_path, row.names = FALSE)
message(sprintf("Wrote %d rows (%d subjects) to %s", nrow(pk_df), n_subj, out_path))
