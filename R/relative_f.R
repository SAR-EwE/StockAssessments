# One fishing mortality series per species, for driving species-specific
# fleet effort in Ecosim.
#
#   f <- species_f(baa, faa, catch_mt, years)      # in each process_species*()
#   rel <- relative_f(tables$species_F, ref_year)   # scaled to 1 in ref_year
#
# F is the exploitation rate on the vulnerable biomass: total dead catch
# (landings + dead discards, all fleets) over the mid-year biomass that the
# fishery selects. The year's combined selectivity is total F at age over its
# largest value, so changes in fleet mix and selectivity over time carry
# through. F_apical (the largest F at age, the model's fully selected F; BAM
# F.full) is kept for comparison.

#' Species F by year from year x age matrices of mid-year biomass (mt) and
#' total F at age, and total dead catch (mt) by year.
species_f <- function(baa, faa, catch_mt, years) {
  baa <- as.matrix(baa)
  faa <- as.matrix(faa)
  if (!identical(dim(baa), dim(faa))) stop("species_f: biomass and F at age differ in size", call. = FALSE)
  if (nrow(baa) != length(years) || length(catch_mt) != length(years)) {
    stop("species_f: years, biomass and catch differ in length", call. = FALSE)
  }
  f_apical <- apply(faa, 1, function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE))
  sel <- faa / f_apical
  sel[!is.finite(sel)] <- 0
  vb <- rowSums(baa * sel, na.rm = TRUE)
  vb[vb <= 0] <- NA
  f <- ifelse(!is.na(catch_mt) & catch_mt == 0, 0, catch_mt / vb)
  data.frame(year = years, catch_mt = catch_mt, vuln_biomass_mt = vb, F = f, F_apical = f_apical)
}

#' Total dead catch (landings + dead discards, mt) by year from the stanza matrices.
total_dead_catch <- function(res) {
  d <- res$discards
  d[is.na(d)] <- 0
  unname(rowSums(res$landings + d))
}

#' Add F_rel and F_apical_rel: each species' F divided by its value in
#' `ref_year` (1 in that year). A species with no fishing in `ref_year` is
#' scaled to its first year with F > 0 after it (the ref_year column says which).
relative_f <- function(sf, ref_year) {
  if (is.null(sf) || nrow(sf) == 0) return(sf)
  out <- lapply(split(sf, sf$species_id), function(d) {
    d <- d[order(d$year), ]
    ok <- which(d$year >= ref_year & is.finite(d$F) & d$F > 0)
    if (length(ok) == 0) {
      warning(d$species_id[1], ": no F > 0 in or after ", ref_year, "; relative F left blank", call. = FALSE)
      d$ref_year <- NA_real_
      d$F_rel <- d$F_apical_rel <- NA_real_
      return(d)
    }
    r <- ok[1]
    d$ref_year <- d$year[r]
    d$F_rel <- d$F / d$F[r]
    d$F_apical_rel <- d$F_apical / d$F_apical[r]
    d
  })
  out <- do.call(rbind, out)
  out <- out[order(match(out$species_id, unique(sf$species_id)), out$year), ]
  rownames(out) <- NULL
  out
}

#' Relative F in the EwE time-series layout: one FishingEffort series per
#' species (<id>_Frel_S<sedar>), weight 1, pool code = the EwE fleet number in
#' config/species.csv ewe_effort_fleet (blank until set). Scaled to 1 in the
#' first year; the last value is carried forward to the last year.
ecosim_relative_f <- function(tables, cfg) {
  s <- cfg$settings
  tcfg <- s$ecosim_timeseries
  rf <- tables$species_F
  first <- ecosim_first_year(cfg)
  last <- if (is.null(tcfg$last_year)) max(tables$stanza_timeseries$year, tables$indices$year) else tcfg$last_year
  years <- seq(first, last)
  ids <- unique(rf$species_id)
  sedar <- cfg$fleets$sedar[match(ids, cfg$fleets$species_id)]
  fleet <- cfg$species$ewe_effort_fleet[match(ids, cfg$species$species_id)]
  vals <- vapply(ids, function(id) {
    d <- rf[rf$species_id == id, ]
    carry_forward(d$F_rel[match(years, d$year)])
  }, numeric(length(years)))
  vals <- matrix(vals, nrow = length(years))
  key <- data.frame(title = paste0(ids, "_Frel_S", sedar), weight = 1, pool = as.integer(fleet),
                    pool2 = NA_integer_, type = "FishingEffort", species_id = ids,
                    ref_year = rf$ref_year[match(ids, rf$species_id)], stringsAsFactors = FALSE)
  dimnames(vals) <- list(years, key$title)
  if (anyNA(key$pool)) {
    message("Relative F: no ewe_effort_fleet in config/species.csv for ",
            paste(ids[is.na(key$pool)], collapse = ", "), "; pool code left blank")
  }
  list(key = key, values = vals)
}
