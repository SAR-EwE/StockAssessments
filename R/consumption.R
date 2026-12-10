# Assessment-derived consumption (Q/B) for each species' leading (oldest)
# EwE stanza:
#
#   Q/B = P/B / GE,   P/B = Z of the leading stanza in the base year
#
# GE (gross efficiency, P/Q) comes from three life-history rules set in
# config/settings.yml (consumption:) and each species' lifestyle in
# config/consumption.csv:
#   1. growth:    base GE rising linearly with the assessment's von Bertalanffy K
#   2. lifestyle: multiplier for active swimmers (pelagic, benthopelagic)
#   3. longevity: multiplier when the leading stanza's M is low (long-lived)
# In multi-stanza groups EwE takes Q/B for the leading stanza only and
# derives the younger stanzas from growth, so only that stanza is reported.
# QB_low and QB_high bracket Q/B for GE x (1 + ge_range) and GE x (1 - ge_range).

read_consumption_config <- function(path = "config/consumption.csv") {
  x <- read_csv_config(path)
  if (anyDuplicated(x$species_id)) stop(path, ": duplicated species_id", call. = FALSE)
  x
}

#' Base GE from growth: linear in von Bertalanffy K between (k_low, ge_low)
#' and (k_high, ge_high), held at the end values outside that range.
ge_growth_linear <- function(K, g) {
  stats::approx(c(g$k_low, g$k_high), c(g$ge_low, g$ge_high), xout = K, rule = 2)$y
}

#' GE for one species from the rules. Returns the parts and the product.
ge_from_rules <- function(K, M, lifestyle, rules) {
  ge_growth <- ge_growth_linear(K, rules$ge_growth)
  m_life <- rules$lifestyle_multiplier[[lifestyle]]
  if (is.null(m_life)) stop("unknown lifestyle '", lifestyle, "'", call. = FALSE)
  long_lived <- !is.na(M) && M < rules$long_lived$m_max
  m_long <- if (long_lived) rules$long_lived$multiplier else 1
  list(ge_growth = ge_growth, lifestyle_multiplier = m_life, long_lived = long_lived,
       longevity_multiplier = m_long, GE = ge_growth * m_life * m_long)
}

#' One row per species: leading stanza, P/B (Z), GE and its parts, Q/B, and
#' the consumption it implies at the base-year biomass.
consumption_estimates <- function(results, cfg) {
  rules <- cfg$settings$consumption
  by <- cfg$settings$base_year
  hw <- if (is.null(rules$z_window_half_width)) 2 else rules$z_window_half_width
  rng <- if (is.null(rules$ge_range)) 0.25 else rules$ge_range
  rows <- lapply(results, function(r) {
    eco <- r$ecopath[r$ecopath$stanza != "total", ]
    lead <- colnames(r$B)[ncol(r$B)]
    e <- eco[eco$stanza == lead, ]
    ms <- stats::setNames(r$multistanza$val, r$multistanza$par)
    life <- cfg$consumption$lifestyle[cfg$consumption$species_id == r$id]
    ge <- ge_from_rules(ms[["vbK"]], e$M, life, rules)
    yrs <- as.numeric(rownames(r$Z))
    win <- yrs >= by - hw & yrs <= by + hw
    z_mean <- mean(r$Z[win, lead])
    data.frame(
      species_id = r$id, common_name = r$common_name, leading_stanza = lead,
      stanza_ages = paste0(sub("^age", "", lead), "+"),
      base_year = by,
      vbK = ms[["vbK"]], Winf_kg = ms[["Winf"]] / 2.2046226,
      M_leading = e$M, F_leading = e$F,
      PB_Z = e$Z,
      lifestyle = life,
      ge_growth = ge$ge_growth, lifestyle_multiplier = ge$lifestyle_multiplier,
      long_lived = ge$long_lived, longevity_multiplier = ge$longevity_multiplier,
      GE = ge$GE,
      QB = e$Z / ge$GE,
      QB_low = e$Z / (ge$GE * (1 + rng)),
      QB_high = e$Z / (ge$GE * (1 - rng)),
      ge_range = rng,
      z_window = sprintf("%d-%d", by - hw, by + hw),
      PB_Z_window_mean = z_mean,
      QB_Z_window_mean = z_mean / ge$GE,
      biomass_t_km2 = e$biomass_t_km2,
      consumption_t_km2_yr = e$biomass_t_km2 * e$Z / ge$GE,
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}
