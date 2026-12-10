# Consumption (Q/B) of the leading stanza: Q/B = Z / GE, GE from the rules
# in settings.yml and the lifestyle in config/consumption.csv.

cfg <- load_config(repo_root)
rules <- cfg$settings$consumption

test_that("GE rules pick the growth class and apply the multipliers", {
  expect_equal(ge_from_rules(0.60, 0.40, "pelagic", rules)$GE, 0.15 * 0.5)
  expect_equal(ge_from_rules(0.30, 0.40, "demersal", rules)$GE, 0.15)
  expect_equal(ge_from_rules(0.20, 0.15, "demersal", rules)$GE, 0.125 * 0.8)
  expect_equal(ge_from_rules(0.09, 0.14, "benthopelagic", rules)$GE, 0.10 * 0.75 * 0.8)
  expect_error(ge_from_rules(0.2, 0.3, "nektonic", rules), "unknown lifestyle")
})

test_that("every included species has a valid lifestyle", {
  ids <- cfg$species$species_id[cfg$species$include]
  life <- cfg$consumption$lifestyle[match(ids, cfg$consumption$species_id)]
  expect_false(anyNA(life))
  expect_true(all(life %in% names(rules$lifestyle_multiplier)))
})

test_that("Q/B is Z of the oldest stanza divided by GE", {
  ids <- c("BSB", "MUTSN", "KMACK")
  res <- lapply(ids, process_species, cfg = cfg)
  ce <- consumption_estimates(res, cfg)
  expect_equal(ce$species_id, ids)
  for (i in seq_along(res)) {
    r <- res[[i]]
    lead <- colnames(r$B)[ncol(r$B)]
    e <- r$ecopath[r$ecopath$stanza == lead, ]
    expect_equal(ce$leading_stanza[i], lead)
    expect_equal(ce$PB_Z[i], e$Z)
    expect_equal(ce$QB[i], e$Z / ce$GE[i])
    expect_equal(ce$consumption_t_km2_yr[i], e$biomass_t_km2 * ce$QB[i])
  }
  expect_true(all(ce$GE > 0 & ce$GE < 0.3))
})
