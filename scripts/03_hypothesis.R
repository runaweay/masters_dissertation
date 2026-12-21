#03_hypothesis.R -------------------------------------------------------------
#Analyses guided by the hypothesis and objectives of the dissertation
#(Moreno, 2026): were the soils contaminated by PTMs from cropping, where does
#the Cr come from, and which anthropic marks do the profiles carry?
#Run after scripts/01_prepare_data.R. All analyses are descriptive and layer by
#layer (2 profiles, layers are not replicates), with no hypothesis tests

library(tidyverse)
source("scripts/functions.R")

dir.create("figures", showWarnings = FALSE)

#Okabe-Ito palette (colourblind-friendly), same colours as 02_eda.R
col_profile   <- c("p1" = "#D55E00", "p2" = "#009E73")
shape_profile <- c("p1" = 16, "p2" = 15)
lab_profile   <- c("p1" = "P1 (hilltop)", "p2" = "P2 (upper slope)")
shape_period  <- c("pre" = 16, "post" = 17)
lab_period    <- c("pre" = "Before cropping", "post" = "After cropping")

theme_set(theme_minimal(base_size = 12) +
            theme(plot.title = element_text(face = "bold"),
                  plot.caption = element_text(colour = "grey40", size = 9),
                  panel.grid.minor = element_blank(),
                  strip.text = element_text(face = "bold"),
                  legend.position = "top"))
credit <- "By @runaweay"

#Reference values (mg/kg). There is no local background: the only sample
# analysed abroad is the Ap layer of P1 after cropping, not a native soil
backgrounds <- tribble(
  ~element, ~reference,                 ~ref_value,
  "cr",     "Sandstone soils (Alloway)", 35,
  "cr",     "Cetesb QRV",                40,
  "cu",     "Sandstone soils (Alloway)",  2,
  "cu",     "Cetesb QRV",                35
)

#Comparison between laboratories: UC Davis analysed the same Ap layer of P1
# after cropping (work request 26M014) to check the Brazilian results
cross_lab <- read_csv("data/processed/ucdavis_results.csv") |>
  filter(work_request == "26M014") |>
  select(variable, ucdavis = value, below_mdl_ucdavis = below_mdl,
         mdl_ucdavis = mdl, method)
cross_lab

#1. Data --------------------------------------------------------------------
soil  <- read_csv("data/processed/soil_analysis.csv") |>
  mutate(period = factor(period, levels = c("pre", "post")))
morph <- read_csv("data/processed/soil_morphology.csv")
phys  <- read_csv("data/processed/soil_physics.csv")

#2. How do the contents compare with the published reference values? ---------
#No contamination index is computed: the dissertation compared the measured
# contents with the references, so this is the same comparison
comparison <- soil |>
  select(sample_id, profile, period, layer, cu_mg_kg, cr_mg_kg) |>
  pivot_longer(c(cu_mg_kg, cr_mg_kg), names_to = "element", values_to = "value") |>
  mutate(element = str_remove(element, "_mg_kg")) |>
  left_join(backgrounds, by = "element", relationship = "many-to-many") |>
  mutate(above_reference = value > ref_value)

comparison |>
  group_by(element, reference, ref_value, profile) |>
  summarise(min = min(value), max = max(value),
            n_above = sum(above_reference), n = n(), .groups = "drop")

#3. Did cropping change metal contents beyond measurement error? ------------
#Thickness-weighted means over the same depth range (P1 0-50 cm, P2 0-24 cm),
# with the laboratory uncertainty propagated to the mean and to the difference
change <- bind_rows(
  depth_mean_u(filter(soil, profile == "p1"), 50, "cr_mg_kg", "cr_uncertainty"),
  depth_mean_u(filter(soil, profile == "p2"), 24, "cr_mg_kg", "cr_uncertainty"),
  depth_mean_u(filter(soil, profile == "p1"), 50, "cu_mg_kg", "cu_uncertainty"),
  depth_mean_u(filter(soil, profile == "p2"), 24, "cu_mg_kg", "cu_uncertainty")
) |>
  pivot_wider(names_from = period, values_from = c(mean, u)) |>
  mutate(difference = mean_post - mean_pre,
         u_difference = sqrt(u_pre^2 + u_post^2),
         beyond_uncertainty = abs(difference) > u_difference,
         across(where(is.double), \(x) round(x, 2)))
