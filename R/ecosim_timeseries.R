# Ecosim time series in the EwE time-series CSV layout.
#
#   ts <- ecosim_timeseries(tables, cfg)    # tables from combine_results()
#   write_ecosim_timeseries(ts, "output/ecosim_timeseries.csv")
#
# The file has five header rows (Title, Weight, Pool code, Pool code 2, Type)
# and then one row per year, one column per series. The series and their
# types and weights are described in config/settings.yml (ecosim_timeseries).

#' Read the EwE model's group list (columns num and Group name) as pool, group_name.
read_ewe_groups_file <- function(path) {
  if (!file.exists(path)) stop("EwE groups file not found: ", path, call. = FALSE)
  g <- utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE, strip.white = TRUE)
  names(g) <- tolower(trimws(names(g)))
  if (!all(c("num", "group name") %in% names(g))) {
    stop(path, ": expected columns 'num' and 'Group name'", call. = FALSE)
  }
  data.frame(pool = as.integer(g$num), group_name = trimws(g[["group name"]]), stringsAsFactors = FALSE)
}

#' config/ewe_groups.csv with each group's pool code from the groups file.
ecosim_pool_codes <- function(cfg) {
  tcfg <- cfg$settings$ecosim_timeseries
  pools <- read_ewe_groups_file(file.path(cfg$settings$data_dir, tcfg$groups_file))
  g <- cfg$ewe_groups
  g$pool <- pools$pool[match(g$group_name, pools$group_name)]
  bad <- unique(g$group_name[is.na(g$pool) & !is.na(g$group_name)])
  if (length(bad)) {
    stop("config/ewe_groups.csv group_name(s) not in ", tcfg$groups_file, ": ",
         paste(bad, collapse = ", "), call. = FALSE)
  }
  g
}

#' Stanzas that get biomass, catch and F series: every stanza in the stanza
#' time series, youngest to oldest; the last is the leading stanza. An age-0
#' stanza is there only when the assessment has age-0 fish (black sea bass,
#' Spanish and king mackerel); most assessments start at age 1.
ecosim_stanzas <- function(stanzas) {
  stanzas <- unique(stanzas)
  stanzas[order(as.numeric(sub("^age", "", stanzas)))]
}

#' First year of the Ecosim time series: ecosim_timeseries first_year in
#' settings.yml, or base_year when that is blank.
ecosim_first_year <- function(cfg) {
  y <- cfg$settings$ecosim_timeseries$first_year
  if (is.null(y)) cfg$settings$base_year else y
}

#' Carry the last non-missing value forward over later missing years
#' (years before the first value stay NA).
carry_forward <- function(x) {
  ok <- which(!is.na(x))
  if (length(ok) == 0) return(x)
  idx <- cumsum(!is.na(x))
  out <- x
  out[idx > 0] <- x[ok][idx[idx > 0]]
  out
}

