# PROVISIONAL: species whose only Stock Synthesis output is the short report
# (ss3.rep from SS 3.24; model = SS3_REP), currently South Atlantic king
# mackerel from the SEDAR 38 update.
#
# The short report has spawning biomass, recruitment, apical F by fleet and
# selectivity, but no at-age tables. Numbers at age are rebuilt from it with
# the life history in config/provisional/<rep file name>.yml (from the
# assessment report), then summarized like any other species. Rebuilt SSB is
# about 7-9% below the reported SSB; see docs/kmack_sedar38_update.html.

#' Parse the short Stock Synthesis report.
parse_ss3_rep <- function(path) {
  L <- readLines(path, warn = FALSE)
  i0 <- grep("^Year Spbio Recruitment", L) + 1
  i1 <- grep("^EXPLOITATION", L) - 1
  sr <- utils::read.table(text = L[i0:i1][nzchar(trimws(L[i0:i1]))], col.names = c("year", "ssb", "rec"),
                          stringsAsFactors = FALSE)
  virg <- sr[sr$year == "Virg", ]
  sr <- sr[grepl("^[0-9]{4}$", sr$year), ]
  sr$year <- as.integer(sr$year)

  j0 <- grep("^init_yr", L) + 1
  j1 <- grep("^LEN_SELEX", L) - 1
  Fm <- utils::read.table(text = L[j0:j1][nzchar(trimws(L[j0:j1]))])
  Fm <- as.matrix(Fm[, -(1:2)])
  rownames(Fm) <- sr$year

  sel_block <- function(start, end) {
    hdr <- strsplit(trimws(L[start + 1]), "\\s+")[[1]][-(1:2)]
    rows <- L[(start + 2):end]
    rows <- rows[nzchar(trimws(rows))]
    parts <- strsplit(trimws(rows), "\\s+")
    lab <- vapply(parts, `[`, "", 1)
    has_sex_col <- length(parts[[1]]) == length(hdr) + 2
    vals <- do.call(rbind, lapply(parts, function(x) as.numeric(x[-(1:(1 + has_sex_col))])))
    sex <- if (has_sex_col) as.integer(vapply(parts, `[`, "", 2)) else as.integer(sub(".*([12])$", "\\1", lab))
    num <- as.integer(sub("^([0-9]+)-.*", "\\1", lab))
    name <- sub("[12]$", "", sub("^[0-9]+-[0-9]+_", "", lab))
    list(x = as.numeric(hdr), vals = vals, fleet = num, name = name, sex = sex)
  }
  k_len <- grep("^LEN_SELEX", L); k_age <- grep("^AGE_SELEX", L)
  lsel <- sel_block(k_len, k_age - 1)
  asel <- sel_block(k_age, length(L))
  fleets <- unique(rbind(data.frame(id = lsel$fleet, name = lsel$name), data.frame(id = asel$fleet, name = asel$name)))
  fleets <- fleets[order(fleets$id), ]
  fleets$fishing <- fleets$id <= ncol(Fm)
  colnames(Fm) <- fleets$name[match(seq_len(ncol(Fm)), fleets$id)]
  list(sr = sr, virg = virg, Fm = Fm, lsel = lsel, asel = asel, fleets = fleets)
}

ss3_rep_params_path <- function(sp_cfg) {
  file.path("config", "provisional", sub("\\.[^.]+$", ".yml", basename(sp_cfg$file)))
}

