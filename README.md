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

<a id="exploratory-questions"></a>

## ❓ Exploratory questions {#exploratory-questions}

1.  Which PTMs (As, Cd, Pb, Cu and Cr) are present in the soils, and do they exceed the São Paulo state guideline values (Cetesb) or the geochemical background of sandstone soils?
2.  How do the contents compare with the published reference values, and do the two laboratories agree on the same sample?
3.  Do clay, iron oxides or phosphate fertilization explain the distribution of Cr along the profiles?
4.  Did metal contents change after one crop cycle beyond the analytical uncertainty?
5.  Which morphological and physico-chemical marks of tillage (compaction, buried organic matter, weak textural gradient) do the Anthrosols carry?
6.  How toxic is Cd to *Oppia nitens* in each soil, and is the toxicity related to soil properties?

<a id="where-the-data-come-from"></a>

## 🧪 Where the data come from {#where-the-data-come-from}

Fieldwork and laboratory analyses were carried out for the dissertation, in the Timburi EPA (Presidente Prudente, São Paulo, Brazil), on soils developed from the Adamantina sandstone. The toxicity tests, the fertility of the native forest soil and a check of the metals of one sample were done at UC Davis in 2025, during an exchange in the laboratory of Prof. Olukayode Jegede.

- **Sampling design**: two trenches in areas where sweet potato is grown, P1 on the hilltop and P2 on the upper slope, about 1.8 km apart. Each trench was opened before (P1 on 2024-02-12, P2 on 2024-04-13) and after the crop cycle (P1 on 2024-09-29, P2 on 2024-08-17), with one sample per layer identified in the field. A third profile (P3, lower slope) was only sampled before cropping, for the ecotoxicological tests, and is kept in the chemistry and physics tables only.
- **Laboratory methods**: described in the [Methods of the report](https://runaweay.github.io/masters_dissertation/#methods). In short, fertility, particle size and bulk density in Brazil, metals by USEPA 3050B and ICP-OES, and the mite tests and the fertility of the native forest soil at UC Davis.
- **Original files**: the dissertation spreadsheet (`data/raw/brazilian_soils_characteristics.xlsx`), the laboratory reports transcribed in `data/raw/metals_lab_results.csv` and `data/raw/chemistry_lab_results.csv`, the pipette worksheet with the raw weights of three replicates per layer (`data/raw/particle_size_lab_worksheet.xlsx`), the core sheet for bulk density (`data/raw/bulk_density_lab_sheet.csv`) and the UC Davis results (`data/raw/ucdavis_lab_results.csv`). `scripts/01_prepare_data.R` reads all of them and writes the tidy tables, taking metals and chemistry from the reports, recalculating particle size and bulk density from the laboratory sheets and using the spreadsheet as a check.
- **Mite tests**: `data/raw/mites/` holds the reproduction test (OECD 232, 28 days, 15 adults per replicate, Cd 0 to 1200 mg/kg), the growth test by colour of the mites (Jegede et al. 2023, days 0 to 14, Cd 0, 200 and 400 mg/kg, in two versions of the file) and the water holding capacity of the soils used.
- **Lab reports**: the PDFs are kept locally in `data/raw/lab_reports/` and are not published, since they carry personal data of the client. The transcribed tables keep every reported value with its report number or validation key and its dates.

<a id="repository-structure"></a>

## 📁 Repository structure {#repository-structure}

```         
masters_dissertation/
├── masters_dissertation.Rproj
├── index.qmd           #final report (home page of the website)
├── _quarto.yml         #website configuration
├── data/
│   ├── raw/            #original spreadsheet, particle size worksheet, mite test files and the tables transcribed from the lab reports and sheets (never edited by hand)
│   └── processed/      #tidy tables, one per topic, and the analysis table
├── scripts/
│   ├── 01_prepare_data.R   #reads the spreadsheet and lab results, fixes layer metadata, validates and writes data/processed
│   ├── 02_eda.R            #exploration, comparison with the reference values and figures
│   ├── 03_hypothesis.R     #analyses guided by the dissertation's hypothesis (comparison with reference values, change vs uncertainty, Cr sources, classification criteria)
│   ├── 04_mites.R          #toxicity of Cd to Oppia nitens (dose-response curves, growth by colour, link to soil properties)
│   ├── functions.R         #validate_soils(), flag_rows() and helpers for Munsell colours and depth means (not numbered: sourced by other files, not run on its own)
│   ├── references.bib      #report bibliography
│   └── apa.csl             #APA 7 citation style
├── images/             #location map of the study area
├── figures/            #figures from 02_eda.R (01-03), 03_hypothesis.R (04-07) and 04_mites.R (08-09)
├── docs/               #rendered website (GitHub Pages)
├── renv/, renv.lock    #package versions
└── LICENSE             #MIT (code); data and figures under CC BY 4.0
```

<a id="data-dictionary"></a>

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
| `al_mmolc_dm3` | numeric | mmolc/dm³ | ≥ 0 | no |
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

<a id="data-validation"></a>

## ✅ Data validation {#data-validation}

`validate_soils()` (`scripts/functions.R`) checks the chemistry table against this dictionary, with a unique `sample_id`, valid `profile` and `period`, pH between 3 and 8, V between 0 and 100% and SB = K + Ca + Mg. `flag_rows()` applies the same rules row by row and adds a `flag` column (TRUE = the row breaks a rule) and a `reason` column. Both run in `01_prepare_data.R` and at the start of the report.

The transcriptions were checked before use. Each fertility report was confirmed through its own internal consistency, since SB, CEC, V, Ca/CEC, Mg/CEC and m have to add up, and the metal results were compared with the spreadsheet with a tolerance of 0.01 mg/kg. Particle size and bulk density are recalculated in the script from the raw weights of the laboratory worksheets and checked against the published tables. Values below the detection limit stay as NA with `below_limit = TRUE`, with nothing imputed, and the replicates that the laboratory left out of its own means are kept in `soil_particle_size_replicates.csv` with `used_in_mean = FALSE`.

<a id="reproducibility"></a>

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

6.  Run `scripts/04_mites.R`: fits the dose-response curves of the mite tests and saves figures 08 and 09 in `figures/`.

7.  In the Terminal, run `quarto render`: validates the data again and builds the report in `docs/`, published with GitHub Pages.

<a id="use-of-artificial-intelligence"></a>

## 👾 Use of artificial intelligence {#use-of-artificial-intelligence}

I used Claude (Anthropic) to convert the spreadsheet into tidy tables, transcribe the lab reports, organize the repository, and as support to draft texts. I reviewed and adjusted all the content, and the analysis decisions are my own.

<a id="credits"></a>

## 🙌 Credits {#credits}

- Prof. Dr. João Osvaldo Rodrigues Nunes, advisor of the master's dissertation, and FAPESP, for the funding.
- Prof. Sara Acevedo, for the course *Visualización de datos medioambientales con R*, its materials and examples.
- Prof. Olukayode Jegede (UC Davis), for hosting the exchange (BEPE-FAPESP) and for the mite tests and their calculations.
- The laboratories that ran the analyses (Laboratório de Fertilidade do Solo, Ilha Solteira; LabSolos, FCT/UNESP; LABB, Blumenau; UC Davis Analytical Laboratory).
- Okabe-Ito colour palette, colourblind-friendly.
- R packages: tidyverse, readxl, munsell, drc, knitr and renv; report built with Quarto.

<a id="how-to-cite"></a>

## 📝 How to cite {#how-to-cite}

Moreno, M. S. (2026). *Potentially toxic metals in Anthrosols of the Timburi EPA* \[Software and data\]. GitHub. https://github.com/runaweay/masters_dissertation

For the original study, cite the dissertation: Moreno, M. S. (2026). *Caracterização de metais potencialmente tóxicos em Antropossolos na APA do Timburi, Presidente Prudente/SP: implicações para o Antropoceno* \[Master's dissertation, Universidade Estadual Paulista\]. FCT/UNESP.

<a id="license"></a>

## ⚖️ License {#license}

The code is released under the [MIT License](LICENSE). The data in `data/` and the figures are released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/): they can be reused with credit to Mariana dos Santos Moreno (@runaweay).
