# Provisional rebuild from a short Stock Synthesis report (king mackerel,
# SEDAR 38 update): recruitment is carried through exactly, rebuilt SSB stays
# close to the reported SSB, and the outputs are complete.

cfg <- load_config(repo_root)
rep_ids <- cfg$species$species_id[cfg$species$model == "SS3_REP" & cfg$species$include]

for (id in rep_ids) {
  r <- process_species(id, cfg)

  test_that(paste(id, "- recruitment is carried through exactly"), {
    expect_lt(check_max_rel_diff(r$checks)[["recruitment"]], 1e-10)
  })

  test_that(paste(id, "- rebuilt SSB stays within 15% of the reported SSB"), {
    expect_true(all(r$checks$ssb_ratio > 0.85 & r$checks$ssb_ratio < 1.15))
  })

  test_that(paste(id, "- outputs are complete and marked provisional"), {
    expect_true(all(is.finite(r$B)) && all(r$B > 0))
    expect_true(all(is.finite(r$F)) && all(r$F >= 0))
    expect_true(grepl("provisional", r$units$status))
    expect_true(!is.null(r$ecopath) && "total" %in% r$ecopath$stanza)
    expect_setequal(unique(r$catch_fleet$bam_fleet), cfg$fleets$bam_fleet[cfg$fleets$species_id == id])
  })
}

test_that("parse_ss3_rep reads the king mackerel short report", {
  rep <- parse_ss3_rep(file.path(cfg$settings$data_dir, "bam_rdats/KMACK_SEDAR38_update.rep"))
  expect_equal(range(rep$sr$year), c(1900, 2017))
  expect_equal(colnames(rep$Fm), c("HL", "GN", "Shrimp", "HB", "CP", "TOURN"))
  expect_equal(round(as.numeric(rep$virg$ssb)), 8130)
})
