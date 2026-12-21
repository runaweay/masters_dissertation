#04_mites.R ------------------------------------------------------------------
#Toxicity of Cd to the oribatid mite Oppia nitens in the studied soils
#(second specific objective of the dissertation; tests run at UC Davis in 2025)
#Run after scripts/01_prepare_data.R
# - reproduction test: 28 days, 15 adults per replicate, Cd 0 to 1200 mg/kg,
#   dose-response curves fitted with drc as in the dissertation (log-logistic
#   with 3 or 4 parameters, chosen by AIC)
# - growth test: colour of the mites over 14 days (Jegede et al., 2023), only
#   one replicate (5 mites) per soil x dose in the files
# - link between mite sensitivity and soil properties (descriptive)

library(tidyverse)
#drc is called with drc:: and never attached, since it would bring MASS along,
# whose select() masks dplyr's and breaks the other scripts in the same session

dir.create("figures", showWarnings = FALSE)

#Okabe-Ito palette (colourblind-friendly); P1 and P2 keep the colours of the
# other scripts, natural soils in blues; shapes as a second cue
col_soil <- c("natural_oa" = "#0072B2", "natural_ae" = "#56B4E9",
              "p1_post" = "#D55E00", "p2_post" = "#009E73",
              "p1_pre" = "#D55E00", "p2_pre" = "#009E73", "p3_pre" = "#CC79A7")
shape_soil <- c("natural_oa" = 16, "natural_ae" = 1, "p1_post" = 17,
                "p2_post" = 15, "p1_pre" = 2, "p2_pre" = 0, "p3_pre" = 18)
lab_soil <- c("natural_oa" = "Native soil O/A", "natural_ae" = "Native soil A/E",
              "p1_pre" = "P1 before", "p1_post" = "P1 after",
              "p2_pre" = "P2 before", "p2_post" = "P2 after", "p3_pre" = "P3 before")
#Cd doses of the growth test: dark grey = control (baseline), then orange tones
col_dose   <- c("0" = "#4D4D4D", "200" = "#E69F00", "400" = "#D55E00")
shape_dose <- c("0" = 16, "200" = 17, "400" = 15)

theme_set(theme_minimal(base_size = 12) +
            theme(plot.title = element_text(face = "bold"),
                  plot.caption = element_text(colour = "grey40", size = 9),
                  panel.grid.minor = element_blank(),
                  strip.text = element_text(face = "bold"),
                  legend.position = "top"))
credit <- "By @runaweay"

#1. Data --------------------------------------------------------------------
repro   <- read_csv("data/processed/mites_reproduction.csv")
growth  <- read_csv("data/processed/mites_growth_colour.csv")
whc     <- read_csv("data/processed/soil_whc.csv")
ucdavis <- read_csv("data/processed/ucdavis_results.csv")
soil    <- read_csv("data/processed/soil_analysis.csv")

#2. Reproduction test: dose-response curves ---------------------------------
#fit_dr(): fits LL.3 (lower limit 0) and LL.4 and keeps the lowest AIC
#input: data of one soil and the response column (text). output: list with
# the model and a one-row table with the ED50 (mg/kg) and its 95% CI (delta).
#An ED50 above the highest dose or with a CI that includes 0 is reported as
# not determined (nd), as in the dissertation for the native soils' juveniles
fit_dr <- function(data, response) {
  form <- as.formula(paste(response, "~ cd_mg_kg"))
  fits <- list(LL.3 = try(drc::drm(form, data = data, fct = drc::LL.3()), silent = TRUE),
               LL.4 = try(drc::drm(form, data = data, fct = drc::LL.4()), silent = TRUE))
  fits <- fits[!vapply(fits, inherits, logical(1), "try-error")]
  best <- names(which.min(vapply(fits, AIC, numeric(1))))
  ed <- drc::ED(fits[[best]], 50, interval = "delta", display = FALSE)
  determined <- ed[1] <= max(data$cd_mg_kg) & ed[3] > 0
  list(model = fits[[best]],
       table = tibble(model = best, ed50 = ed[1], lower = ed[3], upper = ed[4],
                      determined = determined))
}

