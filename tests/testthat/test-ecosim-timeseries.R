# Ecosim time series (output/ecosim_timeseries.csv): series, pool codes,
# types, weights and the EwE CSV layout.

cfg <- load_config(repo_root)

test_that("vulnerable_stanza picks the stanza with the most selected biomass", {
  baa <- matrix(c(10, 5, 2, 1,
                  10, 5, 2, 1), nrow = 2, byrow = TRUE, dimnames = list(c(2000, 2001), 0:3))
  stanza <- c(0, 1, 1, 3)
  # dome on age 1: age1 stanza (ages 1-2)
  v <- vulnerable_stanza(c(0, 1, 0.5, 0), baa, stanza, 2000:2001)
  expect_equal(v$vb_stanza, "age1")
  expect_equal(v$vb_share, 1)
  # flat selectivity: age 0 holds most biomass
  v <- vulnerable_stanza(rep(1, 4), baa, stanza, 2000)
  expect_equal(v$vb_stanza, "age0")
  expect_equal(v$vb_share, 10 / 18)
  # year x age selectivity is averaged over years
  sel <- rbind(c(0, 0, 0, 1), c(0, 0, 0, 1))
  expect_equal(vulnerable_stanza(sel, baa, stanza, 2000)$vb_stanza, "age3")
  expect_true(is.na(vulnerable_stanza(NULL, baa, stanza, 2000)$vb_stanza))
  expect_error(vulnerable_stanza(c(1, 1), baa, stanza, 2000), "ages")
})

test_that("ecosim_stanzas orders the stanzas youngest to oldest", {
  expect_equal(ecosim_stanzas(c("age4", "age0", "age1", "age4")), c("age0", "age1", "age4"))
  expect_equal(ecosim_stanzas("age0"), "age0")
  expect_equal(ecosim_stanzas(c("age10", "age5", "age1")), c("age1", "age5", "age10"))
})

test_that("every included species stanza maps to a group in the EwE groups file", {
  pools <- ecosim_pool_codes(cfg)
  for (id in cfg$species$species_id[cfg$species$include]) {
    stz <- paste0("age", cfg$species$stanza_ages[[match(id, cfg$species$species_id)]])
    p <- pools[pools$species_id == id, ]
    expect_setequal(p$stanza, stz)
    expect_false(anyNA(p$pool), info = id)
  }
  expect_false(anyDuplicated(pools$pool) > 0)
})

ids <- c("GAG", "GTF", "SMACK", "MUTSN")
res <- lapply(ids, process_species, cfg = cfg)
names(res) <- ids
tabs <- combine_results(res, cfg)
ts <- ecosim_timeseries(tabs, cfg)
k <- ts$key
area <- cfg$settings$model_area_km2
groups <- read_ewe_groups_file(file.path(cfg$settings$data_dir, cfg$settings$ecosim_timeseries$groups_file))
pool <- function(name) groups$pool[groups$group_name == name]
val <- function(title, year) ts$values[as.character(year), title]
st <- tabs$stanza_timeseries
row_of <- function(id, stanza, year) st[st$species_id == id & st$stanza == stanza & st$year == year, ]

test_that("stanza biomass, F and catch series match stanza_timeseries", {
  r <- row_of("GAG", "age5", 1995)
  expect_equal(val("GAG_age5_B_S71", 1995), r$biomass_mt / area)
  expect_equal(val("GAG_age5_F_S71", 1995), r$F)
  expect_equal(val("GAG_age5_C_S71", 1995), (r$landings_mt + r$discards_mt) / area)
  r1 <- row_of("GAG", "age1", 2000)
  expect_equal(val("GAG_age1_B_S71", 2000), r1$biomass_mt / area)
  expect_equal(val("GAG_age1_C_S71", 2000), (r1$landings_mt + r1$discards_mt) / area)
  # single-stanza species: no stanza in the title
  expect_equal(val("GTF_B_S82", 1995), row_of("GTF", "age0", 1995)$biomass_mt / area)
})

