#01_prepare_data.R -----------------------------------------------------------
#Converts the original master's spreadsheet (data/raw) into tidy tables
# (data/processed), one per topic, plus the analysis table.
#Measured values are kept exactly as in the spreadsheet. Only the layer
# metadata (depths and names) were checked against the dissertation (Moreno,
# 2026) and fixed, and metals and most of the chemistry come from the
# laboratory reports; each decision is commented below.

library(tidyverse)
library(readxl)
source("scripts/functions.R")

spreadsheet <- "data/raw/brazilian_soils_characteristics.xlsx"
excel_sheets(spreadsheet)

#read_block(): reads a range of the spreadsheet as text, with no header
#input: sheet name and Excel range (e.g. "A4:M8").
#output: tibble with columns x1, x2, ... and the layer order in the profile.
read_block <- function(sheet, range) {
  block <- read_excel(spreadsheet, sheet = sheet, range = range,
                      col_names = FALSE, col_types = "text",
                      .name_repair = "minimal")
  names(block) <- paste0("x", seq_len(ncol(block)))
  mutate(block, layer_order = row_number())
}

#num(): spreadsheet text to number ("-" and empty become NA). round() removes
# Excel floating point noise (7.1899999 becomes 7.19 again)
num <- function(x) round(suppressWarnings(parse_number(x, na = c("", "-", "NA"))), 4)

#1. Layers (metadata) --------------------------------------------------------
#One row per sample = profile x period x layer. Fixes relative to the spreadsheet
# - p2 pre e2: the spreadsheet says 0-21 cm; the dissertation (Quadro 17) says 8-21 cm
# - p2 pre: layer "C 52+" was empty (not analysed) and is left out
# - p1 post: chemistry uses ap/e/bt, the metals sheet e1/bt1/bt2 and the lab
#   reports e-1/bt1/bt2; the names published in the dissertation (Table 3,
#   ap/bt/e) are used and tables are joined by layer order
# - p3: chemistry has c2 22-43 and c3 45-60+, physics has c2 22-45+ (kept as
#   is, since p3 is not part of the dissertation analyses)
layers <- tribble(
  ~profile, ~period, ~layer_order, ~layer, ~depth_top_cm, ~depth_bottom_cm, ~bottom_open,
  "p1", "pre",  1, "e1",    0,  28, FALSE,
  "p1", "pre",  2, "e2",   28,  41, FALSE,
  "p1", "pre",  3, "ebt",  41,  50, FALSE,
  "p1", "pre",  4, "bt1",  50, 134, FALSE,
  "p1", "pre",  5, "bt2", 134, 150, TRUE,
  "p2", "pre",  1, "e1",    0,   8, FALSE,
  "p2", "pre",  2, "e2",    8,  21, FALSE,
  "p2", "pre",  3, "bt",   21,  52, TRUE,
  "p3", "pre",  1, "c1",    0,  22, FALSE,
  "p3", "pre",  2, "c2",   22,  43, FALSE,
  "p3", "pre",  3, "c3",   45,  60, TRUE,
  "p3", "post", 1, "c1",    0,  20, FALSE,
  "p3", "post", 2, "c2",   20,  40, FALSE,
  "p1", "post", 1, "ap",    0,  15, FALSE,
  "p1", "post", 2, "bt",   15,  50, FALSE,
  "p1", "post", 3, "e",    50,  NA, TRUE,
  "p2", "post", 1, "ap",    0,  24, FALSE
) |>
  mutate(sample_id = paste(profile, period, layer_order, sep = "_"),
         .before = 1)

#2. Chemistry ----------------------------------------------------------------
#Spreadsheet columns: layer, depth, P, OC, OM, pH, K, Ca, Mg, H+Al, SB, CEC, V
#OC was dropped, since it exists for only some samples, its unit (mg/kg) does
# not match, and it equals OM / 1.724
chem_blocks <- tribble(
  ~profile, ~period, ~sheet,                     ~range,
  "p1",     "pre",   "PRE Chemical properties",  "A4:M8",
  "p2",     "pre",   "PRE Chemical properties",  "A13:M15",
  "p3",     "pre",   "PRE Chemical properties",  "A21:M23",
  "p1",     "post",  "POST Chemical properties", "A4:M6",
  "p2",     "post",  "POST Chemical properties", "A11:M11"
)