#' Rebuild numbers and catch at age by sex from the short report.
rebuild_ss3_rep <- function(rep, par) {
  ages <- par$ages; na <- length(ages)
  M <- unlist(par$natural_mortality)
  bins <- rep$lsel$x
  edges <- c(-Inf, bins[-1] - diff(bins) / 2, Inf)
  W <- par$length_weight$a * bins^par$length_weight$b                 # kg
  mat <- 1 / (1 + exp(par$maturity_length$slope * (bins - par$maturity_length$L50)))
  fec <- par$fecundity_length$a * bins^par$fecundity_length$b
  amin <- par$growth_age_at_L1
  len_at <- function(g, age) if (age >= amin) g$Linf + (g$L1 - g$Linf) * exp(-g$K * (age - amin)) else max(g$L1 * age / amin, 1)
  alk <- function(g, t) sapply(ages, function(a) {
    aa <- if (a == max(ages)) a + par$plus_group_age_offset else a
    mu <- len_at(g, aa + t)
    cv <- g$cv_young + (mu - g$L1) / (g$Linf - g$L1) * (g$cv_old - g$cv_young)
    diff(stats::pnorm(edges, mu, cv * mu))
  })                                                                    # bins x ages
  fleets <- rep$fleets$name[rep$fleets$fishing]
  dmort <- unlist(par$discard_mortality)[fleets]
  limits <- par$size_limits
  min_size <- function(y) { s <- 0; for (l in limits) if (y >= l$from) s <- l$cm; s }
  blocks <- unique(c(0, vapply(limits, function(l) l$cm, numeric(1))))
  sexes <- list(par$growth$female, par$growth$male)
  selL <- function(f, sex) {
    r <- which(rep$lsel$name == f & rep$lsel$sex == sex)
    if (length(r)) rep$lsel$vals[r, ] else rep(1, length(bins))
  }
  age_only <- function(f, sex) {                                       # fleets with age selectivity only
    r <- which(rep$asel$name == f & rep$asel$sex == sex)
    if (length(r)) rep$asel$vals[r, seq_len(na)] else NULL
  }
  prep <- lapply(1:2, function(s) {
    g <- sexes[[s]]; A0 <- alk(g, 0); Am <- alk(g, 0.5); As <- alk(g, par$spawn_fraction)
    by_block <- lapply(blocks, function(lmin) {
      ret <- as.numeric(bins >= lmin)
      one <- function(f, what) {
        ao <- age_only(f, s)
        if (!is.null(ao)) {                                           # e.g. shrimp bycatch: all discarded
          return(switch(what, dead = ao * dmort[[f]], land = rep(0, na),
                        wland = rep(0, na), wdead = colSums(Am * W)))
        }
        sl <- selL(f, s); dead <- sl * (ret + (1 - ret) * dmort[[f]])
        switch(what,
               dead = colSums(Am * dead), land = colSums(Am * sl * ret),
               wland = colSums(Am * sl * ret * W) / pmax(colSums(Am * sl * ret), 1e-12),
               wdead = colSums(Am * dead * W) / pmax(colSums(Am * dead), 1e-12))
      }
      sapply(c("dead", "land", "wland", "wdead"), function(w) sapply(fleets, one, what = w), simplify = FALSE)
    })
    names(by_block) <- blocks
    list(block = by_block, w_mid = colSums(Am * W), len_beg = colSums(A0 * bins), mat = colSums(A0 * mat),
         w_beg = colSums(A0 * W), ssbpf = colSums(As * mat * fec))
  })

  yrs <- rep$sr$year; ny <- length(yrs)
  Fm <- rep$Fm[, fleets, drop = FALSE]
  N <- array(0, c(ny + 1, na, 2)); Z <- Fa_tot <- array(0, c(ny, na, 2))
  Cd <- Cl <- Wl <- Wd <- array(0, c(ny, na, 2, length(fleets)), dimnames = list(yrs, ages, 1:2, fleets))
  sexr <- c(par$sex_ratio_female, 1 - par$sex_ratio_female)
  R0 <- as.numeric(rep$virg$rec)
  for (s in 1:2) {
    n <- R0 * sexr[s] * exp(-c(0, cumsum(M[-na])))
    n[na] <- n[na] / (1 - exp(-M[na]))
    N[1, , s] <- n
  }
  for (y in seq_len(ny)) {
    b <- as.character(min_size(yrs[y]))
    for (s in 1:2) {
      N[y, 1, s] <- rep$sr$rec[y] * sexr[s]
      bb <- prep[[s]]$block[[b]]
      Fd <- sweep(bb$dead, 2, Fm[y, ], "*"); Fl <- sweep(bb$land, 2, Fm[y, ], "*")
      Fa_tot[y, , s] <- rowSums(Fd)
      Zs <- M + rowSums(Fd); Z[y, , s] <- Zs
      k <- N[y, , s] * (1 - exp(-Zs)) / Zs
      Cd[y, , s, ] <- Fd * k; Cl[y, , s, ] <- Fl * k
      Wl[y, , s, ] <- bb$wland; Wd[y, , s, ] <- bb$wdead
      surv <- N[y, , s] * exp(-Zs)
      N[y + 1, 2:na, s] <- surv[1:(na - 1)]
      N[y + 1, na, s] <- N[y + 1, na, s] + surv[na]
    }
  }
  ssb <- vapply(seq_len(ny), function(y) sum(N[y, , 1] * exp(-par$spawn_fraction * Z[y, , 1]) * prep[[1]]$ssbpf), numeric(1))
  list(years = yrs, ages = ages, M = M, N = N[1:ny, , , drop = FALSE], Z = Z, F_age = Fa_tot,
       Cd = Cd, Cl = Cl, Wl = Wl, Wd = Wd, prep = prep, ssb = ssb, fleets = fleets, sexr = sexr)
}

