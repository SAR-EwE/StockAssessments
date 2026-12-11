# Relative abundance indices, their CVs, and selectivity summaries.

#' Index observations in long format: year, index, obs.
index_series <- function(bam, indices) {
  ix <- indices[indices$species_id == bam$id, ]
  ts <- year_rows(bam$dat$t.series, bam$years)
  out <- lapply(ix$bam_index, function(i) {
    obs <- bam_na(ts[[paste0("U.", i, ".ob")]])
    keep <- !is.na(obs)
    data.frame(year = bam$years[keep], index = paste0(bam$id, "_", i), obs = obs[keep],
               stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

#' Summarize a selectivity curve (vector by age, or year x age matrix
#' averaged over years): the value closest to 1 (selmax) and the first age
#' where it occurs, and on the ascending limb the values closest to 0.5 and
#' 0.95 and their ages.
selectivity_summary <- function(sel) {
  if (is.matrix(sel)) sel <- colMeans(sel, na.rm = TRUE)
  ages <- as.numeric(names(sel))
  i_max <- which.min(abs(1 - sel))
  asc <- sel[seq_len(i_max)]
  i50 <- which.min(abs(0.5 - asc))
  i95 <- which.min(abs(0.95 - asc))
  data.frame(Asel50 = ages[i50], Asel95 = ages[i95], Aselmax = ages[i_max],
             sel50 = unname(sel[i50]), sel95 = unname(sel[i95]), selmax = unname(sel[i_max]))
}

#' The stanza an index tracks: the stanza holding the most vulnerable
#' biomass, i.e. selectivity at age x mid-year biomass at age, with biomass
#' averaged over the years the index was observed. `sel` is a vector by age or
#' a year x age matrix (averaged over years), `baa` a year x age biomass matrix
#' with years as row names, `stanza` the stanza start age of each age.
#' Returns vb_stanza (e.g. "age4") and vb_share, that stanza's share of the
#' index's vulnerable biomass; NA when there is no selectivity.
vulnerable_stanza <- function(sel, baa, stanza, obs_years) {
  if (is.null(sel)) return(data.frame(vb_stanza = NA_character_, vb_share = NA_real_))
  if (is.matrix(sel) || is.data.frame(sel)) sel <- colMeans(as.matrix(sel), na.rm = TRUE)
  if (length(sel) != ncol(baa)) {
    stop("selectivity has ", length(sel), " ages but biomass at age has ", ncol(baa), call. = FALSE)
  }
  yrs <- intersect(as.character(obs_years), rownames(baa))
  if (length(yrs) == 0) yrs <- rownames(baa)
  b <- colMeans(as.matrix(baa)[yrs, , drop = FALSE], na.rm = TRUE)
  vb <- tapply(unname(sel) * b, stanza, sum)
  share <- vb / sum(vb)
  k <- which.max(share)
  data.frame(vb_stanza = paste0("age", names(share)[k]), vb_share = unname(share[k]))
}

#' Mid-year biomass at age (mt), years x ages.
bam_biomass_at_age <- function(bam) {
  naa <- as.matrix(bam$dat$N.age.mdyr)
  baa <- sweep(naa, MARGIN = 2, weight_at_age_mt(bam$dat$a.series), "*")
  rownames(baa) <- bam$years
  baa
}

#' One row per index: mean CV, selectivity summary, and the stanza holding
#' most of the index's vulnerable biomass.
index_summary <- function(bam, indices, cv_type = "weighted") {
  ix <- indices[indices$species_id == bam$id, ]
  ts <- year_rows(bam$dat$t.series, bam$years)
  cv_prefix <- if (cv_type == "weighted") "cv.U." else "cv.unwgted.U."
  baa <- bam_biomass_at_age(bam)
  out <- lapply(seq_len(nrow(ix)), function(j) {
    i <- ix$bam_index[j]
    cv <- mean(bam_na(ts[[paste0(cv_prefix, i)]]), na.rm = TRUE)
    obs_years <- bam$years[!is.na(bam_na(ts[[paste0("U.", i, ".ob")]]))]
    sel_name <- ix$selectivity[j]
    sel_age <- if (is.na(sel_name)) NULL else bam$dat$sel.age[[sel_name]]
    sel <- if (is.null(sel_age)) {
      data.frame(Asel50 = NA, Asel95 = NA, Aselmax = NA, sel50 = NA, sel95 = NA, selmax = NA)
    } else {
      selectivity_summary(sel_age)
    }
    cbind(data.frame(index = paste0(bam$id, "_", i), selectivity = sel_name, cv = cv,
                     stringsAsFactors = FALSE), sel,
          vulnerable_stanza(sel_age, baa, bam$stanza, obs_years))
  })
  do.call(rbind, out)
}