change

#4. Where does the Cr come from? ----------------------------------------------
#4.1 Phosphate fertilisers: if they were the source, Cr and Cu would rise with P
g04 <- soil |>
  pivot_longer(c(cu_mg_kg, cr_mg_kg), names_to = "element", values_to = "value") |>
  mutate(element = if_else(element == "cr_mg_kg", "Cr (mg/kg)", "Cu (mg/kg)")) |>
  ggplot(aes(x = p_resin_mg_dm3, y = value, colour = profile, shape = period)) +
  geom_point(size = 3) +
  scale_x_log10() +
  scale_colour_manual(values = col_profile, labels = lab_profile, name = NULL) +
  scale_shape_manual(values = shape_period, labels = lab_period, name = NULL) +
  facet_wrap(~ element, scales = "free_y") +
  expand_limits(y = 0) +
  labs(x = "Resin P (mg/dm³, log scale)", y = NULL, caption = credit)
g04
ggsave("figures/04_p_resin_metals.png", g04, width = 9, height = 4.5, bg = "white")

#5. Which anthropic marks do the profiles carry? ------------------------------
#5.1 Criteria used to classify the profiles (SiBCS; Curcio et al., 2004)
# - textural ratio = mean clay of the Bt layers / mean clay of the E layers
#   (the A horizon was removed, so E is the surface); a textural B needs > 1.8
#   when the surface has < 150 g/kg of clay and > 1.7 between 150 and 400
# - clay activity = CEC (cmolc/kg) x 1000 / clay (g/kg); Ta >= 27, Tb < 27
# - V >= 50% in the B = eutrophic; m = aluminium saturation
#CEC in mmolc/dm3 / 10 = cmolc/dm3, taken as cmolc/kg (volumetric lab measure)
pre <- filter(soil, period == "pre") |>
  mutate(group = case_when(str_starts(layer, "bt") ~ "b",
                           layer %in% c("e1", "e2") ~ "e",
                           TRUE ~ "transition"))

criteria <- pre |>
  group_by(profile) |>
  summarise(clay_e = mean(clay_g_kg[group == "e"]),
            clay_b = mean(clay_g_kg[group == "b"]),
            textural_ratio = clay_b / clay_e,
            ratio_needed = if_else(clay_e < 150, 1.8, 1.7),
            clay_activity_b = mean(cec_mmolc_dm3[group == "b"] / 10 * 1000 /
                                     clay_g_kg[group == "b"]),
            v_b = mean(v_pct[group == "b"]),
            m_max = max(m_pct),
            .groups = "drop") |>
  mutate(activity_class = if_else(clay_activity_b >= 27, "Ta", "Tb"),
         base_status = if_else(v_b >= 50, "eutrophic", "dystrophic"),
         across(where(is.double), \(x) round(x, 2)))
criteria

#5.2 Profile sketches with the moist Munsell colour of each layer
sketch <- morph |>
  bind_cols(parse_munsell(morph$munsell_moist)) |>
  mutate(colour = munsell_hex(notation),
         bottom = coalesce(depth_bottom_cm, depth_top_cm + 20),
         x = if_else(profile == "p1", 1, 2.2)) |>
  left_join(select(soil, sample_id, cr_mg_kg), by = "sample_id") |>
  mutate(label = paste0(layer, "  ", notation, "\nCr ", round(cr_mg_kg, 1), " mg/kg"))

