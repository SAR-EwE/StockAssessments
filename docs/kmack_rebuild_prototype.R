# Usage (from repo root): Rscript docs/kmack_rebuild_prototype.R data/bam_rdats/KMACK_SEDAR38_update.rep <SEDAR38U report text from pdftotext -layout> <out_dir> 0.5 TRUE 1
# Args after out_dir: spawning fraction of year, apply size-limit retention, age at which L = 21 cm. Prototype only; not part of the pipeline.
# PROVISIONAL: for building out the EwE model only. To be replaced when the full SEDAR 38 update
# Stock Synthesis output (Report.sso, or the files to rerun the model) is available.
# Prototype: rebuild South Atlantic king mackerel numbers-at-age from the
# SEDAR 38 update SS3 short report (.rep) plus fixed life history from the
# assessment report (Tables 2.1, 4.2). Validate against reported SSB and the
# landings in Table 2.3.
args <- commandArgs(TRUE)
rep_file <- args[1]; sar_txt <- args[2]; out_dir <- args[3]
L <- readLines(rep_file)

# ---- parse the .rep --------------------------------------------------------
i0 <- grep("^Year Spbio Recruitment", L) + 1
i1 <- grep("^EXPLOITATION", L) - 2
sr <- read.table(text = L[i0:i1], col.names = c("year", "ssb", "rec"), stringsAsFactors = FALSE)
virg <- sr[sr$year == "Virg", ]
sr <- sr[grepl("^[0-9]{4}$", sr$year), ]; sr$year <- as.integer(sr$year)

j0 <- grep("^init_yr", L) + 1
j1 <- grep("^LEN_SELEX", L) - 2
Fm <- read.table(text = L[j0:j1])
Fm <- as.matrix(Fm[, 3:8]); rownames(Fm) <- sr$year
fleets <- c("HL", "GN", "Shrimp", "HB", "CP", "TOURN")
colnames(Fm) <- fleets

k0 <- grep("^LEN_SELEX", L)
bins <- as.numeric(strsplit(trimws(L[k0 + 1]), "\\s+")[[1]][-(1:2)])
ls_rows <- L[(k0 + 2):(grep("^AGE_SELEX", L) - 2)]
lsel <- do.call(rbind, lapply(strsplit(trimws(ls_rows), "\\s+"), function(x) as.numeric(x[-1])))
lsel_name <- sapply(strsplit(trimws(ls_rows), "\\s+"), `[`, 1)
fl_of <- sub("[12]$", "", sub("^[0-9]+-[0-9]+_", "", lsel_name))
sex_of <- as.integer(sub(".*([12])$", "\\1", lsel_name))
selL <- function(fleet, sex) { r <- which(fl_of == fleet & sex_of == sex); if (length(r)) lsel[r, ] else rep(1, length(bins)) }

# ---- life history (report Tables 2.1 and 4.2) -------------------------------
ages <- 0:11
M <- c(0.657, 0.247, 0.224, 0.208, 0.195, 0.186, 0.178, 0.172, 0.167, 0.163, 0.160, 0.157)
grow <- list(`1` = c(L1 = 21, Linf = 116.755, K = 0.314031, cvy = 0.244399, cvo = 0.079108),
             `2` = c(L1 = 21, Linf = 96.814, K = 0.393502, cvy = 0.261901, cvo = 0.062713))
wa <- 7.31e-06; wb <- 3.00871                       # W(kg) = a L(cm)^b
mat <- function(Lc) 1 / (1 + exp(-0.36886 * (Lc - 58.113)))
fec <- function(Lc) 6.08e-07 * Lc^3.0512
edges <- c(-Inf, bins[-1] - 2.5, Inf)               # 5-cm bins, open tails

