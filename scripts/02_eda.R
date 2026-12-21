#02_eda.R --------------------------------------------------------------------
#Exploratory data analysis (EDA) of the APA do Timburi soils
#Run after scripts/01_prepare_data.R
#With n = 1 to 5 layers per group, the exploration uses the raw points, with
# no boxplots, no mean bars and no hypothesis tests

library(tidyverse)

dir.create("figures", showWarnings = FALSE)

#Okabe-Ito palette (colourblind-friendly), always with shape as a second cue
col_period   <- c("pre"  = "#E69F00",   #orange = before cropping
                  "post" = "#0072B2")   #blue = after cropping
shape_period <- c("pre" = 16, "post" = 17)
lab_period   <- c("pre" = "Before cropping", "post" = "After cropping")

col_profile   <- c("p1" = "#D55E00",    #vermilion = hilltop, more Cr
                   "p2" = "#009E73")    #green = upper slope, more fertile
shape_profile <- c("p1" = 16, "p2" = 15)
lab_profile   <- c("p1" = "P1 (hilltop)", "p2" = "P2 (upper slope)")

lab_var <- c(clay_g_kg     = "Clay (g/kg)",
             om_g_dm3      = "OM (g/dm³)",
             ph_cacl2      = "pH (CaCl₂)",
             cec_mmolc_dm3 = "CEC (mmolc/dm³)",
             cu_mg_kg      = "Cu (mg/kg)",
             cr_mg_kg      = "Cr (mg/kg)")

theme_set(theme_minimal(base_size = 12) +
            theme(plot.title = element_text(face = "bold"),
                  plot.caption = element_text(colour = "grey40", size = 9),
                  panel.grid.minor = element_blank(),
                  strip.text = element_text(face = "bold"),
                  legend.position = "top"))
credit <- "By @runaweay"

#Reference values for Cr (mg/kg)
qrv_cr        <- 40   #quality reference value, VRQ (Cetesb, 2021)
background_cr <- 35   #sandstone soils (Alloway, 2013)

#1. Read data ----------------------------------------------------------------
soil <- read_csv("data/processed/soil_analysis.csv") |>
  mutate(period = factor(period, levels = c("pre", "post")),
         #the "50+" layer of p1 post has no bottom; in the figures it gets
         # 20 cm only so that it shows
         bottom_fig = coalesce(depth_bottom_cm, depth_top_cm + 20),
         mid_fig    = (depth_top_cm + bottom_fig) / 2)

glimpse(soil)
count(soil, profile, period)

#2. Cr against clay and against the reference values -------------------------
#No index is computed, only the measured contents and whether each layer is
# above the published references (Cetesb QRV and soils on sandstone)
cr_overview <- soil |>
  transmute(profile, period, layer, cr_mg_kg, clay_g_kg,
            above_qrv  = cr_mg_kg > qrv_cr,
            above_sand = cr_mg_kg > background_cr)
cr_overview

#3. Thickness-weighted means over the same depth range -----------------------
#Before and after cropping do not have the same layers, so they are compared
# from 0 to 'lim' cm
#depth_mean(): cuts the layers at 'lim' and takes the thickness-weighted mean
#input: table of one profile and the lower limit (cm).
#output: one row per period with the means.
depth_mean <- function(data, lim) {
  data |>
    mutate(bottom = pmin(coalesce(depth_bottom_cm, Inf), lim),
           thickness = pmax(bottom - depth_top_cm, 0)) |>
    filter(thickness > 0) |>
    group_by(profile, period) |>
    summarise(across(c(cr_mg_kg, cu_mg_kg, om_g_dm3, ph_cacl2, cec_mmolc_dm3,
                       p_resin_mg_dm3),
                     \(x) round(weighted.mean(x, thickness), 2)),
              range_cm = paste0("0-", lim), .groups = "drop")
}
#p2 post has only the 0-24 cm layer, hence the smaller limit
means <- bind_rows(depth_mean(filter(soil, profile == "p1"), 50),
                   depth_mean(filter(soil, profile == "p2"), 24))
means

#4. Correlation only within p1 before cropping (n = 5) -----------------------
#No p-values, since with n = 5 Spearman can only take a few values.
#Pooling p1 and p2 would mix the difference between profiles with the
# relationship between variables
p1_pre <- filter(soil, profile == "p1", period == "pre")
cor(select(p1_pre, sand_g_kg, silt_g_kg, clay_g_kg, om_g_dm3, cec_mmolc_dm3),
    select(p1_pre, cu_mg_kg, cr_mg_kg), method = "spearman") |>
  round(2)

