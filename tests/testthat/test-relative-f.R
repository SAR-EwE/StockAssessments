# Species F (catch / vulnerable biomass) and the relative F series
# (output/species_F.csv, output/ecosim_relative_F.csv).

cfg <- load_config(repo_root)

test_that("species_f divides catch by biomass weighted by the year's selectivity", {
  baa <- matrix(c(100, 50, 20,
                  100, 50, 20,
                  100, 50, 20), nrow = 3, byrow = TRUE)
  faa <- matrix(c(0.1, 0.2, 0.2,     # selectivity 0.5, 1, 1
                  0.0, 0.0, 0.4,     # only the oldest age fished
                  0.0, 0.0, 0.0),    # no fishing
                nrow = 3, byrow = TRUE)
  f <- species_f(baa, faa, c(24, 4, 0), 2000:2002)
  expect_equal(f$vuln_biomass_mt, c(50 + 50 + 20, 20, NA))
  expect_equal(f$F, c(24 / 120, 4 / 20, 0))
  expect_equal(f$F_apical, c(0.2, 0.4, 0))
  expect_error(species_f(baa, faa[, 1:2], c(1, 1, 1), 2000:2002), "size")
  expect_error(species_f(baa, faa, c(1, 1), 2000:2002), "length")
})

test_that("relative_f is 1 in the reference year, or the first fished year after it", {
  sf <- data.frame(species_id = rep(c("A", "B"), each = 3), year = rep(1994:1996, 2),
                   F = c(0.1, 0.2, 0.4, 0.3, 0, 0.6), F_apical = c(1, 2, 4, 3, 0, 6))
  r <- relative_f(sf, 1995)
  a <- r[r$species_id == "A", ]
  expect_equal(a$F_rel, c(0.5, 1, 2))
  expect_equal(a$F_apical_rel, c(0.5, 1, 2))
  expect_equal(unique(a$ref_year), 1995)
  b <- r[r$species_id == "B", ]
  expect_equal(unique(b$ref_year), 1996)
  expect_equal(b$F_rel, c(0.5, 0, 1))
  expect_equal(r$species_id, sf$species_id)
})

ids <- c("GAG", "GTF", "MUTSN", "KMACK")
res <- lapply(ids, process_species, cfg = cfg)
names(res) <- ids
tabs <- combine_results(res, cfg)
sf <- tabs$species_F
first <- ecosim_first_year(cfg)

test_that("species F uses all dead catch and stays close to the model's apical F", {
  for (r in res) {
    d <- sf[sf$species_id == r$id, ]
    expect_equal(d$year, as.numeric(rownames(r$B)), info = r$id)
    expect_equal(d$catch_mt, total_dead_catch(r), info = r$id)
    # vulnerable biomass is part of the total biomass
    expect_true(all(d$vuln_biomass_mt <= rowSums(r$B) * (1 + 1e-9), na.rm = TRUE), info = r$id)
    expect_equal(d$F_rel[d$year == first], 1, info = r$id)
    # mutton snapper's catch is cut to the South Atlantic fleet by fleet, so it
    # tracks the stock-wide apical F less closely
    if (r$id != "MUTSN") expect_gt(cor(d$F, d$F_apical, use = "complete.obs"), 0.95, label = r$id)
  }
  # BAM: F_apical is the rdat's F.full
  bam <- read_bam(cfg$species[cfg$species$species_id == "GAG", ], cfg$settings$data_dir)
  expect_equal(sf$F_apical[sf$species_id == "GAG"],
               unname(year_rows(bam$dat$t.series, bam$years)$F.full), tolerance = 1e-6)
})

test_that("ecosim_relative_f writes one FishingEffort series per species, 1 in the first year", {
  e <- ecosim_relative_f(tabs, cfg)
  expect_equal(e$key$title, c("GAG_Frel_S71", "GTF_Frel_S82", "MUTSN_Frel_S79", "KMACK_Frel_S38"))
  expect_true(all(e$key$type == "FishingEffort"))
  expect_true(all(e$key$weight == 1))
  expect_equal(unname(e$values[as.character(first), ]), rep(1, length(ids)))
  expect_equal(as.numeric(rownames(e$values))[1], first)
  # carried forward past the assessment's last year (GAG ends in 2019)
  g <- sf[sf$species_id == "GAG", ]
  expect_equal(e$values["2023", "GAG_Frel_S71"], g$F_rel[g$year == max(g$year)])
  expect_false(anyNA(e$values))

  # pool code from config/species.csv ewe_effort_fleet
  cfg2 <- cfg
  cfg2$species$ewe_effort_fleet[cfg2$species$species_id == "GAG"] <- 7L
  e2 <- ecosim_relative_f(tabs, cfg2)
  expect_equal(e2$key$pool[e2$key$title == "GAG_Frel_S71"], 7L)

  path <- tempfile(fileext = ".csv")
  write_ecosim_timeseries(e2, path)
  lines <- readLines(path)
  expect_equal(lines[5], paste(c("Type", rep("FishingEffort", length(ids))), collapse = ","))
  expect_equal(strsplit(lines[3], ",")[[1]][2], "7")
  expect_equal(lines[6], paste(c(first, rep(1, length(ids))), collapse = ","))
})