#' Process one SS3_REP species: same result structure as process_species().
process_species_ss3rep <- function(sp_cfg, cfg) {
  id <- sp_cfg$species_id
  root <- dirname(cfg$settings$data_dir)
  par <- yaml::read_yaml(file.path(root, ss3_rep_params_path(sp_cfg)))
  rep <- parse_ss3_rep(file.path(cfg$settings$data_dir, sp_cfg$file))
  rb <- rebuild_ss3_rep(rep, par)
  years <- rb$years; ages <- rb$ages
  stanza <- stanza_of_age(ages, sp_cfg$stanza_ages[[1]])
  shares <- cfg$region_shares
  b_share <- region_share(shares, id, "biomass")

  res <- list(id = id, common_name = sp_cfg$common_name, file = sp_cfg$file, ages = ages,
              units = list(model = "SS3_REP", status = "provisional: rebuilt from the short SS report",
                           units.biomass = "metric tons", units.landings = "metric tons",
                           units.ssb = "millions of eggs", region_share_biomass = b_share))

  # mid-year numbers (N x exp(-Z/2)) and biomass, summed over sexes
  nmid <- rb$N * exp(-rb$Z / 2)
  naa <- apply(nmid, 1:2, sum)
  baa <- nmid[, , 1] %*% diag(rb$prep[[1]]$w_mid) + nmid[, , 2] %*% diag(rb$prep[[2]]$w_mid)
  dimnames(naa) <- dimnames(baa) <- list(years, ages)
  res$B <- sum_by_stanza(baa, stanza) * b_share
  maa <- matrix(rb$M, nrow = length(years), ncol = length(ages), byrow = TRUE)
  res$M <- sum_by_stanza(naa * maa, stanza) / sum_by_stanza(naa, stanza)
  rownames(res$B) <- rownames(res$M) <- years

  # landings (retained) and dead discards by fleet, mt
  fleets <- cfg$fleets[cfg$fleets$species_id == id, ]
  out <- list()
  for (f in rb$fleets) {
    land <- apply(rb$Cl[, , , f, drop = FALSE] * rb$Wl[, , , f, drop = FALSE], 1:2, sum)
    dead <- apply(rb$Cd[, , , f, drop = FALSE] * rb$Wd[, , , f, drop = FALSE], 1:2, sum)
    dd <- pmax(dead - land, 0)
    sh <- region_share(shares, id, f)
    for (ct in c("landings", "discards")) {
      if (!fleets$catch_type[fleets$bam_fleet == f] %in% c(ct, "both")) next
      m <- sum_by_stanza(if (ct == "landings") land else dd, stanza) * sh
      out[[length(out) + 1]] <- data.frame(year = rep(years, ncol(m)), bam_fleet = f, catch_type = ct,
                                           stanza = rep(colnames(m), each = nrow(m)), catch_mt = as.vector(m),
                                           stringsAsFactors = FALSE)
    }
  }
  long <- do.call(rbind, out)
  long$ewe_fleet <- fleets$ewe_fleet[match(long$bam_fleet, fleets$bam_fleet)]
  res$catch_fleet <- long
  stz <- colnames(res$B)
  res$landings <- catch_matrix(long, "landings", years, stz)
  res$discards <- catch_matrix(long, "discards", years, stz)
  res$F <- (res$landings + res$discards) / res$B
  res$Z <- res$F + res$M

  # no index observations in the short report
  res$indices <- NULL
  res$index_summary <- NULL

  # life history: females for maturity and weights (lb)
  pf <- rb$prep[[1]]
  w_lb <- pf$w_beg * LB_PER_UNIT[["kg"]]
  w_mature <- w_lb[pf$mat >= 0.5]
  pmat <- round(tapply(pf$mat, stanza, mean), 2)
  res$multistanza <- data.frame(
    par = c("vbK", "Wmat", "Winf", "Wmat.Winf", paste0("Pmat", names(pmat))),
    val = c(par$growth$female$K, min(w_mature), max(w_mature), min(w_mature) / max(w_mature), unname(pmat)),
    stringsAsFactors = FALSE)
  st <- sp_cfg$stanza_ages[[1]]
  len_beg <- (rb$prep[[1]]$len_beg + rb$prep[[2]]$len_beg) / 2                 # cm, sex average
  res$stanza_lengths <- data.frame(age_start = st, length_start_mm = vapply(st, function(s) {
    if (s == 0) 0 else floor(10 * min(len_beg[stanza == s]))
  }, numeric(1)))

  # Lorenzen alternative M from female weight at monthly ages
  g <- par$growth$female; amin <- par$growth_age_at_L1
  age_grid <- (0:(length(ages) * 12)) / 12
  len <- ifelse(age_grid >= amin, g$Linf + (g$L1 - g$Linf) * exp(-g$K * (age_grid - amin)), pmax(g$L1 * age_grid / amin, 1))
  w_kg <- par$length_weight$a * len^par$length_weight$b
  faa <- apply(rb$F_age, 1:2, mean); dimnames(faa) <- list(years, ages)
  res$species_F <- species_f(baa * b_share, faa, total_dead_catch(res), years)
  m_target <- switch(sp_cfg$altM_target, M.oldest_age = utils::tail(rb$M, 1), M.constant = stats::median(rb$M))
  res$alt_m <- lorenzen_from_weights(age_grid, w_kg, m_target, faa, st)

  # checks: recruitment carried through exactly; rebuilt vs reported SSB shown for information
  chk <- data.frame(year = years, rec_rep = rep$sr$rec, rec_rebuilt = rb$N[, 1, 1] + rb$N[, 1, 2],
                    ssb_rep = rep$sr$ssb, ssb_rebuilt = rb$ssb, ssb_ratio = rb$ssb / rep$sr$ssb)
  attr(chk, "pairs") <- list(recruitment = c("rec_rebuilt", "rec_rep"))
  res$checks <- chk
  res$ecopath <- ecopath_inputs(res, cfg$settings$base_year, cfg$settings$model_area_km2)
  res
}