#' Build the Ecosim time series from the combined output tables.
#'
#' Returns list(key, values, dropped): `key` has one row per series (title,
#' weight, pool, pool2, type, species_id, stanza, group_name, source, and for
#' indices the stanza rule used); `values` is a year x series matrix with NA
#' where a series has no value, except that F is carried forward from its last
#' value; `dropped` names the indices with no observations in the years.
ecosim_timeseries <- function(tables, cfg) {
  s <- cfg$settings
  tcfg <- s$ecosim_timeseries
  area <- s$model_area_km2
  pools <- ecosim_pool_codes(cfg)
  st <- tables$stanza_timeseries
  obs <- tables$indices
  ix <- tables$index_summary
  ids <- unique(st$species_id)

  first <- ecosim_first_year(cfg)
  last <- if (is.null(tcfg$last_year)) max(c(st$year, obs$year)) else tcfg$last_year
  years <- seq(first, last)

  pool_of <- function(id, stanza) {
    p <- pools[pools$species_id == id & pools$stanza == stanza, ]
    if (nrow(p) != 1 || is.na(p$pool)) {
      stop("No EwE group for ", id, " ", stanza, " in config/ewe_groups.csv", call. = FALSE)
    }
    p
  }
  sedar <- function(id) cfg$fleets$sedar[match(id, cfg$fleets$species_id)]

  keys <- list()
  vals <- list()
  dropped <- character(0)
  add <- function(title, weight, id, stanza, type, source, yr, v, rule = NA_character_, share = NA_real_) {
    v <- v[match(years, yr)]
    v[!is.finite(v)] <- NA
    if (all(is.na(v))) {
      dropped <<- c(dropped, title)
      return(invisible(FALSE))
    }
    if (type == "FishingMortality") v <- carry_forward(v)
    p <- pool_of(id, stanza)
    keys[[length(keys) + 1]] <<- data.frame(
      title = title, weight = weight, pool = p$pool, pool2 = NA_integer_, type = type,
      species_id = id, stanza = stanza, group_name = p$group_name, source = source,
      stanza_rule = rule, vb_share = share, stringsAsFactors = FALSE)
    vals[[length(vals) + 1]] <<- v
    invisible(TRUE)
  }

  # index weights (1 / mean CV) and stanzas
  if (!is.null(ix) && nrow(ix) > 0) {
    ix$weight <- ifelse(is.finite(1 / ix$cv), 1 / ix$cv, 1)
    cfg_key <- paste0(cfg$indices$species_id, "_", cfg$indices$bam_index)
    ov <- cfg$indices$ewe_stanza[match(ix$index, cfg_key)]
    ix$ewe_stanza <- ifelse(is.na(ov), ix$vb_stanza, ov)
    ix$stanza_rule <- ifelse(is.na(ov), "vulnerable biomass", "indices.csv ewe_stanza")
  }
  # mean weight of the species' indices that are in the file (1 if none)
  sp_weight <- function(id) {
    w <- unlist(lapply(keys, function(k) if (k$source == "index" && k$species_id == id) k$weight))
    if (length(w)) mean(w) else 1
  }
  stz_of <- function(id) ecosim_stanzas(st$stanza[st$species_id == id])
  sname <- function(id, stanza, code) {
    paste0(id, if (length(stz_of(id)) > 1) paste0("_", stanza), "_", code, "_S", sedar(id))
  }
  rows <- function(id, stanza) {
    d <- st[st$species_id == id & st$stanza == stanza, ]
    d[order(d$year), ]
  }

  # 1. relative abundance indices
  for (id in ids) {
    if (is.null(ix)) break
    for (j in which(ix$species_id == id)) {
      if (is.na(ix$ewe_stanza[j])) {
        warning(ix$index[j], ": no selectivity and no ewe_stanza in config/indices.csv; left out of the Ecosim time series",
                call. = FALSE)
        next
      }
      o <- obs[obs$index == ix$index[j], ]
      add(ix$index[j], ix$weight[j], id, ix$ewe_stanza[j], "BiomassRel", "index", o$year, o$obs,
          ix$stanza_rule[j], if (ix$stanza_rule[j] == "vulnerable biomass") ix$vb_share[j] else NA_real_)
    }
  }
  # 2-3. stanza biomass: younger stanzas relative, leading stanza absolute
  for (id in ids) {
    stz <- stz_of(id)
    for (k in seq_along(stz)) {
      d <- rows(id, stz[k])
      lead <- k == length(stz)
      if (!lead) add(sname(id, stz[k], "B"), sp_weight(id), id, stz[k], "BiomassRel", "stanza biomass",
                     d$year, d$biomass_mt / area)
    }
  }
  for (id in ids) {
    stz <- stz_of(id)
    d <- rows(id, stz[length(stz)])
    add(sname(id, stz[length(stz)], "B"), sp_weight(id), id, stz[length(stz)], "BiomassAbs", "stanza biomass",
        d$year, d$biomass_mt / area)
  }
  # 4. fishing mortality
  for (id in ids) {
    for (stanza in stz_of(id)) {
      d <- rows(id, stanza)
      add(sname(id, stanza, "F"), 1, id, stanza, "FishingMortality", "stanza F", d$year, d$F)
    }
  }
  # 5. catch (landings + dead discards): leading stanza absolute, younger relative
  for (id in ids) {
    stz <- stz_of(id)
    for (k in seq_along(stz)) {
      d <- rows(id, stz[k])
      catch <- d$landings_mt + ifelse(is.na(d$discards_mt), 0, d$discards_mt)
      add(sname(id, stz[k], "C"), 1, id, stz[k], if (k == length(stz)) "Catches" else "CatchesRel",
          "stanza landings + dead discards", d$year, catch / area)
    }
  }

  if (length(dropped)) {
    message("Ecosim time series: no data in ", first, "-", last, ", left out: ", paste(dropped, collapse = ", "))
  }
  key <- do.call(rbind, keys)
  if (anyDuplicated(key$title)) {
    stop("Duplicated Ecosim series title(s): ", paste(unique(key$title[duplicated(key$title)]), collapse = ", "), call. = FALSE)
  }
  values <- do.call(cbind, vals)
  dimnames(values) <- list(years, key$title)
  list(key = key, values = values, dropped = dropped)
}

#' Write the series in the EwE time-series CSV layout. Missing values (NA, or
#' years outside a series) are left blank.
write_ecosim_timeseries <- function(ts, path) {
  k <- ts$key
  num <- function(x) ifelse(is.na(x), "", as.character(signif(x, 7)))
  v <- ts$values
  lines <- c(
    paste(c("Title", k$title), collapse = ","),
    paste(c("Weight", num(k$weight)), collapse = ","),
    paste(c("Pool code", num(k$pool)), collapse = ","),
    paste(c("Pool code 2", num(k$pool2)), collapse = ","),
    paste(c("Type", k$type), collapse = ","),
    vapply(seq_len(nrow(v)), function(i) paste(c(rownames(v)[i], num(v[i, ])), collapse = ","), character(1))
  )
  writeLines(lines, path)
  invisible(path)
}