chemistry <- chem_blocks |>
  mutate(data = map2(sheet, range, read_block)) |>
  select(profile, period, data) |>
  unnest(data) |>
  transmute(profile, period, layer_order,
            p_resin_mg_dm3 = num(x3),
            om_g_dm3       = num(x5),
            ph_cacl2       = num(x6),
            k_mmolc_dm3    = num(x7),
            ca_mmolc_dm3   = num(x8),
            mg_mmolc_dm3   = num(x9),
            h_al_mmolc_dm3 = num(x10),
            sb_mmolc_dm3   = num(x11),
            cec_mmolc_dm3  = num(x12),
            v_pct          = num(x13))

#2.1 Chemistry from the laboratory reports -----------------------------------
#The fertility reports (Laboratório de Fertilidade do Solo, Ilha Solteira) were
# transcribed in data/raw/chemistry_lab_results.csv. Every sample now comes
# from a report. The p3 report after harvest has two layers (0-20 and 20-40)
# that are not in the spreadsheet, so they are added as new rows. The reports
# also give exchangeable Al and aluminium saturation (m), which are not in the
# spreadsheet
chem_lab <- read_csv("data/raw/chemistry_lab_results.csv", show_col_types = FALSE)
#the same variables as the spreadsheet (Al and m are added afterwards)
chem_lab_common <- select(chem_lab, sample_id, p_resin_mg_dm3:h_al_mmolc_dm3,
                          sb_mmolc_dm3:v_pct)

#where both exist, the spreadsheet must match the reports; the only expected
# difference is SB of p2_pre_3 (75.7 in the spreadsheet, 77.5 in the report)
chem_check <- chemistry |>
  mutate(sample_id = paste(profile, period, layer_order, sep = "_")) |>
  pivot_longer(p_resin_mg_dm3:v_pct, names_to = "variable", values_to = "spreadsheet") |>
  inner_join(pivot_longer(chem_lab_common, -sample_id, names_to = "variable", values_to = "report"),
             by = c("sample_id", "variable")) |>
  filter(abs(spreadsheet - report) > 1e-6)
chem_check
stopifnot(nrow(chem_check) == 1, chem_check$sample_id == "p2_pre_3",
          chem_check$variable == "sb_mmolc_dm3")

#rows_upsert(): updates the samples that the spreadsheet already has and adds
# the ones it does not (p3 after harvest)
chem_lab_rows <- chem_lab_common |>
  mutate(chemistry_source = "lab_report",
         profile = str_extract(sample_id, "^p[0-9]"),
         period  = str_extract(sample_id, "pre|post"),
         layer_order = as.integer(str_extract(sample_id, "[0-9]$")))

chemistry_final <- chemistry |>
  mutate(sample_id = paste(profile, period, layer_order, sep = "_"),
         chemistry_source = "spreadsheet") |>
  rows_upsert(chem_lab_rows, by = "sample_id") |>
  left_join(select(chem_lab, sample_id, al_mmolc_dm3, m_pct), by = "sample_id") |>
  select(-sample_id)

soil_chemistry <- layers |>
  inner_join(chemistry_final, by = c("profile", "period", "layer_order")) |>
  relocate(al_mmolc_dm3, .after = h_al_mmolc_dm3) |>
  relocate(m_pct, .after = v_pct)

#3. Physics (before cropping only) -------------------------------------------
#Texture class comes from the spreadsheet; particle size was not in the
# spreadsheet and is calculated from the laboratory worksheet (3.1); bulk
# density is recalculated from the laboratory sheet (3.2)
phys_blocks <- tribble(
  ~profile, ~range,
  "p1",     "A4:D8",
  "p2",     "A13:D15",
  "p3",     "A21:D22"
)

texture_classes <- c("Sandy"           = "sand",
                     "Loamy sandy"     = "loamy_sand",
                     "Sandy loam"      = "sandy_loam",
                     "Sandy clay loam" = "sandy_clay_loam")

#3.1 Particle size from the laboratory worksheet ------------------------------
#data/raw/particle_size_lab_worksheet.xlsx is the pipette method worksheet
# (LabSolos, FCT/UNESP), with three replicates per layer ("1", "1'", "1''")
# and the raw weights of beakers (clay) and plates (sand). The percentages are
# recalculated here with the worksheet's own formulas
# - clay (%) = (beaker final - beaker initial - 0.002) x 2000 (0.002 g = blank)
# - sand (%) = (plate final - plate initial) x 100 / 10 (10 g of soil)
# - silt (%) = 100 - sand - clay
#The worksheet means left out two replicates (the third of p1 layer 4 and the
# first of p2 layer e2); the same replicates are left out here, so the means
# match Table 6 of the dissertation (README)
#num_comma(): weights typed as text with a decimal comma ("33,8046")
num_comma <- function(x) parse_number(x, locale = locale(decimal_mark = ","))

