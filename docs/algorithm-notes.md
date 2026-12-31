# Algorithm Notes (Personal Baseline / Estimate)

This file records evidence and limitations for non-medical, on-device estimates added in this fork.
It is **not** medical advice and **not** a Garmin/Apple proprietary algorithm.

## Evidence checked (web search, 2026-12-31)

### HRV status (relative to personal baseline)
- RMSSD/HRV is commonly used as an autonomic/recovery marker, but values vary widely across individuals and contexts; personal-baseline comparison is safer than population cutoffs.
  - Shaffer & Ginsberg, 2017 (Frontiers in Public Health): https://pmc.ncbi.nlm.nih.gov/articles/PMC5624990/
  - de Vries et al., 2023 (within-subject wearable HRV vs perceived fitness): https://pmc.ncbi.nlm.nih.gov/articles/PMC10195711/
  - Esco et al., 2025 narrative review (athlete HRV monitoring): https://pmc.ncbi.nlm.nih.gov/articles/PMC12787763/
- Apple Watch HRV can be useful but has measurement error/gaps; treat as trend/estimate.
  - Hernando et al., 2018 (Apple Watch HRV valid but missing beats/gaps): https://pmc.ncbi.nlm.nih.gov/articles/PMC6111985/
  - O’Grady et al., 2024 (Apple Watch Series 9/Ultra 2 underestimates HRV vs Polar/Kubios, MAE/MAPE reported): https://pmc.ncbi.nlm.nih.gov/articles/PMC11478500/

### Training load (ACWR)
- ACWR is a practical load-management heuristic (acute 7d vs chronic 28d often used), but association is not perfect prediction and thresholds are debated.
  - Gabbett, 2016 (training-injury prevention paradox): https://bjsm.bmj.com/content/50/5/273
  - Hulin et al., 2016 (ACWR and injury risk concept): https://doi.org/10.1136/bjsports-2015-095445
  - Hulin & Gabbett, 2019 (“association does not equal prediction”): https://bjsm.bmj.com/content/53/3/144
  - Gabbett, 2020 (debunking myths / practical guidance): https://bjsm.bmj.com/content/54/1/58

### Recovery ETA (estimate)
- Autonomic recovery after exercise depends on intensity/volume/individual factors and can range from hours to days; HRV/RHR/sleep can inform recovery but are noisy.
  - Stanley et al., 2013 (cardiac parasympathetic reactivation after exercise review): https://pubmed.ncbi.nlm.nih.gov/23093258/ (background)
  - Peçanha et al., 2014 (HR recovery/HRV post-exercise methodological review): https://pmc.ncbi.nlm.nih.gov/articles/PMC4202402/ (background)
  - Bellenger et al., 2016 (HRV and training status/recovery): https://pmc.ncbi.nlm.nih.gov/articles/PMC4737207/ (background)
  - Wearable recovery/HRV monitoring reviews (Esco et al., 2025): https://pmc.ncbi.nlm.nih.gov/articles/PMC12787763/

### Physiological tension/stress proxy (estimate, NOT emotion recognition)
- HRV relates to autonomic/stress/arousal regulation but cannot reliably identify specific emotions; use as physiological tension/stress-load trend.
  - Siegel et al., 2018 meta-analysis (emotion categories not cleanly separable by autonomic fingerprints): https://pmc.ncbi.nlm.nih.gov/articles/PMC5876074/
  - Pham et al., 2021 (wearable HRV & stress in daily life): https://pmc.ncbi.nlm.nih.gov/articles/PMC8172476/
  - Velmovitsky et al., 2023 (Apple Watch ECG HRV correlates with stress but limited): https://pmc.ncbi.nlm.nih.gov/articles/PMC10354549/
  - Hernando et al., 2018 (Apple Watch HRV responds in stress task; measurement gaps): https://pmc.ncbi.nlm.nih.gov/articles/PMC6111985/

## Implementation guardrails
- Labels/ETAs are **estimates** based on personal baseline trends.
- Do not present outputs as diagnosis, emotion detection, or Garmin-equivalent proprietary metrics.
- Prefer conservative wording and ranges when data quality is limited.
