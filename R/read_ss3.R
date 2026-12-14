# Stock Synthesis (SS3) assessments: read Report.sso with r4ss and produce the
# same per-species results as the BAM path (process_species()).
#
# Follows the approach of the WFS-FEM SS2EwE code: mid-year biomass at age
# from batage, catch at age from catage / discard_at_age weighted by each
# fleet's body weight at age and scaled to the model's own catch totals, and
# indices from the CPUE fits. Stocks assessed over a wider area are cut to the
# EwE region with config/region_shares.csv.

.ss3_cache <- new.env(parent = emptyenv())

#' Read a Report.sso (cached per file and modification time).
read_ss3_report <- function(path) {
  if (!file.exists(path)) stop("Report file not found: ", path, call. = FALSE)
  key <- paste(normalizePath(path, winslash = "/"), file.mtime(path))
  if (!is.null(.ss3_cache[[key]])) return(.ss3_cache[[key]])
  if (!requireNamespace("r4ss", quietly = TRUE)) stop("Package r4ss is needed for Stock Synthesis output", call. = FALSE)
  rpt <- suppressWarnings(r4ss::SS_output(
    dir = dirname(path), repfile = basename(path), compfile = "none", covar = FALSE, forecast = FALSE,
    NoCompOK = TRUE, verbose = FALSE, printstats = FALSE, warn = FALSE, readwt = FALSE))
  assign(key, rpt, envir = .ss3_cache)
  rpt
}

ss3_fleets <- function(rpt) {
  data.frame(id = rpt$fleet_ID, name = rpt$FleetNames, type = rpt$fleet_type,
             fishing = rpt$fleet_type %in% c(1, 2), stringsAsFactors = FALSE)
}

ss3_age_cols <- function(df, ages) intersect(as.character(ages), names(df))

#' Year x age matrix, summed over sexes, morphs, areas and seasons.
ss3_year_age <- function(df, years, ages, fun = sum) {
  df <- df[df$Yr %in% years, , drop = FALSE]
  cols <- ss3_age_cols(df, ages)
  a <- stats::aggregate(df[, cols, drop = FALSE], by = list(Yr = df$Yr), FUN = fun)
  m <- as.matrix(a[match(years, a$Yr), cols, drop = FALSE])
  dimnames(m) <- list(years, cols)
  m
}

#' Fishing-fleet catch at age (mt) in long format, scaled to the model totals.
#' Returns list(long = year/fleet/catch_type/stanza table before region shares,
#'              totals = unscaled age-sum vs model totals for the checks).
ss3_catch <- function(rpt, years, ages, stanza, fleets_cfg) {
  ts <- rpt$timeseries[rpt$timeseries$Era == "TIME", ]
  ts <- stats::aggregate(ts[, grep("^(retain|dead)\\(B\\):_", names(ts))], by = list(Yr = ts$Yr), FUN = sum)
  ts <- ts[match(years, ts$Yr), ]
  fl <- ss3_fleets(rpt)
  bw <- rpt$ageselex[rpt$ageselex$Factor == "bodywt", ]
  daa <- rpt$discard_at_age[rpt$discard_at_age$Era == "TIME", ]
  caa <- rpt$catage[rpt$catage$Era == "TIME", ]
  out <- list(); tot <- list()
  for (f in fleets_cfg$bam_fleet) {
    fid <- fl$id[fl$name == f]
    w <- ss3_year_age(bw[bw$Fleet == fid, ], years, ages, mean)          # kg (= mt per 1000 fish)
    w[is.na(w)] <- 0
    dead_n <- ss3_year_age(caa[caa$Fleet == fid, ], years, ages)
    ret_n <- if (any(daa$Fleet == fid)) ss3_year_age(daa[daa$Fleet == fid & daa$Type == "ret", ], years, ages) else dead_n
    dead_w <- dead_n * w; ret_w <- ret_n * w                              # numbers (1000s) x kg = mt
    dead_ts <- ts[[paste0("dead(B):_", fid)]]; ret_ts <- ts[[paste0("retain(B):_", fid)]]
    tot[[f]] <- data.frame(year = years, fleet = f, ret_age_mt = rowSums(ret_w), ret_ts_mt = ret_ts,
                           dead_age_mt = rowSums(dead_w), dead_ts_mt = dead_ts)
    scale_rows <- function(m, total) { s <- rowSums(m); m * ifelse(s > 0, total / s, 0) }
    ret_w <- scale_rows(ret_w, ret_ts)
    # dead discards: the model's total (dead - retained) spread over ages by dead-discard numbers at age
    dd_w <- scale_rows(pmax(dead_n - ret_n, 0) * w, pmax(dead_ts - ret_ts, 0))
    for (ct in c("landings", "discards")) {
      if (!fleets_cfg$catch_type[fleets_cfg$bam_fleet == f] %in% c(ct, "both")) next
      m <- sum_by_stanza(if (ct == "landings") ret_w else dd_w, stanza)
      out[[length(out) + 1]] <- data.frame(year = rep(years, ncol(m)), bam_fleet = f, catch_type = ct,
                                           stanza = rep(colnames(m), each = nrow(m)), catch_mt = as.vector(m),
                                           stringsAsFactors = FALSE)
    }
  }
  list(long = do.call(rbind, out), totals = do.call(rbind, tot))
}