worksheet <- "data/raw/particle_size_lab_worksheet.xlsx"
ps_blocks <- tribble(
  ~sheet,         ~range,    ~profile, ~analysis_date,
  "Trincheira 1", "A4:M18",  "p1",     "2024-03-26",
  "Trincheira 2", "A3:M11",  "p2",     "2024-04-22"
)
#worksheet sample number -> layer_order (in trench 2 the order is reversed: 1 = bt)
ps_layers <- tribble(
  ~profile, ~ws_sample, ~layer_order,
  "p1", 1, 1, "p1", 2, 2, "p1", 3, 3, "p1", 4, 4, "p1", 5, 5,
  "p2", 1, 3, "p2", 2, 2, "p2", 3, 1
)
ps_excluded <- tribble(
  ~profile, ~ws_sample, ~replicate,
  "p1", 4, 3,
  "p2", 2, 1
)

particle_size_replicates <- ps_blocks |>
  mutate(data = map2(range, sheet, \(r, sh) {
    read_excel(worksheet, sheet = sh, range = r, col_names = FALSE,
               col_types = "text", .name_repair = "minimal") |>
      set_names(paste0("x", 1:13))
  })) |>
  select(profile, analysis_date, data) |>
  unnest(data) |>
  transmute(profile, analysis_date,
            ws_sample = as.integer(str_extract(x1, "^\\d+")),
            replicate = str_count(x1, "'") + 1L,
            clay_pct = round((num_comma(x3) - num_comma(x2) - 0.002) * 2000, 4),
            sand_pct = round((num_comma(x8) - num_comma(x7)) * 100 / 10, 4),
            silt_pct = round(100 - sand_pct - clay_pct, 4)) |>
  left_join(ps_layers, by = c("profile", "ws_sample")) |>
  left_join(mutate(ps_excluded, excluded = TRUE),
            by = c("profile", "ws_sample", "replicate")) |>
  mutate(used_in_mean = is.na(excluded),
         sample_id = paste(profile, "pre", layer_order, sep = "_")) |>
  select(sample_id, profile, layer_order, ws_sample, replicate, analysis_date,
         sand_pct, silt_pct, clay_pct, used_in_mean)

particle_size <- particle_size_replicates |>
  filter(used_in_mean) |>
  group_by(profile, layer_order) |>
  summarise(sand_g_kg = round(mean(sand_pct) * 10, 2),
            silt_g_kg = round(mean(silt_pct) * 10, 2),
            clay_g_kg = round(mean(clay_pct) * 10, 2),
            n_replicates = n(), .groups = "drop")

#check against Table 6 of the dissertation (tolerance 0.015 g/kg, since
# 621.965 was rounded up to 621.97 in the dissertation and R rounds it down)
table6 <- tribble(
  ~profile, ~layer_order, ~sand_t6, ~silt_t6, ~clay_t6,
  "p1", 1, 871.36,  82.64,  46.00,
  "p1", 2, 854.01, 100.66,  45.33,
  "p1", 3, 736.69, 111.97, 151.33,
  "p1", 4, 621.97, 126.04, 252.00,
  "p1", 5, 648.47, 112.20, 239.33,
  "p2", 1, 677.49, 151.18, 171.33,
  "p2", 2, 715.10, 108.90, 176.00,
  "p2", 3, 642.53, 139.47, 218.00
)
ps_check <- inner_join(particle_size, table6, by = c("profile", "layer_order"))
stopifnot(nrow(ps_check) == 8,
          all(abs(ps_check$sand_g_kg - ps_check$sand_t6) < 0.015),
          all(abs(ps_check$silt_g_kg - ps_check$silt_t6) < 0.015),
          all(abs(ps_check$clay_g_kg - ps_check$clay_t6) < 0.015))

physics <- phys_blocks |>
  mutate(data = map(range, \(r) read_block("Physical properties", r))) |>
  select(profile, data) |>
  unnest(data) |>
  transmute(profile, period = "pre", layer_order,
            texture_class       = unname(texture_classes[str_trim(x3)]),
            bulk_density_kg_dm3 = num(x4))