amin <- if (length(args) >= 6) as.numeric(args[6]) else 0   # age at which L = L1 (21 cm)
len_at <- function(g, age) {                         # SS-style: linear below Amin, VB above
  if (age >= amin) g["Linf"] + (g["L1"] - g["Linf"]) * exp(-g["K"] * (age - amin))
  else max(g["L1"] * age / amin, 1)
}
alk <- function(sex, t) {                           # P(length bin | age) at age + t
  g <- grow[[as.character(sex)]]
  sapply(ages, function(a) {
    aa <- if (a == max(ages)) a + 2 else a          # crude plus-group mean age
    mu <- len_at(g, aa + t)
    cv <- g["cvy"] + (mu - g["L1"]) / (g["Linf"] - g["L1"]) * (g["cvo"] - g["cvy"])
    diff(pnorm(edges, mu, cv * mu))
  })                                                # bins x ages
}
W <- wa * bins^wb
spawn_t <- if (length(args) >= 4) as.numeric(args[4]) else 0.5   # fraction of year at spawning
use_ret <- if (length(args) >= 5) as.logical(args[5]) else TRUE
# knife-edge retention at the minimum size limit (cm FL); ASSUMED from management history:
# none before 1990; 12 in (30.5 cm) 1990-91; 20 in (50.8 cm) 1992-98; 24 in (61 cm) 1999+
min_size <- function(y) if (!use_ret || y < 1990) 0 else if (y < 1992) 30.5 else if (y < 1999) 50.8 else 61
dmort <- c(HL = 0.2, GN = 1, Shrimp = 1, HB = 0.22, CP = 0.2, TOURN = 0.2)   # report section 2.3
blocks <- c(0, 30.5, 50.8, 61)

res <- list()
for (sex in 1:2) {
  A0 <- alk(sex, 0); Am <- alk(sex, 0.5); As <- alk(sex, spawn_t)
  by_block <- lapply(blocks, function(lmin) {
    ret <- as.numeric(bins >= lmin)
    one <- function(f, what) {
      s <- if (f == "Shrimp") rep(1, length(bins)) else selL(f, sex)
      r <- if (f == "Shrimp") rep(0, length(bins)) else ret            # shrimp bycatch: all discarded
      dead <- s * (r + (1 - r) * dmort[[f]])
      v <- switch(what,
        dead = colSums(Am * dead),
        land = colSums(Am * s * r),
        wland = colSums(Am * s * r * W) / pmax(colSums(Am * s * r), 1e-12),
        wdead = colSums(Am * dead * W) / pmax(colSums(Am * dead), 1e-12))
      if (f == "Shrimp" && what %in% c("dead")) v <- as.numeric(ages == 0) # age-0 only (AGE_SELEX)
      if (f == "Shrimp" && what == "land") v <- rep(0, length(ages))
      v
    }
    list(dead = sapply(fleets, one, what = "dead"), land = sapply(fleets, one, what = "land"),
         wland = sapply(fleets, one, what = "wland"), wdead = sapply(fleets, one, what = "wdead"))
  })
  names(by_block) <- blocks
  res[[sex]] <- list(block = by_block, wpop_mid = colSums(Am * W), wpop0 = colSums(A0 * W),
                     ssbpf = colSums(As * mat(bins) * fec(bins)))
}

# ---- project ----------------------------------------------------------------
yrs <- sr$year; ny <- length(yrs); na <- length(ages)
N <- array(0, c(ny + 1, na, 2))
Cd <- Cl <- Wl <- Wd <- array(0, c(ny, na, 2, length(fleets)))
Zs <- array(0, c(ny, na, 2))
R0 <- as.numeric(virg$rec)
for (s in 1:2) {                                   # unfished equilibrium start
  n <- R0 / 2 * exp(-c(0, cumsum(M[-na])))
  n[na] <- n[na] / (1 - exp(-M[na]))
  N[1, , s] <- n
}
for (y in seq_len(ny)) {
  b <- as.character(min_size(yrs[y]))
  for (s in 1:2) {
    N[y, 1, s] <- sr$rec[y] / 2
    bb <- res[[s]]$block[[b]]
    Fd <- bb$dead %*% diag(Fm[y, ])                 # dead-catch F at age, ages x fleets
    Fl <- bb$land %*% diag(Fm[y, ])                 # retained F at age
    Z <- M + rowSums(Fd); Zs[y, , s] <- Z
    k <- N[y, , s] * (1 - exp(-Z)) / Z
    Cd[y, , s, ] <- Fd * k; Cl[y, , s, ] <- Fl * k
    Wl[y, , s, ] <- bb$wland; Wd[y, , s, ] <- bb$wdead
    surv <- N[y, , s] * exp(-Z)
    N[y + 1, 2:na, s] <- surv[1:(na - 1)]
    N[y + 1, na, s] <- N[y + 1, na, s] + surv[na]
  }
}
ssb <- sapply(seq_len(ny), function(y) sum(N[y, , 1] * exp(-spawn_t * Zs[y, , 1]) * res[[1]]$ssbpf))
cmp <- data.frame(year = yrs, ssb_rep = sr$ssb, ssb_rebuilt = ssb, ratio = ssb / sr$ssb)