#' Natural mortality at age by year (mean over sexes); fills years from the nearest year given.
ss3_m_at_age <- function(rpt, years, ages) {
  nm <- rpt$Natural_Mortality
  if ("Era" %in% names(nm)) nm <- nm[nm$Era %in% c("TIME", "INIT", "VIRG") | nm$Yr %in% years, ]
  m <- ss3_year_age(nm, years, ages, mean)
  for (j in seq_len(ncol(m))) if (anyNA(m[, j])) m[is.na(m[, j]), j] <- stats::approx(years, m[, j], years[is.na(m[, j])], rule = 2)$y
  m
}

#' Selectivity at age for a fleet in the final model year.
ss3_age_sel <- function(rpt, fleet_name, ages) {
  fid <- rpt$fleet_ID[rpt$FleetNames == fleet_name]
  a <- rpt$ageselex[rpt$ageselex$Factor == "Asel2" & rpt$ageselex$Fleet == fid, ]
  if (nrow(a) == 0) return(NULL)
  a <- a[a$Yr == max(a$Yr[a$Yr <= rpt$endyr]), ]
  cols <- ss3_age_cols(a, ages)
  v <- colMeans(a[, cols, drop = FALSE])
  v / max(v)
}

#' Process one Stock Synthesis species: same result structure as process_species().
process_species_ss3 <- function(sp_cfg, cfg) {
  id <- sp_cfg$species_id
  rpt <- read_ss3_report(file.path(cfg$settings$data_dir, sp_cfg$file))
  years <- rpt$startyr:rpt$endyr
  mid <- function(tab) tab[tab$`Beg/Mid` == "M" & tab$Era == "TIME", ]
  # Ages that never hold fish are dropped: e.g. when recruits settle at age 1
  # (mutton snapper), age 0 is empty and the stanzas start at age 1, as for
  # BAM assessments that start at age 1.
  ages_all <- 0:rpt$accuage
  naa_all <- ss3_year_age(mid(rpt$natage), years, ages_all)
  ages <- ages_all[colSums(naa_all, na.rm = TRUE) > 0]
  stanza <- stanza_of_age(ages, sp_cfg$stanza_ages[[1]])
  shares <- cfg$region_shares
  b_share <- region_share(shares, id, "biomass")

  res <- list(id = id, common_name = sp_cfg$common_name, file = sp_cfg$file, ages = ages,
              units = list(model = "SS3", status = "assessment output", units.biomass = "metric tons", units.landings = "metric tons",
                           region_share_biomass = b_share))

  # mid-year numbers and biomass at age
  naa <- naa_all[, as.character(ages), drop = FALSE]
  baa <- ss3_year_age(mid(rpt$batage), years, ages)
  res$B <- sum_by_stanza(baa, stanza) * b_share
  rownames(res$B) <- years

  # natural mortality by stanza, weighted by mid-year numbers (as for BAM)
  maa <- ss3_m_at_age(rpt, years, ages)
  res$M <- sum_by_stanza(naa * maa, stanza) / sum_by_stanza(naa, stanza)
  rownames(res$M) <- years

  # catch by fleet, scaled to the model totals, then to the region
  fleets <- cfg$fleets[cfg$fleets$species_id == id, ]
  cat <- ss3_catch(rpt, years, ages, stanza, fleets)
  long <- cat$long
  long$catch_mt <- long$catch_mt * vapply(long$bam_fleet, function(f) region_share(shares, id, f), numeric(1))
  long$ewe_fleet <- fleets$ewe_fleet[match(long$bam_fleet, fleets$bam_fleet)]
  res$catch_fleet <- long
  stz <- colnames(res$B)
  res$landings <- catch_matrix(long, "landings", years, stz)
  res$discards <- catch_matrix(long, "discards", years, stz)
  res$F <- (res$landings + res$discards) / res$B
  res$Z <- res$F + res$M

  # indices: CPUE observations and log-scale SE (reported as the CV)
  ix <- cfg$indices[cfg$indices$species_id == id, ]
  cp <- rpt$cpue[rpt$cpue$Yr %in% years, ]
  se_col <- if ("SE_input" %in% names(cp)) "SE_input" else "SE"
  res$indices <- do.call(rbind, lapply(ix$bam_index, function(i) {
    d <- cp[cp$Fleet_name == i, ]
    data.frame(year = d$Yr, index = paste0(id, "_", i), obs = d$Obs, stringsAsFactors = FALSE)
  }))
  res$index_summary <- do.call(rbind, lapply(seq_len(nrow(ix)), function(j) {
    i <- ix$bam_index[j]
    sel <- if (is.na(ix$selectivity[j])) NULL else ss3_age_sel(rpt, ix$selectivity[j], ages)
    s <- if (is.null(sel)) data.frame(Asel50 = NA, Asel95 = NA, Aselmax = NA, sel50 = NA, sel95 = NA, selmax = NA)
         else selectivity_summary(sel)
    cbind(data.frame(index = paste0(id, "_", i), selectivity = ix$selectivity[j],
                     cv = mean(cp[[se_col]][cp$Fleet_name == i]), stringsAsFactors = FALSE), s,
          vulnerable_stanza(sel, baa, stanza, cp$Yr[cp$Fleet_name == i]))
  }))

  # life history from the model's end-year growth table
  eg_all <- rpt$endgrowth
  eg_all <- eg_all[eg_all$Seas == 1 & eg_all$Sex == 1, ]
  eg_all <- eg_all[match(ages_all, eg_all$int_Age), ]
  eg <- eg_all[match(ages, eg_all$int_Age), ]
  mat <- ifelse(eg$Len_Mat < 0, 1, eg$Len_Mat) * ifelse(eg$Age_Mat < 0, 1, eg$Age_Mat)
  w_lb <- eg$Wt_Beg * LB_PER_UNIT[["kg"]]
  w_mature <- w_lb[mat >= 0.5]
  pmat <- round(tapply(mat, stanza, mean), 2)
  gp <- rpt$Growth_Parameters[1, ]
  res$multistanza <- data.frame(
    par = c("vbK", "Wmat", "Winf", "Wmat.Winf", paste0("Pmat", names(pmat))),
    val = c(gp$K, min(w_mature), max(w_mature), min(w_mature) / max(w_mature), unname(pmat)),
    stringsAsFactors = FALSE)
  st <- sp_cfg$stanza_ages[[1]]
  res$stanza_lengths <- data.frame(age_start = st, length_start_mm = vapply(st, function(s) {
    if (s == 0) 0 else floor(10 * min(eg$Len_Beg[stanza == s]))
  }, numeric(1)))

  # Lorenzen alternative M from the model's weight at age (all ages, monthly)
  zaa <- ss3_year_age(rpt$Z_at_age, years, ages, mean)
  nc <- ncol(zaa)
  if (nc > 1 && anyNA(zaa[, nc])) zaa[is.na(zaa[, nc]), nc] <- zaa[is.na(zaa[, nc]), nc - 1]  # oldest age: borrow from the age before
  zaa[!is.finite(zaa)] <- 0
  faa <- pmax(zaa - maa, 0)
  res$species_F <- species_f(baa * b_share, faa, total_dead_catch(res), years)
  m_target <- switch(sp_cfg$altM_target, M.oldest_age = utils::tail(eg$M, 1), M.constant = stats::median(eg$M))
  age_grid <- (0:(length(ages_all) * 12)) / 12
  res$alt_m <- lorenzen_from_weights(
    age_yr = age_grid,
    w_kg = stats::approx(eg_all$int_Age, eg_all$Wt_Beg, age_grid, rule = 2)$y,
    m_target = m_target, F_age = faa, stanza_ages = st)

  # checks: the age decomposition against the model's own totals (before region shares)
  bt <- rpt$timeseries[rpt$timeseries$Era == "TIME", ]
  bt <- stats::aggregate(Bio_all ~ Yr, data = bt, FUN = sum)
  baa_beg <- ss3_year_age(rpt$batage[rpt$batage$`Beg/Mid` == "B" & rpt$batage$Era == "TIME", ], years, ages)
  tt <- stats::aggregate(cbind(ret_age_mt, ret_ts_mt, dead_age_mt, dead_ts_mt) ~ year, data = cat$totals, FUN = sum)
  pre <- cat$long                                            # catch by stanza before region shares
  yr_sum <- function(d) { s <- tapply(d$catch_mt, d$year, sum); v <- s[as.character(years)]; v[is.na(v)] <- 0; unname(v) }
  L_out <- yr_sum(pre[pre$catch_type == "landings", ])
  K_out <- L_out + yr_sum(pre[pre$catch_type == "discards", ])
  chk <- data.frame(year = years,
                    B_ts_mt = bt$Bio_all[match(years, bt$Yr)], B_age_sum_mt = rowSums(baa_beg),
                    B_midyr_mt = rowSums(baa),
                    L_ts_mt = tt$ret_ts_mt, L_out_mt = L_out, L_age_x_bodywt_mt = tt$ret_age_mt,
                    Dead_ts_mt = tt$dead_ts_mt, Dead_out_mt = K_out, Dead_age_x_bodywt_mt = tt$dead_age_mt)
  # Pairs that must agree. The *_age_x_bodywt_mt columns (catch at age x fleet
  # body weight, before scaling to the model totals) are shown for information.
  attr(chk, "pairs") <- list(biomass = c("B_age_sum_mt", "B_ts_mt"), landings = c("L_out_mt", "L_ts_mt"),
                             total_kill = c("Dead_out_mt", "Dead_ts_mt"))
  res$checks <- chk
  res$ecopath <- ecopath_inputs(res, cfg$settings$base_year, cfg$settings$model_area_km2)
  res
}

