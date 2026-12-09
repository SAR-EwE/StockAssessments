# Regional shares for stocks assessed across the Gulf and the South Atlantic.
#
# An assessment that covers a wider area than the EwE model (e.g. mutton
# snapper, assessed for the whole Southeast US) is cut down to the model's
# region by multiplying its biomass and each fleet's catch by a share in
# config/region_shares.csv. Species with no rows there are used whole.

#' Pooled regional share of landings from a NOAA FOSS landings export.
#'
#' `file` is a FOSS csv (columns Year, Region Name, Pounds, Collection; one
#' title row above the header). Returns the share of pounds landed in
#' `region` over `years`, pooled (sum in region / sum in all regions), for
#' commercial, recreational and all landings. Confidential rows have no
#' pounds and are left out.
foss_region_shares <- function(file, years, region = "South Atlantic") {
  x <- utils::read.csv(file, skip = 1, check.names = FALSE, stringsAsFactors = FALSE)
  x$lb <- suppressWarnings(as.numeric(gsub(",", "", x$Pounds)))
  x <- x[x$Year %in% years, ]
  conf <- x[x$Confidentiality == "Confidential" & is.na(x$lb), ]
  n_conf <- function(cl) sum(conf$Collection %in% cl)
  x <- x[!is.na(x$lb), ]
  share <- function(d) sum(d$lb[d$`Region Name` == region]) / sum(d$lb)
  data.frame(
    collection = c("Commercial", "Recreational", "All"),
    share = c(share(x[x$Collection == "Commercial", ]),
              share(x[x$Collection == "Recreational", ]),
              share(x)),
    confidential_rows_dropped = c(n_conf("Commercial"), n_conf("Recreational"), n_conf(c("Commercial", "Recreational"))),
    stringsAsFactors = FALSE
  )
}

read_region_shares <- function(path = "config/region_shares.csv") {
  if (!file.exists(path)) {
    return(data.frame(species_id = character(), component = character(), share = numeric()))
  }
  rs <- read_csv_config(path)
  if (any(rs$share < 0 | rs$share > 1)) stop(path, ": shares must be between 0 and 1", call. = FALSE)
  if (anyDuplicated(paste(rs$species_id, rs$component))) stop(path, ": duplicated species/component", call. = FALSE)
  rs
}

#' Share for one species and component ("biomass" or a fleet code); 1 if none set.
region_share <- function(shares, id, component) {
  s <- shares$share[shares$species_id == id & shares$component == component]
  if (length(s) == 0) 1 else s
}
