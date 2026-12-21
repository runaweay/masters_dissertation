#functions.R -----------------------------------------------------------------
#Project functions. They are used in scripts/01_prepare_data.R and in
# index.qmd (one place, so code is not duplicated). Both functions apply the
# same rules as the data dictionary (README):
# - sample_id: each sample appears only once (a repeated ID would duplicate
#   rows when joining tables with left_join)
# - profile and period: only p1, p2 or p3 and pre or post, no NA (they are
#   part of the sampling design)
# - ph_cacl2 between 3 and 8 and v_pct between 0 and 100 (NA allowed)
# - sb_mmolc_dm3 = k + ca + mg (tolerance 0.1), an internal check of the
#   soil fertility report

#validate_soils(): check by COLUMN ------------------------------------------
#input: a table with one row per sample (layer) and those columns.
#output: prints OK or FAIL for each check and returns (invisibly) TRUE if
# everything is fine and FALSE if something fails.

validate_soils <- function(data) {
  #structural: duplicated() flags the sample_id values already seen
  id_ok <- !any(duplicated(data$sample_id))

  #structural: %in% gives FALSE for an NA or a category outside the design
  profile_ok <- all(data$profile %in% c("p1", "p2", "p3"))
  period_ok  <- all(data$period %in% c("pre", "post"))

  #content: plausible ranges (na.rm = TRUE ignores NA, which are allowed)
  ph_ok <- all(data$ph_cacl2 >= 3 & data$ph_cacl2 <= 8, na.rm = TRUE)
  v_ok  <- all(data$v_pct >= 0 & data$v_pct <= 100, na.rm = TRUE)

  #content: sum of bases must match K + Ca + Mg
  sb_ok <- all(abs(data$sb_mmolc_dm3 -
                     (data$k_mmolc_dm3 + data$ca_mmolc_dm3 +
                        data$mg_mmolc_dm3)) <= 0.1, na.rm = TRUE)

  #ifelse(): TRUE becomes "OK"; FALSE (or NA) becomes "FAIL". isTRUE() avoids
  # an error when the column does not exist and the check is empty.
  mark <- function(x) ifelse(isTRUE(x), "OK", "FAIL")

  cat("Unique ID per sample:     ", mark(id_ok),      "\n")
  cat("Valid profile:            ", mark(profile_ok), "\n")
  cat("Valid period:             ", mark(period_ok),  "\n")
  cat("pH (CaCl2) between 3-8:   ", mark(ph_ok),      "\n")
  cat("V between 0-100%:         ", mark(v_ok),       "\n")
  cat("SB = K + Ca + Mg:         ", mark(sb_ok),      "\n")

  invisible(isTRUE(id_ok) & isTRUE(profile_ok) & isTRUE(period_ok) &
              isTRUE(ph_ok) & isTRUE(v_ok) & isTRUE(sb_ok))
}

#flag_rows(): check by ROW ---------------------------------------------------
#validate_soils() says WHICH column has a problem; flag_rows() says in WHICH
# row it is and WHY, so it can be reviewed (even by hand) and fixed.
#input: the same table as validate_soils().
#output: the table with two new columns
# - flag: TRUE = the row breaks some rule (it must be reviewed);
#   FALSE = the row is fine. Note that TRUE marks the problem, not the good row.
# - reason: the rules it breaks, separated by "; " ("ok" if none).
#sum(table$flag) counts how many rows need review (each TRUE counts as 1).

flag_rows <- function(data) {
  rules <- tibble::tibble(
    repeated_id      = duplicated(data$sample_id) |
      duplicated(data$sample_id, fromLast = TRUE),
    invalid_profile  = !data$profile %in% c("p1", "p2", "p3"),
    invalid_period   = !data$period %in% c("pre", "post"),
    ph_out_of_range  = !is.na(data$ph_cacl2) &
      (data$ph_cacl2 < 3 | data$ph_cacl2 > 8),
    v_out_of_range   = !is.na(data$v_pct) &
      (data$v_pct < 0 | data$v_pct > 100),
    sb_does_not_add_up = !is.na(data$sb_mmolc_dm3) &
      abs(data$sb_mmolc_dm3 - (data$k_mmolc_dm3 + data$ca_mmolc_dm3 +
                                 data$mg_mmolc_dm3)) > 0.1
  )

  #apply() goes through the rows and pastes the names of the rules that are TRUE
  reason <- apply(rules, 1, function(row) {
    failed <- names(rules)[row]
    if (length(failed) == 0) "ok" else paste(failed, collapse = "; ")
  })

  data$flag   <- rowSums(rules) > 0
  data$reason <- reason
  data
}

#parse_munsell(): Munsell code as stored in the tables ("7.5yr_3_4") -----------
#input: character vector. output: tibble with hue (text, e.g. "7.5YR"), hue
# number within YR (7.5), value and chroma (numbers) and the usual notation.
parse_munsell <- function(code) {
  parts <- stringr::str_match(code, "^([0-9.]+)([a-z]+)_([0-9.]+)_([0-9.]+)$")
  tibble::tibble(hue_number = as.numeric(parts[, 2]),
                 hue        = paste0(parts[, 2], toupper(parts[, 3])),
                 value      = as.numeric(parts[, 4]),
                 chroma     = as.numeric(parts[, 5]),
                 notation   = paste0(hue, " ", value, "/", chroma))
}

#munsell_hex(): Munsell notation to a screen colour (hex) ----------------------
#Uses the munsell package. It only has even chromas, so an odd chroma (5YR 3/3)
# is approximated by the colour halfway between the two neighbouring chromas.
munsell_hex <- function(notation) {
  vapply(notation, function(n) {
    p <- stringr::str_match(n, "^(\\S+) ([0-9.]+)/([0-9.]+)$")
    chroma <- as.numeric(p[4])
    if (chroma %% 2 == 0) return(munsell::mnsl(n))
    low  <- munsell::mnsl(paste0(p[2], " ", p[3], "/", chroma - 1))
    high <- munsell::mnsl(paste0(p[2], " ", p[3], "/", chroma + 1))
    grDevices::colorRampPalette(c(low, high))(3)[2]
  }, character(1), USE.NAMES = FALSE)
}

#depth_mean_u(): thickness-weighted mean with propagated uncertainty ------------
#Cuts the layers at 'lim' cm and returns, per profile and period, the weighted
# mean of 'var' and its uncertainty, sqrt(sum(w^2 x u^2)), with w = thickness /
# total thickness, assuming independent errors between layers.
#input: table with depth_top_cm, depth_bottom_cm and the two columns (names as text).
depth_mean_u <- function(data, lim, var, u) {
  data |>
    dplyr::mutate(bottom = pmin(dplyr::coalesce(depth_bottom_cm, Inf), lim),
                  thickness = pmax(bottom - depth_top_cm, 0)) |>
    dplyr::filter(thickness > 0) |>
    dplyr::group_by(profile, period) |>
    dplyr::summarise(mean = sum(thickness * .data[[var]]) / sum(thickness),
                     u = sqrt(sum((thickness / sum(thickness))^2 * .data[[u]]^2)),
                     .groups = "drop") |>
    dplyr::mutate(variable = var, range_cm = paste0("0-", lim))
}