test_that("types and pool codes follow the stanza layout", {
  type <- setNames(k$type, k$title)
  pl <- setNames(k$pool, k$title)
  expect_equal(unname(type[c("GAG_age5_B_S71", "GAG_age1_B_S71")]), c("BiomassAbs", "BiomassRel"))
  expect_equal(unname(type[c("GAG_age5_C_S71", "GAG_age1_C_S71")]), c("Catches", "CatchesRel"))
  expect_equal(unname(type[c("GAG_age5_F_S71", "GAG_age1_F_S71")]), rep("FishingMortality", 2))
  expect_equal(unname(pl["GAG_age5_B_S71"]), pool("Gag 5+"))
  expect_equal(unname(pl["GAG_age1_F_S71"]), pool("Gag 1-4"))
  expect_equal(unname(pl["GTF_B_S82"]), pool("Gray Triggerfish"))
  expect_equal(unname(pl["SMACK_age1_B_S78"]), pool("Spanish Mackerel 1+"))
  # age-0 series only where the assessment has age-0 fish (SMACK, not GAG/MUTSN)
  expect_equal(unname(pl["SMACK_age0_B_S78"]), pool("Spanish Mackerel 0"))
  expect_equal(unname(type[c("SMACK_age0_B_S78", "SMACK_age0_C_S78", "SMACK_age0_F_S78")]),
               c("BiomassRel", "CatchesRel", "FishingMortality"))
  expect_false(any(k$stanza == "age0" & k$source != "index" & k$species_id %in% c("GAG", "MUTSN")))
  expect_equal(unname(type["SMACK_age1_B_S78"]), "BiomassAbs")
  expect_equal(unname(pl["SMACK_YOY"]), pool("Spanish Mackerel 0"))
  expect_equal(unname(pl["MUTSN_FIM_YOY"]), pool("Mutton Snapper 0"))
  # one BiomassAbs per species
  expect_equal(sum(k$type == "BiomassAbs"), length(ids))
})

test_that("index series carry the observations, 1/CV weights and their stanza", {
  ix <- tabs$index_summary
  gi <- k[k$source == "index" & k$species_id == "GAG", ]
  expect_setequal(gi$title, ix$index[ix$species_id == "GAG"])
  expect_equal(gi$weight, 1 / ix$cv[match(gi$title, ix$index)])
  expect_true(all(gi$type == "BiomassRel"))
  expect_equal(gi$stanza, ix$vb_stanza[match(gi$title, ix$index)])
  o <- tabs$indices[tabs$indices$index == "GAG_HB" & tabs$indices$year == 2000, ]
  expect_equal(val("GAG_HB", 2000), o$obs)
  # stanza biomass weight = mean index weight of the species
  expect_equal(k$weight[k$title == "GAG_age5_B_S71"], mean(gi$weight))
  expect_equal(k$weight[k$title == "GAG_age5_C_S71"], 1)
})

test_that("carry_forward fills later missing years with the last value", {
  expect_equal(carry_forward(c(NA, 1, NA, 2, NA, NA)), c(NA, 1, 1, 2, 2, 2))
  expect_equal(carry_forward(c(NA, NA)), c(NA, NA))
  expect_equal(carry_forward(c(0, NA)), c(0, 0))
})

test_that("F is carried forward; index, biomass and catch gaps stay missing", {
  yrs <- as.numeric(rownames(ts$values))
  f <- ts$values[, "MUTSN_age4_F_S79"]
  last_f <- max(st$year[st$species_id == "MUTSN"])
  if (last_f < max(yrs)) {
    expect_true(all(f[yrs > last_f] == f[yrs == last_f]))
    expect_true(all(is.na(ts$values[yrs > last_f, "MUTSN_age4_B_S79"])))
    expect_true(all(is.na(ts$values[yrs > last_f, "MUTSN_age4_C_S79"])))
  }
  expect_false(anyNA(ts$values[, k$type == "FishingMortality"]))
  # SMACK YOY ends in 2019
  expect_true(all(is.na(ts$values[yrs > 2019, "SMACK_YOY"])))
})

test_that("series with no data in the years are left out", {
  res_bsb <- list(BSB = process_species("BSB", cfg))
  tb <- combine_results(res_bsb, cfg)
  tsb <- expect_message(ecosim_timeseries(tb, cfg), "BSB_Mbft")
  expect_true("BSB_Mbft" %in% tsb$dropped)
  expect_false("BSB_Mbft" %in% tsb$key$title)
  # the species' biomass weight uses only the indices in the file
  kept <- tsb$key[tsb$key$source == "index", ]
  expect_equal(tsb$key$weight[tsb$key$title == "BSB_age4_B_S76"], mean(kept$weight))
})

test_that("the CSV has the EwE header rows and blank missing values", {
  path <- tempfile(fileext = ".csv")
  write_ecosim_timeseries(ts, path)
  x <- utils::read.csv(path, header = FALSE, stringsAsFactors = FALSE, colClasses = "character")
  expect_equal(x$V1[1:5], c("Title", "Weight", "Pool code", "Pool code 2", "Type"))
  expect_equal(unlist(x[1, -1], use.names = FALSE), k$title)
  expect_equal(as.numeric(unlist(x[3, -1])), k$pool)
  expect_true(all(unlist(x[4, -1]) == ""))
  yrs <- as.numeric(x$V1[-(1:5)])
  expect_equal(yrs, seq(cfg$settings$ecosim_timeseries$first_year, max(c(st$year, tabs$indices$year))))
  j <- which(k$title == "SMACK_YOY") + 1
  expect_true(all(x[-(1:5), j][yrs > 2019] == ""))
  expect_equal(as.numeric(x[-(1:5), which(k$title == "GAG_age5_B_S71") + 1][yrs == 1995]),
               signif(val("GAG_age5_B_S71", 1995), 7))
})