g06 <- ggplot(sketch) +
  geom_rect(aes(xmin = x - 0.4, xmax = x + 0.4, ymin = depth_top_cm,
                ymax = bottom, fill = colour), colour = "white", linewidth = 0.8) +
  geom_text(aes(x = x, y = (depth_top_cm + bottom) / 2, label = label),
            colour = "white", size = 3, lineheight = 0.9) +
  scale_fill_identity() +
  scale_y_reverse(breaks = seq(0, 150, 25)) +
  scale_x_continuous(breaks = c(1, 2.2), labels = lab_profile) +
  labs(x = NULL, y = "Depth (cm)", caption = credit) +
  theme(panel.grid.major.x = element_blank())
g06
ggsave("figures/05_profile_sketches.png", g06, width = 6, height = 7, bg = "white")

#5.3 Comparing the two profiles before cropping: all layers + median
#(no boxplots: with 3 to 5 layers per profile, quartiles would be misleading)
lab_var <- c(clay_g_kg = "Clay (g/kg)", om_g_dm3 = "OM (g/dm³)",
             ph_cacl2 = "pH (CaCl₂)", cec_mmolc_dm3 = "CEC (mmolc/dm³)",
             v_pct = "V (%)", m_pct = "Al saturation, m (%)",
             cu_mg_kg = "Cu (mg/kg)", cr_mg_kg = "Cr (mg/kg)")

pre_long <- pre |>
  pivot_longer(all_of(names(lab_var)), names_to = "var", values_to = "value") |>
  mutate(var = factor(var, levels = names(lab_var)))

g07 <- ggplot(pre_long, aes(x = profile, y = value, colour = profile, shape = profile)) +
  stat_summary(fun = median, geom = "crossbar", width = 0.5, linewidth = 0.4,
               colour = "grey40") +
  geom_point(size = 2.5, position = position_jitter(width = 0.08, height = 0, seed = 1)) +
  scale_colour_manual(values = col_profile, labels = lab_profile, name = NULL) +
  scale_shape_manual(values = shape_profile, labels = lab_profile, name = NULL) +
  scale_x_discrete(labels = c(p1 = "P1", p2 = "P2")) +
  facet_wrap(~ var, scales = "free_y", nrow = 2,
             labeller = labeller(var = lab_var)) +
  expand_limits(y = 0) +
  labs(x = NULL, y = NULL, caption = credit)
g07
ggsave("figures/06_profiles_dotplot.png", g07, width = 11, height = 6, bg = "white")

#5.4 Depth anomalies: in an undisturbed Argisol, bulk density usually rises and
# OM falls with depth; departures mark compaction or mixing by tillage
g08 <- phys |>
  filter(profile %in% c("p1", "p2")) |>
  left_join(select(pre, sample_id, om_g_dm3), by = "sample_id") |>
  mutate(bottom = coalesce(depth_bottom_cm, depth_top_cm + 20),
         mid = (depth_top_cm + bottom) / 2) |>
  pivot_longer(c(bulk_density_kg_dm3, om_g_dm3), names_to = "var", values_to = "value") |>
  mutate(var = if_else(var == "om_g_dm3", "OM (g/dm³)", "Bulk density (kg/dm³)")) |>
  ggplot(aes(x = value, colour = profile, shape = profile)) +
  geom_segment(aes(xend = value, y = depth_top_cm, yend = bottom), linewidth = 1) +
  geom_path(aes(y = mid), linewidth = 0.4, linetype = "dotted") +
  geom_point(aes(y = mid), size = 2.5) +
  scale_y_reverse() +
  scale_colour_manual(values = col_profile, labels = lab_profile, name = NULL) +
  scale_shape_manual(values = shape_profile, labels = lab_profile, name = NULL) +
  facet_wrap(~ var, scales = "free_x") +
  labs(x = NULL, y = "Depth (cm)", caption = credit)
g08
ggsave("figures/07_depth_anomalies.png", g08, width = 9, height = 5, bg = "white")