#3.2 Bulk density from the laboratory sheet ----------------------------------
#data/raw/bulk_density_lab_sheet.csv is a transcription of the LabSolos sheet
# (data/raw/lab_reports/physics/, kept locally), with one core per layer, the
# ring volume and the weights. Bulk density = soil mass / ring volume. The sheet
# cut two values to two decimals instead of rounding them (1.597 written 1.59
# and 1.625 written 1.62), so it is recalculated here. p3 keeps the spreadsheet
bd_sheet <- read_csv("data/raw/bulk_density_lab_sheet.csv", show_col_types = FALSE) |>
  mutate(bulk_density_kg_dm3 = round((weight_final_g - weight_initial_g) /
                                       ring_volume_cm3, 3))
stopifnot(all(abs(bd_sheet$weight_final_g - bd_sheet$weight_initial_g -
                    bd_sheet$soil_mass_g) < 0.005),
          all(abs(bd_sheet$bulk_density_kg_dm3 - bd_sheet$bulk_density_reported) < 0.01))

soil_physics <- layers |>
  inner_join(physics, by = c("profile", "period", "layer_order")) |>
  left_join(particle_size, by = c("profile", "layer_order")) |>
  mutate(bulk_density_source = "spreadsheet") |>
  rows_update(transmute(bd_sheet, sample_id, bulk_density_kg_dm3,
                        bulk_density_source = "lab_sheet"),
              by = "sample_id") |>
  relocate(bulk_density_source, .after = bulk_density_kg_dm3)

#the spreadsheet values must match the sheet within 0.01 (truncation)
stopifnot(all(abs(soil_physics$bulk_density_kg_dm3 -
                    physics$bulk_density_kg_dm3[match(soil_physics$sample_id,
                      paste(physics$profile, "pre", physics$layer_order, sep = "_"))]) <= 0.01))

#4. Metals (long format) -----------------------------------------------------
#Source = laboratory reports (LABB, Blumenau), transcribed in
# data/raw/metals_lab_results.csv, one row per report x element. The PDFs are
# kept in data/raw/lab_reports/metals/ but are not public, since they contain
# personal data.
#For P1 the laboratory issued corrected reports (version 1) after the Cu unit
# was questioned; according to the laboratory, the results were correct and only
# the method reference was wrong. current = TRUE marks the version in force.
#"<0.1000" = below the limit; value is NA and below_limit = TRUE, so a censored
# value never becomes a number by accident.
#LOD and LOQ are kept as the laboratory reported them, although they look
# swapped (README).
lab <- read_csv("data/raw/metals_lab_results.csv", show_col_types = FALSE)

metals <- lab |>
  filter(current) |>
  transmute(sample_id, element, report_id, report_version,
            unit           = "mg_kg",
            unit_reported,
            below_limit,
            reported_limit = if_else(below_limit, result, NA_real_),
            value          = if_else(below_limit, NA_real_, result),
            lod_reported, loq_reported,
            #corrected report 10821/2025.1 (p1_post_1) gives an uncertainty of
            # "11" for Cu, which is not plausible next to the 15% of every other
            # result, and a LOD of 0.0333; the uncertainty is set to NA (README)
            uncertainty = if_else(sample_id == "p1_post_1" & element == "cu",
                                  NA_real_, uncertainty_reported),
            method, analysis_date)

stopifnot(all(metals$unit_reported == "mg_kg"),       #every current result in mg/kg
          nrow(metals) == 12 * 5)

elements <- c("as", "cd", "pb", "cu", "cr")
soil_metals <- layers |>
  inner_join(metals, by = "sample_id") |>
  select(sample_id:bottom_open, element, unit, value, below_limit,
         reported_limit, lod_reported, loq_reported, uncertainty, unit_reported,
         method, analysis_date, report_id, report_version) |>
  arrange(profile, desc(period), layer_order, factor(element, elements))

#4.1 Check against the spreadsheet ---------------------------------------------
#The dissertation used the spreadsheet, which has the same results cut to two
# decimals (61.0652 became 61.06). Differences above 0.01 would mean a mismatch
metal_blocks <- tribble(
  ~profile, ~period, ~sheet,              ~range,
  "p1",     "pre",   "PRE Heavy metals",  "A4:U8",
  "p2",     "pre",   "PRE Heavy metals",  "A13:U15",
  "p1",     "post",  "POST Heavy metals", "A4:U6",
  "p2",     "post",  "POST Heavy metals", "A11:U11"
)

