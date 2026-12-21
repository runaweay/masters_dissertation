# Potentially toxic metals in Anthrosols of the Timburi EPA

**Author:** Mariana dos Santos Moreno (@runaweay); **Licenses:** MIT and CC BY 4.0

This is an exploratory analysis of the data from my master's dissertation, "Caracterização de metais potencialmente tóxicos em Antropossolos na APA do Timburi, Presidente Prudente/SP: implicações para o Antropoceno" (UNESP, 2026, FAPESP funding), done with what I learned in the course *Visualización de datos medioambientales con R* (AGP3141-1, PUC Chile). Following the general objective of the dissertation, it characterizes the presence of potentially toxic metals (PTMs) in Anthrosols under conventional sweet potato (*Ipomoea batatas*) cropping, through the morphology and physico-chemistry of the soils, sampled before and after one crop cycle. It also analyses toxicity tests of Cd with the oribatid mite *Oppia nitens*. The history of land use and the debate on Anthrosols in the Anthropocene are in the dissertation and are not analysed here.

⚠️ **The sample size is small.** There are 2 soil profiles, each sample is one layer of a profile (not a replicate), and the layers sampled before and after cropping are different. The analysis is, therefore, descriptive ⚠️

> To see the results, go to the report (<https://runaweay.github.io/masters_dissertation/>). The report contains the context, the methods, the figures, the conclusions and the references.

## 📂 Contents

- [Exploratory questions](#exploratory-questions)
- [Where the data come from](#where-the-data-come-from)
- [Repository structure](#repository-structure)
- [Data dictionary](#data-dictionary)
- [Data validation](#data-validation)
- [Reproducibility](#reproducibility)
- [Use of artificial intelligence](#use-of-artificial-intelligence)
- [Credits](#credits)
- [How to cite](#how-to-cite)
- [License](#license)

## ❓ Exploratory questions {#exploratory-questions}

1.  Which PTMs (As, Cd, Pb, Cu and Cr) are present in the soils, and do they exceed the São Paulo state guideline values (Cetesb) or the geochemical background of sandstone soils?
2.  How do the contents compare with the published reference values, and do the two laboratories agree on the same sample?
3.  Do clay, iron oxides or phosphate fertilization explain the distribution of Cr along the profiles?
4.  Did metal contents change after one crop cycle beyond the analytical uncertainty?
5.  Which morphological and physico-chemical marks of tillage (compaction, buried organic matter, weak textural gradient) do the Anthrosols carry?
6.  How toxic is Cd to *Oppia nitens* in each soil, and is the toxicity related to soil properties?

## 🧪 Where the data come from {#where-the-data-come-from}

Fieldwork and laboratory analyses were carried out for the dissertation, in the Timburi EPA (Presidente Prudente, São Paulo, Brazil), on soils developed from the Adamantina sandstone. The toxicity tests, the fertility of the native forest soil and a check of the metals of one sample were done at UC Davis in 2025, during an exchange in the laboratory of Prof. Olukayode Jegede.

- **Sampling design**: two trenches in areas where sweet potato is grown, P1 on the hilltop and P2 on the upper slope, about 1.8 km apart. Each trench was opened before (P1 on 2024-02-12, P2 on 2024-04-13) and after the crop cycle (P1 on 2024-09-29, P2 on 2024-08-17), with one sample per layer identified in the field. A third profile (P3, lower slope) was only sampled before cropping, for the ecotoxicological tests, and is kept in the chemistry and physics tables only.
- **Laboratory methods**: fertility by ion exchange resin, organic matter by sulfochromic oxidation and pH in CaCl₂ (Laboratório de Fertilidade do Solo, Ilha Solteira); bulk density by the core method and particle size by the pipette method, before cropping only (LabSolos, FCT/UNESP); As, Cd, Pb, Cu and Cr by acid digestion (USEPA 3050B) and ICP-OES (LABB, Blumenau).
- **Original files**: `data/raw/brazilian_soils_characteristics.xlsx`, with several tables stacked in each sheet, and the laboratory reports, transcribed in `data/raw/metals_lab_results.csv` (one PDF per sample, plus corrected versions for P1) and `data/raw/chemistry_lab_results.csv` (fertility reports of every sample of P1, P2 and P3). Particle size comes from the pipette method worksheet of the laboratory (`data/raw/particle_size_lab_worksheet.xlsx`), with the raw weights of three replicates per layer, and bulk density from the laboratory core sheet, transcribed in `data/raw/bulk_density_lab_sheet.csv` (ring volume and weights of one core per layer). `scripts/01_prepare_data.R` reads all of them and writes the tidy tables. Metals and chemistry come from the reports, particle size and bulk density are recalculated from the laboratory sheets, and the spreadsheet is used as a check. The morphology of P2 was not correct in the spreadsheet and was copied from the dissertation (Quadro 17).
- **UC Davis analyses**: fertility of four horizons of the native forest soil (O, A, AE, Bt) and metals of the Ap layer of P1 after cropping, analysed by the UC Davis Analytical Laboratory and transcribed in `data/raw/ucdavis_lab_results.csv`. The metals are of the same sample the Brazilian laboratory analysed, run there to check whether the two laboratories agreed, so they are a comparison between laboratories and not a background value.
- **Mite tests**: `data/raw/mites/` holds the reproduction test (`reproduction_test.xlsx`, OECD 232, 28 days, 15 adults per replicate, Cd 0 to 1200 mg/kg), the growth test by colour of the mites (`growth_colour_calculation.xlsx`, Jegede et al. 2023, days 0 to 14, Cd 0, 200 and 400 mg/kg; `growth_colour_updated.xlsx` is a later version, see issue 18) and the water holding capacity of the soils used (`water_holding_capacity.xlsx`).
- **Lab reports**: the PDFs are kept locally in `data/raw/lab_reports/` (`metals/original/`, `metals/corrected/`, `chemistry/`, `physics/` and `ucdavis/`, named by `sample_id`) but are not published, since they contain personal data of the client. The two transcribed tables keep every reported value with its report number or validation key and dates. The fertility reports are scanned images, so they were transcribed by reading and checked through their internal consistency (SB, CEC, V, Ca/CEC, Mg/CEC and m all add up) and against the spreadsheet. Every sample of every profile now comes from a report.

## 📁 Repository structure {#repository-structure}

```         
masters_dissertation/
├── index.qmd           #final report (home page of the website)
├── _quarto.yml         #website configuration
├── data/
│   ├── raw/            #original spreadsheet, particle size worksheet, mite test files and the tables transcribed from the lab reports and sheets (never edited by hand)
│   └── processed/      #tidy tables, one per topic, and the analysis table
├── scripts/
│   ├── 01_prepare_data.R   #reads the spreadsheet and lab results, fixes layer metadata, validates and writes data/processed
│   ├── 02_eda.R            #exploration, enrichment indices and figures
│   ├── 03_hypothesis.R     #analyses guided by the dissertation's hypothesis (comparison with reference values, change vs uncertainty, Cr sources, classification criteria)
│   ├── 04_mites.R          #toxicity of Cd to Oppia nitens (dose-response curves, growth by colour, link to soil properties)
│   ├── functions.R         #validate_soils(), flag_rows() and helpers for Munsell colours and depth means (not numbered: sourced by other files, not run on its own)
│   ├── references.bib      #report bibliography
│   └── apa.csl             #APA 7 citation style
├── figures/            #figures from 02_eda.R (01-03), 03_hypothesis.R (04-07) and 04_mites.R (08-09)
├── docs/               #rendered website (GitHub Pages)
├── renv/, renv.lock    #package versions
└── LICENSE             #MIT (code); data and figures under CC BY 4.0
```

## 📖 Data dictionary {#data-dictionary}

All tables are joined by `sample_id`, in the format `profile_period_order` (e.g. `p1_pre_3`). Text values are lowercase with `_` instead of spaces. Missing values = `NA`.

### Tables

| File | One row = | Variables |
|------------------------|------------------------|------------------------|
| `processed/soil_chemistry.csv` | layer (n = 15; P1, P2 and P3) | layer metadata + `p_resin_mg_dm3`, `om_g_dm3`, `ph_cacl2`, `k_mmolc_dm3`, `ca_mmolc_dm3`, `mg_mmolc_dm3`, `h_al_mmolc_dm3`, `al_mmolc_dm3`, `sb_mmolc_dm3`, `cec_mmolc_dm3`, `v_pct`, `m_pct`, `chemistry_source` |
| `processed/soil_physics.csv` | layer, before cropping only (n = 10) | layer metadata + `texture_class`, `bulk_density_kg_dm3`, `bulk_density_source`, `sand_g_kg`, `silt_g_kg`, `clay_g_kg`, `n_replicates` |
| `processed/soil_particle_size_replicates.csv` | replicate of the pipette analysis (n = 24; P1 and P2 before cropping) | `sample_id`, `ws_sample` and `replicate` (position in the worksheet), `analysis_date`, `sand_pct`, `silt_pct`, `clay_pct`, `used_in_mean` |
| `raw/chemistry_lab_results.csv` | layer with a fertility report (n = 9) | `report_key` (validation key), `request_date`, `issue_date`, `sample_label_report`, `sample_id`, the chemistry variables, `al_mmolc_dm3`, `ca_cec_pct`, `mg_cec_pct`, `m_pct` |
| `raw/bulk_density_lab_sheet.csv` | core (n = 8; P1 and P2 before cropping) | `trench`, `ws_sample`, `ws_label`, `sample_id`, `sheet_date`, `ring_volume_cm3`, `weight_initial_g`, `weight_final_g`, `soil_mass_g`, `bulk_density_reported` |
| `raw/metals_lab_results.csv` | lab report × element (n = 20 × 5) | `report_id`, `report_version` (0 = original, 1 = corrected), `current`, `sample_id`, `element`, `below_limit`, `result`, `unit_reported`, `lod_reported`, `loq_reported`, `uncertainty_reported`, `method`, `analysis_date` |
| `processed/soil_metals.csv` | layer × element (n = 12 × 5) | layer metadata + `element`, `unit`, `value`, `below_limit`, `reported_limit`, `lod_reported`, `loq_reported`, `uncertainty`, `unit_reported`, `method`, `analysis_date`, `report_id`, `report_version` |
| `processed/soil_morphology.csv` | layer of P1 and P2 before cropping (n = 8) | layer metadata + moist and dry colour (name and Munsell), boundary, structure, pores and consistence |
| `raw/ucdavis_lab_results.csv` | analysis × variable (n = 60) | `work_request` (26S026 fertility, 26M014 metals), `sample` (natural, p1_post), `horizon` (o, a, ae, bt, ap), `duplicate`, `variable`, `result`, `unit`, `below_mdl`, `mdl`, `method`, `analysis_date` |
| `processed/ucdavis_results.csv` | horizon × variable, duplicates averaged | `work_request`, `sample`, `horizon`, `variable`, `unit`, `method`, `mdl`, `value`, `below_mdl`, `n_analyses` |
| `processed/mites_reproduction.csv` | replicate of the reproduction test (n = 84) | `soil` (natural_oa, natural_ae, p1_post, p2_post), `cd_mg_kg`, `replicate`, `adults_initial` (15), `adults`, `juveniles` |
| `processed/mites_growth_colour.csv` | mite × day of the growth test (n = 450) | `soil` (natural_oa, p1_pre, p1_post, p2_pre, p2_post, p3_pre), `cd_mg_kg`, `replicate` (a), `day`, `mite`, `found`, `red`, `green`, `blue`, `key_black`, `light` |
| `processed/soil_whc.csv` | replicate (n = 21) | `soil`, `replicate`, `soil_g`, `final_weight_g`, `rejected`, `whc_pct` |
| `processed/soil_analysis.csv` | layer of P1 and P2 (n = 12) | chemistry + `cu_mg_kg`, `cr_mg_kg`, `cu_uncertainty`, `cr_uncertainty` + physics |

### Expected values per variable

| Variable | Type | Unit | Expected values | NA |
|---------------|---------------|---------------|---------------|---------------|
| `sample_id` | identifier | \- | unique per layer | no |
| `profile` | categorical | \- | p1 (hilltop), p2 (upper slope), p3 (lower slope) | no |
| `period` | categorical | \- | pre, post (before and after cropping) | no |
| `layer_order` | integer | \- | 1 = top layer | no |
| `layer` | categorical | \- | horizon name in lowercase (e1, ebt, bt1, ap...) | no |
| `depth_top_cm`, `depth_bottom_cm` | numeric | cm | 0 - 150 | `depth_bottom_cm` yes (open layer) |
| `bottom_open` | logical | \- | TRUE = the layer continues below ("+" in the field description) | no |
| `p_resin_mg_dm3` | numeric | mg/dm³ | ≥ 0 | yes (P3 none) |
| `om_g_dm3` | numeric | g/dm³ | ≥ 0 | no |
| `ph_cacl2` | numeric | \- | 3 - 8 | no |
| `k_`, `ca_`, `mg_`, `h_al_mmolc_dm3` | numeric | mmolc/dm³ | ≥ 0 | no |
| `al_mmolc_dm3` | numeric | mmolc/dm³ | ≥ 0 | yes (P1 after cropping and P3, no lab report) |
| `sb_mmolc_dm3` | numeric | mmolc/dm³ | = K + Ca + Mg | no |
| `cec_mmolc_dm3` | numeric | mmolc/dm³ | = SB + (H+Al) | no |
| `v_pct` | numeric | \% | 0 - 100; = 100 × SB / CEC | no |
| `m_pct` | numeric | \% | 0 - 100; = 100 × Al / (SB + Al) | yes (as `al_mmolc_dm3`) |
| `chemistry_source` | categorical | \- | lab_report or spreadsheet | no |
| `texture_class` | categorical | \- | sand, loamy_sand, sandy_loam, sandy_clay_loam | no |
| `bulk_density_kg_dm3` | numeric | kg/dm³ | 1.0 - 1.9; = soil mass / ring volume | no |
| `bulk_density_source` | categorical | \- | lab_sheet or spreadsheet (P3) | no |
| `sand_`, `silt_`, `clay_g_kg` | numeric | g/kg | the three add up to 1000; mean of the replicates used | yes (P3 not analysed) |
| `n_replicates` | integer | \- | replicates in the mean (2 or 3) | yes (P3) |
| `used_in_mean` | logical | \- | FALSE = replicate left out of the mean in the original worksheet | no |
| `element` | categorical | \- | as, cd, pb, cu, cr | no |
| `unit` | categorical | \- | mg_kg for every metal | no |
| `unit_reported` | categorical | \- | unit in the lab report (mg_dm3 for Cu of P1 in the original reports) | no |
| `report_version` | integer | \- | 0 = original report, 1 = corrected report | no |
| `current` | logical | \- | TRUE = version in force for that report | no |
| `value` | numeric | mg/kg | ≥ 0 | yes, when below the limit |
| `below_limit` | logical | \- | TRUE = reported as "\<0.1000" | no |
| `lod_reported`, `loq_reported`, `uncertainty` | numeric | mg/kg | as reported by the laboratory | yes (Cu of P1 in the original reports; Cu uncertainty of `p1_post_1`) |

## ✅ Data validation {#data-validation}

`validate_soils()` (`scripts/functions.R`) checks the chemistry table against this dictionary, with a unique `sample_id`, valid `profile` and `period`, pH between 3 and 8, V between 0 and 100% and SB = K + Ca + Mg. `flag_rows()` applies the same rules row by row and adds a `flag` column (TRUE = the row breaks a rule) and a `reason` column. Both run in `01_prepare_data.R` and at the start of the report.

Measured values are kept as reported. Issues found when checking the spreadsheet against the dissertation and the lab reports:

1.  `p2_pre_3` (Bt). SB is 75.7 in the spreadsheet, but K + Ca + Mg = 77.5, and CEC and V only match 77.5. The fertility report gives 77.5, which is used.
2.  Cu of P1. In the original reports, Cu was given in mg/dm³ by an internal procedure (PO 205), analysed on another date, with no LOD, LOQ or uncertainty. After this was questioned, the laboratory issued corrected reports (version 1) giving Cu in mg/kg by USEPA 3050B and 6010C, like the other metals, with the same numbers. These corrected reports are used. The numbers are identical to two decimals (7.19 became 7.1900), and the laboratory confirmed by e-mail that the results were correct and only the method reference was wrong in the original reports.
3.  Corrected report 10821/2025.1 (`p1_post_1`) gives, for Cu, a LOD of 0.0333 (0.3333 in every other result) and an uncertainty of "11" (about 15% of the value elsewhere). Its analysis date (2026-08-12) is the date of the review. The Cu value (9.57) is used, and its uncertainty is set to NA.
4.  Cu of P2 was always reported in mg/kg by USEPA 3050B. The mg/dm³ label in the spreadsheet was a typing error.
5.  The LOD (0.3333) and LOQ (0.1) look swapped in the lab reports themselves, since the LOD should be the smaller one (LOQ ≈ 3.3 × LOD). Kept as reported.
6.  The spreadsheet cut the results to two decimals instead of rounding them (61.0652 became 61.06). `01_prepare_data.R` uses the reports and checks that no difference exceeds 0.01.
7.  The corrected reports include sample 10813/2025, from the same batch (same proposal and date), which belongs to another study supervised by the same advisor. It was left out and is not stored in this project.
8.  Layers of P1 after cropping have different names in each source (ap/e/bt in the chemistry sheet, e1/bt1/bt2 in the metals sheet, e-1/bt1/bt2 in the lab reports). The names published in the dissertation (Table 3, ap/bt/e) are used and tables are joined by layer order.
9.  The P2 morphology in the spreadsheet is a copy of P1 and was replaced by Quadro 17 of the dissertation.
10. Depth of `p2_pre_2` was 0-21 cm in the spreadsheet and was corrected to 8-21 cm.
11. The OC column was dropped. It exists for only some samples, its unit (mg/kg, as printed in the fertility report itself) does not match, and it equals OM / 1.724.
12. P3 depths differ between chemistry (c2 22-43, c3 45-60+) and physics (c2 22-45+).
13. Particle size and bulk density were measured only before cropping, on the assumption that they do not change with one crop cycle. The dissertation therefore used the before-cropping values in the after-cropping correlations and PCA, and the files used then are not in this repository.
14. In the particle size worksheet, the means of two layers leave out one replicate each (the third replicate of `p1_pre_4`, with about 2 points less clay, and the first of `p2_pre_2`, with about 5 points less sand than the other two), with no recorded reason (the means came already calculated from the laboratory). They are left out here too, so that the means match Table 6, and are kept in `soil_particle_size_replicates.csv` with `used_in_mean = FALSE`. Including them changes the means by at most 17 g/kg of sand and 7 g/kg of clay, and no result changes (texture classes, Cr/clay ratios and the rank order of clay within P1 stay the same).
15. Trench 2 in the particle size worksheet and in the bulk density sheet lists the layers in reverse order (1 = Bt, 3 = E1). The match with `sample_id` was checked against Table 5 and Table 6.
16. The bulk density sheet cut two values to two decimals instead of rounding them (`p1_pre_4` 1.597 written 1.59, `p2_pre_1` 1.625 written 1.62). Bulk density is recalculated from the weights and the ring volume.
17. The dissertation mentions three cores per layer, but bulk density was measured on one core per layer, as in the laboratory sheet.
18. The two colour files of the growth test (`growth_colour_calculation.xlsx` and `growth_colour_updated.xlsx`) have different values for the same mites in 10 to 13 of the 18 treatments, from day 0 on. The calculation file matches the dissertation (Tabela 2) and has all five days, so it is used; who made the later version and why is not known.
19. The dissertation mentions three replicates per treatment in the growth test, but the files have only replicate A (5 mites per soil and dose). The 5 mites are not independent replicates, and a mite not found may be dead or lost in the soil.
20. In the reproduction test, the controls of the native soils produced few juveniles (about 4 to 6 per replicate, against 42 and 58 in P1 and P2), and two Cd treatments of the native soils have isolated high counts (55 and 54 juveniles). These counts were confirmed and are kept. As in the dissertation, the EC50 of the native soils could not be determined.
21. The native soil was analysed at UC Davis with methods different from the Brazilian laboratory (pH in water, OM by loss on ignition, CEC estimated from the cations, Olsen P), so its fertility is compared with P1 and P2 only in order of magnitude.
22. On the same Ap sample of P1 after cropping, the two laboratories agree on Cu (9.6 and 9 mg/kg) and on the absence of Cd, but not on the rest. UC Davis found 67.5 mg/kg of Cr against 38.9 mg/kg in Brazil, and detected Pb (6.5 mg/kg) and As (0.95 mg/kg) where the Brazilian laboratory reported less than 0.1 mg/kg. The digestions differ (aqua regia against HNO3:HCl), but that does not explain the Pb. The absolute contents therefore carry more uncertainty than the reports state; the comparisons within the dissertation, all from the same laboratory and method, are unaffected.
23. In the water holding capacity sheet, one replicate of the native soil O was rejected ("n") and is NA.
24. `Brazilian_growth.xlsx` and `Brazilian_growth_results.xlsx`, received with the mite files, are the reproduction test in a wide layout and were not stored, since they repeat `reproduction_test.xlsx`.
25. The reports of P1 after cropping and of P3 appeared after the first version of this repository. Every value they share with the spreadsheet matches, and they add exchangeable Al and aluminium saturation (m), which the spreadsheet does not have.
26. In the report of P1 after cropping the layers are named Camada 1, Ap/E - Camada 2 and Bt - Camada 3, while the dissertation (Table 3) names them Ap, Bt and E in that order. The published names are kept and the tables are joined by layer order, but the two disagree for layers 2 and 3.
27. The report of P1 after cropping also holds a sample of another site (Sítio Okimoto), and the report of P3 after harvest three samples of another site (Araribóia). Neither belongs to this study and neither was transcribed.
28. P3 after harvest (0-20 and 20-40 cm) is in `chemistry_lab_results.csv` and in `soil_chemistry.csv`, but not in the report, since P3 was only used for the mite test, which took the 0-22 cm layer sampled before planting.

## 🔁 Reproducibility {#reproducibility}

Developed with R 4.6.2 and Quarto. Package versions are recorded in `renv.lock`; the main ones are tidyverse, readxl, munsell, drc and knitr.

1.  Clone the repository and open `masters_dissertation.Rproj` in RStudio:

    ``` bash
    git clone https://github.com/runaweay/masters_dissertation.git
    ```

2.  Install the packages with the same versions: `renv::restore()`. If `munsell` or `drc` are missing from `renv.lock`, install them once with `install.packages(c("munsell", "drc"))` and record them with `renv::snapshot()`.

3.  Run `scripts/01_prepare_data.R`: reads the spreadsheet, the particle size worksheet, the bulk density sheet and the two lab results tables, validates the data and writes the six tables in `data/processed/`.

4.  Run `scripts/02_eda.R`: compares the contents with the reference values, computes the depth-weighted means and saves the exploratory figures in `figures/`.

5.  Run `scripts/03_hypothesis.R`: runs the analyses guided by the dissertation's hypothesis and saves figures 04 to 07 in `figures/`.

6.  Run `scripts/04_mites.R`: fits the dose-response curves of the mite tests (the LC50 and EC50 match the dissertation) and saves figures 08 and 09 in `figures/`.

7.  In the Terminal, run `quarto render`: validates the data again and builds the report in `docs/`, published with GitHub Pages.

## 👾 Use of artificial intelligence {#use-of-artificial-intelligence}

I used Claude (Anthropic) to convert the spreadsheet into tidy tables, transcribe the lab reports, check both against the dissertation, write the scripts, translate the project into English and organize the repository, and as support to draft texts. I reviewed and adjusted all the content, and the analysis decisions are my own.

## 🙌 Credits {#credits}

- Prof. Dr. João Osvaldo Rodrigues Nunes, advisor of the master's dissertation, and FAPESP, for the funding.
- Prof. Sara Acevedo, for the course *Visualización de datos medioambientales con R*, its materials and examples.
- Prof. Olukayode Jegede (UC Davis), for hosting the exchange (BEPE-FAPESP) and for the mite tests and their calculations.
- The laboratories that ran the analyses (Laboratório de Fertilidade do Solo, Ilha Solteira; LabSolos, FCT/UNESP; LABB, Blumenau; UC Davis Analytical Laboratory).
- Okabe-Ito colour palette, colourblind-friendly.
- R packages: tidyverse, readxl, munsell, drc, knitr and renv; report built with Quarto.

## 📝 How to cite {#how-to-cite}

Moreno, M. S. (2026). *Potentially toxic metals in Anthrosols of the APA do Timburi* \[Software and data\]. GitHub. https://github.com/runaweay/masters_dissertation

For the original study, cite the dissertation: Moreno, M. S. (2026). *Caracterização de metais potencialmente tóxicos em Antropossolos na APA do Timburi, Presidente Prudente/SP: implicações para o Antropoceno* \[Master's dissertation, Universidade Estadual Paulista\]. FCT/UNESP.

## ⚖️ License {#license}

The code is released under the [MIT License](LICENSE). The data in `data/` and the figures are released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/): they can be reused with credit to Mariana dos Santos Moreno (@runaweay).