#' Check one SS3_REP species' config. `add(severity, check, msg)` records problems.
validate_ss3rep_species <- function(sp, cfg, add) {
  root <- dirname(cfg$settings$data_dir)
  pp <- file.path(root, ss3_rep_params_path(sp))
  if (!file.exists(pp)) return(add("error", "params", paste("parameter file not found:", pp)))
  rep <- tryCatch(parse_ss3_rep(file.path(cfg$settings$data_dir, sp$file)), error = function(e) e)
  if (inherits(rep, "error")) return(add("error", "format", paste("could not read short report:", conditionMessage(rep))))
  par <- yaml::read_yaml(pp)
  fish <- rep$fleets$name[rep$fleets$fishing]
  cfg_fl <- cfg$fleets$bam_fleet[cfg$fleets$species_id == sp$species_id]
  miss <- setdiff(fish, cfg_fl); extra <- setdiff(cfg_fl, fish)
  if (length(miss)) add("error", "fleets", paste("fishing fleet(s) in the report but not fleets.csv:", paste(miss, collapse = ", ")))
  if (length(extra)) add("error", "fleets", paste("fleet(s) in fleets.csv but not the report:", paste(extra, collapse = ", ")))
  nodm <- setdiff(fish, names(par$discard_mortality))
  if (length(nodm)) add("error", "params", paste("no discard_mortality in the parameter file for:", paste(nodm, collapse = ", ")))
  ages <- sp$stanza_ages[[1]]
  if (sp$include && (length(ages) == 0 || ages[1] != 0 || is.unsorted(ages, strictly = TRUE) || max(ages) > max(unlist(par$ages))))
    add("error", "stanzas", "ewe_stanza_ages must start at 0, increase, and be <= the oldest age in the parameter file")
  add("warning", "provisional", "inputs are rebuilt from the short Stock Synthesis report (provisional)")
  invisible(TRUE)
}