# landings by fleet: weight (mt) for HL, GN; numbers (1000s) for the others
catch <- sapply(seq_along(fleets), function(f) {
  if (f %in% 1:2) sapply(seq_len(ny), function(y) sum(Cl[y, , , f] * Wl[y, , , f]))
  else sapply(seq_len(ny), function(y) sum(Cl[y, , , f]))
})
colnames(catch) <- fleets; rownames(catch) <- yrs
C <- Cd

# landings table from the report text (Table 2.3)
tx <- readLines(sar_txt)
t0 <- grep("^Table 2\\.3\\.", tx); t1 <- grep("^Table 2\\.4\\.|^Table 2\\.4", tx)[1]
rows <- grep("^\\s*(19|20)[0-9]{2}(\\s+[0-9.]+){5}\\s*$", tx[t0:(t0 + 400)], value = TRUE)
land <- read.table(text = rows, col.names = c("year", "HL", "GN", "HB", "CP", "TOURN"))
land <- land[!duplicated(land$year), ]

saveRDS(list(N = N, Cd = Cd, Cl = Cl, Wl = Wl, Wd = Wd, Z = Zs, res = res, cmp = cmp, catch = catch,
             land = land, Fm = Fm, sr = sr, spawn_t = spawn_t, use_ret = use_ret),
        file.path(out_dir, sprintf("km_rebuild_t%s_ret%s_amin%s.rds", spawn_t, use_ret, amin)))
cat(sprintf("spawn_t = %s, retention = %s, Amin = %s\n", spawn_t, use_ret, amin))
cat("SSB rebuilt/reported ratio: mean", round(mean(cmp$ratio), 4), " range", paste(round(range(cmp$ratio), 4), collapse = "-"),
    " | 1981-2017 range", paste(round(range(cmp$ratio[cmp$year >= 1981]), 4), collapse = "-"), "\n")
m <- merge(land, data.frame(year = yrs, catch), by = "year", suffixes = c("_land", "_model"))
for (f in c("HL", "GN", "HB", "CP", "TOURN")) m[[paste0(f, "_ratio")]] <- m[[paste0(f, "_model")]] / m[[paste0(f, "_land")]]
summ <- function(per) sapply(c("HL", "GN", "HB", "CP", "TOURN"), function(f) {
  r <- m[m$year %in% per & m[[paste0(f, "_land")]] > 0, paste0(f, "_ratio")]
  sprintf("%.2f (%.2f-%.2f)", median(r), quantile(r, .1), quantile(r, .9))
})
cat("Landings model/reported, median (10th-90th pct):\n")
print(rbind(`1950-1989` = summ(1950:1989), `1990-2017` = summ(1990:2017)), quote = FALSE)
r84 <- m[m$year >= 1984, ]
cat("cor(model, reported landings) 1984-2017:",
    paste(sapply(c("HL", "GN", "HB", "CP"), function(f) sprintf("%s %.2f", f, cor(r84[[paste0(f, "_land")]], r84[[paste0(f, "_model")]]))), collapse = ", "), "\n")
