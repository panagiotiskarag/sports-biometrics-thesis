Sports Biometric Data Management & Readiness-Adaptive Training Simulation


# DESIGN AND IMPLEMENTATION OF A
FRAMEWORK FOR THE MANAGEMENT AND
ANALYSIS OF SPORTS BIOMETRIC DATA TO
OPTIMIZE TRAINING - thesis

Undergraduate thesis implementation in **MATLAB** investigating how biometric and workload indicators can support individualized daily training decisions through a transparent, reproducible simulation framework.

- **Author:** Panagiotis Karagiannis
- **Advisor:** Theofilos Chrysikos
- **Institution:** University of Thessaly — School of Science, Department of Computer Science & Telecommunications (Lamia, 2026)
- **Primary Script:** `KARAGIANNIS_SPORTS_BIOMETRICS_v1_0.m`

Overview

Athletes exposed to the same training microcycle exhibit different physiological responses due to baseline fitness, recovery dynamics, and accumulated fatigue. This project implements a controlled **6-week (42-day)** simulation of **24 synthetic athletes** across three profiles (**Endurance**, **Mixed**, **Recreational**) comparing two training policies under shared common random numbers (exogenous stress and measurement noise):

- **Fixed-Plan (Baseline):** Executes the scheduled 4-session weekly microcycle (days 1, 2, 4, and 6; nominal weekly load `166.15 a.u.`, `576` sessions per policy) without adapting to daily athlete state.
- **Readiness-Adaptive:** Computes a composite readiness score (`0–100`) from normalized **HRV**, **resting heart rate (RHR)**, **previous HR recovery (HRR1)**, and **rolling 7-day load**, routing sessions into **Maintain** (`R >= 75`), **Reduce** (`60 <= R < 75`, `0.88x` intensity / `0.90x` duration), or **Recovery** (`R < 60`, intensity capped at `min(0.68 * planned, 0.52)` / `0.65x` duration).

Key Simulation Results (6 Weeks, 24 Athletes)

| Metric | Fixed-Plan | Readiness-Adaptive | Notes |

 **Mean Readiness (0–100)** | 67.61 | 72.96 | +5.35 points 
 **Low-Readiness Days (`R < 55`)** | 16.96% | 2.38% | -85.96% relative reduction 
 **High-Fatigue Days (`F > 0.65`)** | 7.34% | 1.29% | -82.43% relative reduction 
 **Cumulative Load (a.u.)** | 23,925.6 | 21,469.1 | **89.73%** retained 
**Mean HRR1 (bpm)** | 28.27 | 28.78 | +0.51 bpm 
 **Excess-Strain Sessions** | 51 | 0 | Rule-consistent elimination 
 **Total Sessions** | 576 | 576 | No session cancellations 

Adaptation was strongly profile-dependent: **Endurance** athletes retained ~94.08% of load (`70.83%` Maintain, `29.17%` Reduce, `0.00%` Recovery), **Mixed** ~90.45%, and **Recreational** ~80.33% (`19.44%` Maintain, `72.22%` Reduce, `8.33%` Recovery, with mean readiness rising from `54.24` to `66.43`).

## Generated Outputs & Figures

Running `KARAGIANNIS_SPORTS_BIOMETRICS_v1_0()` creates `KARAGIANNIS_RESULTS_v1_0/` containing:

- **CSV Tables (QA-verified: 2,016 daily rows, 1,008 per policy):**
  - `karagiannis_athlete_profiles.csv`
  - `karagiannis_daily_biometrics.csv`
  - `karagiannis_athlete_summary.csv`
  - `karagiannis_policy_summary.csv`
- **Figures:** `Figure_4_1` (athlete profile baselines) through `Figure_4_9` (athlete-level load/fatigue trade-off), covering microcycle structure, representative athlete trajectories, readiness distributions, strain indicators, load/readiness trade-offs, and adaptive decisions by profile.

## Usage

```matlab
% From MATLAB with the script directory on the path
KARAGIANNIS_SPORTS_BIOMETRICS_v1_0();