spreadsheet_metals <- metal_blocks |>
  mutate(data = map2(sheet, range, read_block)) |>
  select(profile, period, data) |>
  unnest(data) |>
  transmute(sample_id = paste(profile, period, layer_order, sep = "_"),
            cu = num(x14), cr = num(x18)) |>
  pivot_longer(c(cu, cr), names_to = "element", values_to = "value_spreadsheet")

check_metals <- soil_metals |>
  inner_join(spreadsheet_metals, by = c("sample_id", "element")) |>
  mutate(difference = round(value - value_spreadsheet, 4))
stopifnot(all(abs(check_metals$difference) <= 0.01))

#5. Morphology (before cropping, p1 and p2) ----------------------------------
#Copied from Quadro 17 of the dissertation, because in the spreadsheet the p2
# morphology is a copy of the first three p1 layers. Munsell colour as
# hue_value_chroma.
morphology <- tribble(
  ~profile, ~layer_order, ~colour_moist, ~munsell_moist, ~colour_dry, ~munsell_dry, ~boundary, ~structure_type, ~structure_size, ~structure_grade, ~pore_size, ~pore_quantity, ~consistence_dry, ~consistence_moist, ~consistence_wet,
  "p1", 1, "dark_brown",         "7.5yr_3_4", "brown",              "7.5yr_4_4", "clear_and_smooth", "angular_blocky",    "medium", "weak",     "medium",    "many",   "soft",          "very_friable", "non_plastic_and_non_sticky",
  "p1", 2, "dark_brown",         "7.5yr_3_4", "strong_brown",       "7.5yr_4_6", "clear_and_smooth", "subangular_blocky", "coarse", "weak",     "fine",      "many",   "soft",          "very_friable", "non_plastic_and_non_sticky",
  "p1", 3, "dark_reddish_brown", "5yr_3_4",   "yellowish_red",      "5yr_4_6",   "clear_and_smooth", "angular_blocky",    "fine",   "moderate", "medium",    "many",   "hard",          "very_friable", "slightly_plastic_and_slightly_sticky",
  "p1", 4, "dark_red",           "2.5yr_3_6", "yellowish_red",      "5yr_4_5",   "clear_and_smooth", "angular_blocky",    "fine",   "strong",   "very_fine", "common", "hard",          "very_friable", "plastic_and_sticky",
  "p1", 5, "dark_red",           "2.5yr_3_6", "red",                "2.5yr_4_8", "clear_and_smooth", "angular_blocky",    "fine",   "strong",   "very_fine", "common", "soft",          "very_friable", "plastic_and_sticky",
  "p2", 1, "dark_reddish_brown", "5yr_3_3",   "dark_reddish_brown", "5yr_3_3",   "clear_and_smooth", "angular_blocky",    "medium", "moderate", "very_fine", "common", "slightly_hard", "very_friable", "slightly_plastic_and_slightly_sticky",
  "p2", 2, "dark_brown",         "7.5yr_3_4", "dark_brown",         "7.5yr_3_4", "clear_and_wavy",   "subangular_blocky", "medium", "moderate", "very_fine", "many",   "soft",          "very_friable", "non_plastic_and_non_sticky",
  "p2", 3, "dark_reddish_brown", "5yr_3_4",   "dark_reddish_brown", "5yr_3_4",   "clear_and_smooth", "subangular_blocky", "fine",   "moderate", "very_fine", "many",   "hard",          "friable",      "plastic_and_sticky"
) |>
  mutate(period = "pre")

soil_morphology <- layers |>
  inner_join(morphology, by = c("profile", "period", "layer_order"))

#6. Validation ---------------------------------------------------------------
#Rules from the data dictionary (README). With the lab reports, SB of p2_pre_3
# is 77.5 and adds up; flag_rows() would show any row that breaks a rule
validate_soils(soil_chemistry)
flag_rows(soil_chemistry) |> filter(flag) |> select(sample_id, reason)

#particle size must add up to about 1000 g/kg
stopifnot(all(abs(rowSums(select(particle_size, ends_with("g_kg"))) - 1000) < 1))