#5. Figures ------------------------------------------------------------------
#5.1 Depth profiles
g01 <- soil |>
  pivot_longer(all_of(names(lab_var)), names_to = "var", values_to = "value") |>
  mutate(var = factor(var, levels = names(lab_var))) |>
  ggplot(aes(x = value, colour = period, shape = period)) +
  geom_segment(aes(xend = value, y = depth_top_cm, yend = bottom_fig),
               linewidth = 1, alpha = 0.8, na.rm = TRUE) +
  geom_point(aes(y = mid_fig), size = 2.5, na.rm = TRUE) +
  scale_y_reverse() +
  scale_colour_manual(values = col_period, labels = lab_period, name = NULL) +
  scale_shape_manual(values = shape_period, labels = lab_period, name = NULL) +
  facet_grid(profile ~ var, scales = "free_x",
             labeller = labeller(var = lab_var, profile = lab_profile)) +
  labs(x = NULL, y = "Depth (cm)", caption = credit)
g01
ggsave("figures/01_depth_profiles.png", g01, width = 12, height = 6, bg = "white")

#5.2 Cr with analytical uncertainty and reference values
#If the before and after bars overlap, the difference is within measurement error
ref_cr <- tibble(x = c(background_cr, qrv_cr),
                 label = c("Sandstone background", "Cetesb QRV"),
                 hj = c(1.05, -0.05), type = c("dotted", "dashed"))

g02 <- soil |>
  #label on the left only for e2 of p2, which sits next to ap after cropping
  mutate(left = profile == "p2" & layer == "e2",
         x_lab = if_else(left, cr_mg_kg - cr_uncertainty, cr_mg_kg + cr_uncertainty),
         hj = if_else(left, 1.3, -0.3)) |>
  ggplot(aes(x = cr_mg_kg, y = mid_fig, colour = period, shape = period)) +
  geom_vline(data = ref_cr, aes(xintercept = x, linetype = type),
             colour = "grey40", show.legend = FALSE) +
  scale_linetype_identity() +
  geom_text(data = ref_cr, aes(x = x, y = 0, label = label, hjust = hj),
            inherit.aes = FALSE, vjust = 0, size = 3, colour = "grey30") +
  geom_linerange(aes(xmin = cr_mg_kg - cr_uncertainty, xmax = cr_mg_kg + cr_uncertainty),
                 linewidth = 0.8) +
  geom_point(size = 2.5) +
  geom_text(aes(x = x_lab, label = layer, hjust = hj),
            size = 3, colour = "grey20", show.legend = FALSE) +
  scale_x_continuous(expand = expansion(mult = c(0.12, 0.12))) +
  scale_y_reverse() +
  scale_colour_manual(values = col_period, labels = lab_period, name = NULL) +
  scale_shape_manual(values = shape_period, labels = lab_period, name = NULL) +
  facet_wrap(~ profile, labeller = labeller(profile = lab_profile)) +
  labs(x = "Cr (mg/kg) ± analytical uncertainty", y = "Depth (cm)",
       caption = credit)
g02
ggsave("figures/02_cr_uncertainty_references.png", g02, width = 9, height = 5, bg = "white")

#5.3 Cr against clay (before cropping)
#If Cr were controlled only by clay, the points would follow a single trend
g03 <- soil |>
  filter(period == "pre") |>
  #label on the left only for e1 of p2, which sits next to e2
  mutate(hj = if_else(profile == "p2" & layer == "e1", 1.5, -0.7)) |>
  ggplot(aes(x = clay_g_kg, y = cr_mg_kg, colour = profile, shape = profile)) +
  geom_point(size = 3) +
  geom_text(aes(label = layer, hjust = hj), size = 3, colour = "grey20",
            show.legend = FALSE) +
  scale_colour_manual(values = col_profile, labels = lab_profile, name = NULL) +
  scale_shape_manual(values = shape_profile, labels = lab_profile, name = NULL) +
  expand_limits(x = 0, y = 0) +
  labs(x = "Clay (g/kg)", y = "Cr (mg/kg)", caption = credit)
g03
ggsave("figures/03_cr_clay.png", g03, width = 6.5, height = 5, bg = "white")