dr_fits <- repro |>
  pivot_longer(c(adults, juveniles), names_to = "endpoint", values_to = "count") |>
  group_by(soil, endpoint) |>
  group_map(\(d, k) {
    f <- fit_dr(rename(d, response = count), "response")
    list(key = k, model = f$model, table = bind_cols(k, f$table))
  })

dr_table <- map(dr_fits, "table") |>
  list_rbind() |>
  mutate(endpoint = if_else(endpoint == "adults", "LC50 (survival)", "EC50 (reproduction)"),
         across(c(ed50, lower, upper), \(x) round(x)))
dr_table

#same values as Tables 11 and 12 of the dissertation (rounded to 1 mg/kg)
dissertation <- tribble(
  ~soil,        ~endpoint,             ~ed50_dissertation,
  "natural_ae", "LC50 (survival)",     193,
  "natural_oa", "LC50 (survival)",     581,
  "p1_post",    "LC50 (survival)",     104,
  "p2_post",    "LC50 (survival)",     665,
  "p1_post",    "EC50 (reproduction)",  97,
  "p2_post",    "EC50 (reproduction)", 471
)
check_dr <- inner_join(dr_table, dissertation, by = c("soil", "endpoint"))
stopifnot(nrow(check_dr) == 6, all(abs(check_dr$ed50 - check_dr$ed50_dissertation) <= 1))

#fitted curves on a dose grid, for the figure (only determined endpoints)
dose_grid <- tibble(cd_mg_kg = c(0, exp(seq(log(10), log(1200), length.out = 100))))
dr_curves <- map(dr_fits, \(f) {
  if (!f$table$determined) return(NULL)
  bind_cols(f$key, dose_grid,
            fitted = as.numeric(predict(f$model, newdata = as.data.frame(dose_grid))))
}) |>
  list_rbind()

#Cd 0 cannot go on a log axis, so controls are drawn at 30 mg/kg and labelled
lab_endpoint <- c(adults = "Surviving adults (of 15)", juveniles = "Juveniles produced")
repro_long <- repro |>
  pivot_longer(c(adults, juveniles), names_to = "endpoint", values_to = "count") |>
  mutate(dose_plot = if_else(cd_mg_kg == 0, 30, cd_mg_kg))

g09 <- ggplot(repro_long, aes(x = dose_plot, y = count, colour = soil, shape = soil)) +
  geom_line(data = filter(dr_curves, cd_mg_kg >= 30),
            aes(x = cd_mg_kg, y = fitted), linewidth = 0.9) +
  geom_point(size = 2.2, alpha = 0.8,
             position = position_jitter(width = 0.03, height = 0, seed = 1)) +
  scale_x_log10(breaks = c(30, 100, 200, 400, 800, 1200),
                labels = c("0", "100", "200", "400", "800", "1200")) +
  scale_colour_manual(values = col_soil, labels = lab_soil, name = NULL) +
  scale_shape_manual(values = shape_soil, labels = lab_soil, name = NULL) +
  facet_wrap(~ endpoint, scales = "free_y", labeller = labeller(endpoint = lab_endpoint)) +
  expand_limits(y = 0) +
  labs(x = "Cd added (mg/kg, log scale)", y = NULL, caption = credit)
g09
ggsave("figures/08_mite_dose_response.png", g09, width = 10, height = 5, bg = "white")

#3. Growth test: colour index over time --------------------------------------
#As in the dissertation: mean colour per soil x dose x day over the mites
# found; red, green, blue, light and (100 - key black) are each set to 100 on
# day 0 and averaged into one colour index, which falls as the mites darken
# (sclerotise) and grow. Growth change on day 14 = 100 - colour index
colour_index <- growth |>
  filter(found) |>
  group_by(soil, cd_mg_kg, day) |>
  summarise(across(c(red, green, blue, light), mean),
            black_inv = mean(100 - key_black), n_mites = n(), .groups = "drop") |>
  group_by(soil, cd_mg_kg) |>
  mutate(across(c(red, green, blue, light, black_inv), \(x) x / x[day == 0] * 100),
         colour_index = (red + green + blue + light + black_inv) / 5) |>
  ungroup() |>
  select(soil, cd_mg_kg, day, n_mites, colour_index)