#replicates of each layer (sand, silt and clay in %), to see the lab variability
particle_size_replicates |>
  group_by(sample_id) |>
  summarise(across(c(sand_pct, clay_pct), \(x) round(sd(x), 2), .names = "sd_{.col}"))

#As, Cd and Pb below the limit in every sample
count(soil_metals, element, below_limit)

#7. Analysis table -----------------------------------------------------------
#One row per sample of p1 and p2 (n = 12), with chemistry, Cu, Cr and physics.
#p3 is left out, since it has no metals and is not part of the dissertation
cu_cr <- soil_metals |>
  filter(element %in% c("cu", "cr")) |>
  select(sample_id, element, value, uncertainty) |>
  pivot_wider(names_from = element, values_from = c(value, uncertainty)) |>
  rename(cu_mg_kg = value_cu, cr_mg_kg = value_cr,
         cu_uncertainty = uncertainty_cu, cr_uncertainty = uncertainty_cr)

soil_analysis <- soil_chemistry |>
  filter(profile %in% c("p1", "p2")) |>
  left_join(cu_cr, by = "sample_id") |>
  left_join(select(soil_physics, sample_id, bulk_density_kg_dm3, sand_g_kg,
                   silt_g_kg, clay_g_kg),
            by = "sample_id")

stopifnot(nrow(soil_analysis) == 12)   #p1 pre 5, p1 post 3, p2 pre 3, p2 post 1

#8. Save ---------------------------------------------------------------------
dir.create("data/processed", showWarnings = FALSE)
write_csv(soil_chemistry,  "data/processed/soil_chemistry.csv",  na = "NA")
write_csv(soil_physics,    "data/processed/soil_physics.csv",    na = "NA")
write_csv(particle_size_replicates, "data/processed/soil_particle_size_replicates.csv", na = "NA")
write_csv(soil_metals,     "data/processed/soil_metals.csv",     na = "NA")
write_csv(soil_morphology, "data/processed/soil_morphology.csv", na = "NA")
write_csv(soil_analysis,   "data/processed/soil_analysis.csv",   na = "NA")

#9. Analyses at the UC Davis Analytical Laboratory ---------------------------
#Samples taken to UC Davis in 2025 and transcribed from the lab reports
# (data/raw/lab_reports/ucdavis/, kept locally) in
# data/raw/ucdavis_lab_results.csv. Work request 26S026 is the fertility of four
# horizons of the native forest soil (o, a, ae, bt), with methods different from
# the Brazilian lab (Olsen P, OM by loss on ignition, CEC estimated from the
# cations). Work request 26M014 is the metals of the Ap layer of P1 after
# cropping, the same sample the Brazilian lab analysed, run there to check
# whether the two laboratories agreed. Duplicate analyses are averaged; values
# below the method detection limit stay NA with below_mdl = TRUE
ucdavis_raw <- read_csv("data/raw/ucdavis_lab_results.csv", show_col_types = FALSE)

ucdavis <- ucdavis_raw |>
  group_by(work_request, sample, horizon, variable, unit, method, mdl) |>
  summarise(value = if (all(is.na(result))) NA_real_ else mean(result, na.rm = TRUE),
            below_mdl = all(below_mdl), n_analyses = n(), .groups = "drop") |>
  mutate(horizon = factor(horizon, levels = c("o", "a", "ae", "bt", "ap"))) |>
  arrange(work_request, horizon, variable)

#10. Toxicity tests with Oppia nitens (UC Davis, 2025) -----------------------
#10.1 Reproduction test (OECD 232, 28 days, 15 adults per replicate, Cd in mg/kg)
#Sheets of data/raw/mites/reproduction_test.xlsx, one per soil; replicate D is
# empty for natural soil A/E and P2 post (3 replicates, as in the dissertation)
repro_sheets <- c(natural_oa = "Natural soil OA", natural_ae = "Natural soil AE",
                  p1_post = "P1 POST", p2_post = "P2 POST")

mites_reproduction <- imap(repro_sheets, \(sh, soil) {
  read_excel("data/raw/mites/reproduction_test.xlsx", sheet = sh, range = "A2:D30",
             col_names = c("treatment", "replicate", "adults", "juveniles"),
             col_types = c("text", "text", "numeric", "numeric")) |>
    filter(!is.na(treatment)) |>
    mutate(soil = soil,
           cd_mg_kg = if_else(str_detect(treatment, "control"), 0,
                              as.numeric(str_extract(treatment, "\\d+(?= ppm)"))))
}) |>
  list_rbind() |>
  filter(!is.na(adults)) |>
  transmute(soil, cd_mg_kg, replicate = str_to_lower(replicate),
            adults_initial = 15, adults, juveniles)