#' Check one SS3 species' config against its Report.sso. `add(severity, check, msg)` records problems.
validate_ss3_species <- function(sp, cfg, add) {
  rpt <- tryCatch(read_ss3_report(file.path(cfg$settings$data_dir, sp$file)), error = function(e) e)
  if (inherits(rpt, "error")) return(add("error", "format", paste("could not read Report.sso:", conditionMessage(rpt))))
  id <- sp$species_id
  ages <- sp$stanza_ages[[1]]
  if (sp$include) {
    if (length(ages) == 0) add("error", "stanzas", "included species has no ewe_stanza_ages")
    else if (ages[1] != 0 || is.unsorted(ages, strictly = TRUE) || max(ages) > rpt$accuage)
      add("error", "stanzas", paste0("ewe_stanza_ages must start at 0, increase, and be <= max age (", rpt$accuage, ")"))
  }
  fl <- ss3_fleets(rpt)
  fish <- fl$name[fl$fishing]
  cfg_fl <- cfg$fleets[cfg$fleets$species_id == id, ]
  miss <- setdiff(fish, cfg_fl$bam_fleet); extra <- setdiff(cfg_fl$bam_fleet, fish)
  if (length(miss)) add("error", "fleets", paste("fishing fleet(s) in Report.sso but not fleets.csv:", paste(miss, collapse = ", ")))
  if (length(extra)) add("error", "fleets", paste("fleet(s) in fleets.csv but not Report.sso:", paste(extra, collapse = ", ")))
  ts <- rpt$timeseries[rpt$timeseries$Era == "TIME", ]
  for (f in intersect(fish, cfg_fl$bam_fleet)) {
    fid <- fl$id[fl$name == f]
    dd <- sum(ts[[paste0("dead(B):_", fid)]] - ts[[paste0("retain(B):_", fid)]])
    ct <- cfg_fl$catch_type[cfg_fl$bam_fleet == f]
    if (dd > 1e-6 && ct == "landings") add("error", "fleets", paste0(f, " has dead discards in the model but catch_type is 'landings'"))
  }
  idx <- unique(rpt$cpue$Fleet_name)
  ix <- cfg$indices[cfg$indices$species_id == id, ]
  miss <- setdiff(idx, ix$bam_index); extra <- setdiff(ix$bam_index, idx)
  if (length(miss)) add("error", "indices", paste("index(es) in Report.sso but not indices.csv:", paste(miss, collapse = ", ")))
  if (length(extra)) add("error", "indices", paste("index(es) in indices.csv but not Report.sso:", paste(extra, collapse = ", ")))
  bad_sel <- setdiff(stats::na.omit(ix$selectivity), fl$name)
  if (length(bad_sel)) add("error", "index_selectivity", paste("selectivity fleet(s) not in Report.sso:", paste(bad_sel, collapse = ", ")))
  sh <- cfg$region_shares[cfg$region_shares$species_id == id, ]
  if (nrow(sh)) {
    need <- c("biomass", fish)
    miss <- setdiff(need, sh$component)
    if (length(miss)) add("error", "region_shares", paste("region_shares.csv has rows for this species but none for:", paste(miss, collapse = ", ")))
  }
  invisible(TRUE)
}