#same growth change as the calculation file for natural soil O/A control (58.1)
stopifnot(abs(100 - colour_index$colour_index[colour_index$soil == "natural_oa" &
                                                colour_index$cd_mg_kg == 0 &
                                                colour_index$day == 14] - 58.1) < 0.05)

#individual mites, with the same normalisation (to the day-0 mean of the dose)
mite_index <- growth |>
  filter(found) |>
  group_by(soil, cd_mg_kg) |>
  mutate(across(c(red, green, blue, light), \(x) x / mean(x[day == 0]) * 100),
         black_inv = (100 - key_black) / mean(100 - key_black[day == 0]) * 100) |>
  ungroup() |>
  mutate(colour_index = (red + green + blue + light + black_inv) / 5)

#mites found on each day (out of 5) and growth change on day 14
growth_table <- colour_index |>
  group_by(soil, cd_mg_kg) |>
  summarise(found_day9 = n_mites[day == 9][1], found_day14 = n_mites[day == 14][1],
            growth_change_d14 = round(100 - colour_index[day == 14][1], 1),
            .groups = "drop") |>
  complete(soil, cd_mg_kg, fill = list(found_day9 = 0L, found_day14 = 0L))
growth_table

soil_order <- c("natural_oa", "p1_pre", "p1_post", "p2_pre", "p2_post", "p3_pre")
g10 <- ggplot(mutate(colour_index, dose = factor(cd_mg_kg),
                     soil = factor(soil, levels = soil_order)),
              aes(x = day, y = colour_index, colour = dose, shape = dose)) +
  geom_point(data = mutate(mite_index, dose = factor(cd_mg_kg),
                           soil = factor(soil, levels = soil_order)),
             alpha = 0.3, size = 1.4,
             position = position_jitter(width = 0.3, height = 0, seed = 1)) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 2.2) +
  scale_colour_manual(values = col_dose, name = "Cd added (mg/kg)") +
  scale_shape_manual(values = shape_dose, name = "Cd added (mg/kg)") +
  scale_x_continuous(breaks = c(0, 3, 6, 9, 14)) +
  facet_wrap(~ soil, nrow = 2, labeller = labeller(soil = lab_soil)) +
  labs(x = "Day", y = "Colour index (day 0 = 100)", caption = credit)
g10
ggsave("figures/09_mite_growth_colour.png", g10, width = 11, height = 6.5, bg = "white")

#4. Mite sensitivity and soil properties ------------------------------------
#Cropped soils: Brazilian lab (pH in CaCl2, OM by oxidation, CEC at pH 7), Ap
# layer after cropping (the soil used in the test). Native soils: UC Davis
# (pH in water, OM by loss on ignition, CEC estimated from the cations); O/A is
# the mean of the O and A horizons, which were mixed for the tests.
#Values from different methods are not comparable between the two groups
whc_mean <- whc |> group_by(soil) |> summarise(whc_pct = mean(whc_pct, na.rm = TRUE))

cropped_props <- soil |>
  filter(period == "post", layer_order == 1) |>
  transmute(soil = paste0(profile, "_post"), lab = "Brazil",
            ph = ph_cacl2, om_pct = om_g_dm3 / 10, cec_cmolc = cec_mmolc_dm3 / 10,
            cr_mg_kg, cu_mg_kg)

natural_props <- ucdavis |>
  filter(sample == "natural", variable %in% c("ph", "om_loi", "cec_estimated")) |>
  mutate(soil = case_when(horizon %in% c("o", "a") ~ "natural_oa",
                          horizon == "ae" ~ "natural_ae")) |>
  filter(!is.na(soil)) |>
  group_by(soil, variable) |>
  summarise(value = mean(value), .groups = "drop") |>
  pivot_wider(names_from = variable, values_from = value) |>
  transmute(soil, lab = "UC Davis", ph, om_pct = om_loi, cec_cmolc = cec_estimated)

sensitivity <- bind_rows(cropped_props, natural_props) |>
  left_join(whc_mean, by = "soil") |>
  left_join(dr_table |>
              filter(determined) |>
              select(soil, endpoint, ed50) |>
              pivot_wider(names_from = endpoint, values_from = ed50),
            by = "soil") |>
  mutate(across(where(is.double), \(x) round(x, 2)))
sensitivity