stopifnot(all(mites_reproduction$adults <= 15),
          nrow(mites_reproduction) == 6 * (4 + 3 + 4 + 3))

#10.2 Growth test (colour of the mites, Jegede et al., 2023)
#data/raw/mites/growth_colour_calculation.xlsx is the file whose values match
# the dissertation (Tabela 2); growth_colour_updated.xlsx has different values
# for the same mites and only up to day 9, and is kept for the record (README).
#Only replicate A is in the files: 5 mites per soil x Cd dose, photographed on
# days 0, 3, 6, 9 and 14. "―" = mite not found (dead or lost)
growth_sheets <- c(`0` = "Jun 03", `3` = "Jun 06", `6` = "Jun 09",
                   `9` = "June 12", `14` = "June 17")

growth_soil_ids <- c("NS OA" = "natural_oa", "NS AO" = "natural_oa",
                     "P1 PRE" = "p1_pre", "P1 POST" = "p1_post",
                     "P2 PRE" = "p2_pre", "P2 POST" = "p2_post",
                     "P3 PRE" = "p3_pre")

mites_growth <- imap(growth_sheets, \(sh, day) {
  sheet <- read_excel("data/raw/mites/growth_colour_calculation.xlsx", sheet = sh,
                      col_names = FALSE, col_types = "text", .name_repair = "minimal")
  names(sheet) <- paste0("x", seq_len(ncol(sheet)))
  sheet |>
    slice(-1) |>
    transmute(label = x2, mite = suppressWarnings(as.integer(x4)),
              red = x5, green = x7, blue = x9, key_black = x11, light = x13,
              day = as.integer(day))
}) |>
  list_rbind() |>
  filter(!is.na(label), !is.na(mite)) |>
  mutate(across(red:light, \(x) suppressWarnings(as.numeric(x))),
         soil = unname(growth_soil_ids[str_extract(label, "^(NS (OA|AO)|P\\d (PRE|POST))")]),
         cd_mg_kg = if_else(str_detect(label, "control"), 0,
                            as.numeric(str_extract(label, "\\d+(?=ppm)"))),
         replicate = str_to_lower(str_extract(label, "[A-Z]$")),
         found = !is.na(red)) |>
  select(soil, cd_mg_kg, replicate, day, mite, found, red:light) |>
  arrange(soil, cd_mg_kg, day, mite)

stopifnot(!anyNA(mites_growth$soil), all(mites_growth$replicate == "a"),
          n_distinct(mites_growth$soil) == 6)

#10.3 Water holding capacity of the soils used in the tests (triplicates);
# WHC = water retained by 5 g of soil, in % of the soil mass
whc_samples <- c("Natural soil A/E" = "natural_ae", "Natural soil O" = "natural_oa",
                 "Point 1 pre" = "p1_pre", "Point 1 Ap post" = "p1_post",
                 "Point 2 E1+E2 pre" = "p2_pre", "Point 2 Ap post" = "p2_post",
                 "Point 3 C1 pre" = "p3_pre")

soil_whc <- read_excel("data/raw/mites/water_holding_capacity.xlsx",
                       col_types = "text") |>
  filter(!is.na(Sample)) |>
  transmute(soil = unname(whc_samples[str_remove(Sample, " \\d$")]),
            replicate = as.integer(str_extract(Sample, "\\d$")),
            soil_g = 5,
            final_weight_g = as.numeric(`Final weight (g)`),
            #"n" in the WHC column = replicate rejected in the lab sheet
            rejected = `WHC (%)` == "n",
            whc_pct = if_else(rejected, NA_real_,
                              round((final_weight_g - soil_g) / soil_g * 100, 1)))

stopifnot(!anyNA(soil_whc$soil), nrow(soil_whc) == 21)

#10.4 Save
write_csv(ucdavis,            "data/processed/ucdavis_results.csv",    na = "NA")
write_csv(mites_reproduction, "data/processed/mites_reproduction.csv", na = "NA")
write_csv(mites_growth,       "data/processed/mites_growth_colour.csv", na = "NA")
write_csv(soil_whc,           "data/processed/soil_whc.csv",           na = "NA")
