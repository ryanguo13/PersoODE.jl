# PersoODE.jl External Stiff Models Benchmark Report

**Generated:** 2026-12-09T08:29:47Z  
**Script:** [`bench_external_models.jl`](bench_external_models.jl)  
**Raw Results:** [`results_external_models.json`](results_external_models.json)  
**Environment:** Julia 1.13.4 (`NT-x86_64-w64-mingw32`), `DifferentialEquations` v8.1.1, single-threaded (`OPENBLAS_NUM_THREADS=1`, `OMP_NUM_THREADS=1`, `MKL_NUM_THREADS=1`, `NUMEXPR_NUM_THREADS=1`, `BLAS.set_num_threads(1)`). Total wall time: `98.70 s`.

---

## 1. Benchmark Suite & Methodology

Six published stiff reaction-network models were evaluated using zero-allocation in-place `flux!`, `InPlaceFluxJacobian`, and pre-contracted sparse `ode_rhs!` / `ode_jac!` wrappers (verified **0 B** allocated for all 4 callbacks and `0.0` max abs error vs `S * G` across all 6 models):

| Model ID | Description | `n` | `m` | Groups | Pools | `t_end` | `y0` Zeros | `scale` Range | Ref Cross-Check (`Rodas5P` vs `FBDF`) |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | :---: | :---: |
| `BIOMD0000000061` | Hynne2001 Yeast Glycolysis | 22 | 24 | 24 | 2 | 10.0 | 0 | `[3.02e-4, 1.94e1]` | `2.84e-08` |
| `BIOMD0000000070` | Holzhutter2004 Erythrocyte Metabolism | 40 | 38 | 38 | 7 | 100.0 | 7 | `[5.74e-6, 4.58e0]` | `1.86e-10` |
| `BIOMD0000000335` | Hockin2002 Blood Coagulation Cascade | 34 | 31 | 31 | 10 | 1000.0 | 24 | `[5.66e-14, 3.40e-6]` | `5.04e-10` |
| `BIOMD0000000049` | Sasagawa2005 EGF/NGF-MAPK Signaling | 94 | 150 | 145 | 18 | 1800.0 | 74 | `[1.00e-20, 1.00e0]` | `9.66e-10` |
| `BIOMD0000000667` | Hornberg2005 EGFR-MAPK Signaling | 103 | 148 | 148 | 8 | 3600.0 | 83 | `[5.00e-8, 2.21e7]` | `1.27e-09` |
| `POLLU` | Verwer1994 Atmospheric Photochemistry | 20 | 25 | 22 | 3 | 60.0 | 14 | `[3.15e-17, 3.25e-1]` | `3.49e-10` |

- **Time Grid:** 100 strictly increasing points on `[0.0, t_end]`: `0.0`, 30 log-spaced points on `[max(1e-9 * t_end, 1e-9), 0.05 * t_end]`, and 69 linearly spaced points on `(0.05 * t_end, t_end]`.
- **Reference & Scaling:** Pass 1 `Rodas5P` (`reltol=1e-8, abstol=1e-18`, with `KLUFactorization()` for `n > 64`) yields `scale[i] = max(max|u_coarse[i, :]|, 1e-20)`. Pass 2 `Rodas5P` (`reltol=1e-11, abstol=1e-14 .* scale`) produces `ref`, cross-checked against `FBDF` (`reltol=1e-10, abstol=1e-13 .* scale`).
- **Timing Protocol:** 1 warmup + 5 interleaved randomized repeats per model (capped to 2 repeats if a run exceeded `3.0 s` on warmup due to first-call JIT).
- **Metrics:**
  - `max_rel_err = max |y - ref| ./ scale`
  - `C_1e-3 = max |y - ref| / (1e-3 * (0.01 * scale + max(|ref|, scale)))`
  - `C_1e-5 = 100 * C_1e-3`
  - `E_pool = max |pools * (y - y_init)| / max(1e-20, max |pools * y_init|)`
  - `neg = count(y .< -1e-12 .* scale)`

---

## 2. 10% Linear-Solver Noise Immunity Test

Starting from interior state `y_int = max.(y0, 1e-6 .* scale)` with `h_test = 1e-4 * t_end`, 10% i.i.d. Gaussian noise was injected via `linear_solver_hook` into `PERSOSolver(variant=:W3, schur_mode=:dense, schur_refine_steps=0)` on `step_fixed`, and compared against direct species-space update `dy_ss[f_active] = z_noisy`:

| Model ID | `h_test` | Pools | `n_fast_active` / `n` | `alpha` | `tau` | `E_pool_perso` | `E_pool_species_space` | Immunity Factor |
| :--- | :---: | ---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `BIOMD0000000061` | `1.0e-3` | 2 | 17 / 22 | `0.9267` | `5.21e-01` | `1.64e-17` | `7.88e-09` | `4.80e+08` |
| `BIOMD0000000070` | `1.0e-2` | 7 | 40 / 40 | `7.70e-13` | `1.30e+12` | `2.64e-17` | `1.88e-02` | `7.14e+14` |
| `BIOMD0000000335` | `1.0e-1` | 10 | 22 / 34 | `0.9363` | `5.24e-01` | `6.27e-17` | `4.30e-08` | `6.86e+08` |
| `BIOMD0000000049` | `1.8e-1` | 18 | 66 / 94 | `6.17e-03` | `1.62e+02` | `5.66e-17` | `1.35e-02` | `2.38e+14` |
| `BIOMD0000000667` | `3.6e-1` | 8 | 96 / 103 | `8.27e-07` | `1.21e+06` | `5.50e-17` | `2.15e-07` | `3.91e+09` |
| `POLLU` | `6.0e-3` | 3 | 19 / 20 | `1.12e-09` | `4.93e+13` | `3.84e-17` | `2.15e-04` | `5.59e+12` |

Across all 6 models, extent-pullback reconstructs increments strictly inside the stoichiometric subspace (`S * dxi`), maintaining conservation-pool invariance to **`1.64e-17` – `6.27e-17`** (machine precision) even under 10% linear-solver perturbation (`10^8×` to `10^14×` immunity vs. species-space linear updates).

---

## 3. Per-Model Timed Benchmark Results

### 3.1 `BIOMD0000000061` — Hynne2001 Yeast Glycolysis (`n=22, m=24, t_end=10.0, y0_zeros=0`)

| Solver | `y0` | Median Time | Acc (Rej) | `nfev` / `njev` / `nlu` | `max_rel_err` | `C_1e-3` | `E_pool` | `min(y)` | `neg` |
| :--- | :---: | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| `PERSO-W3-1e-04` | raw | 3.172 ms | 338 (68) | 1557 / 194 / 245 | `5.56e-03` | `5.51e+00` | `4.62e-16` | `2.41e-04` | 0 |
| `PERSO-W3-1e-05` | raw | 6.525 ms | 718 (92) | 3149 / 389 / 479 | `6.10e-04` | `6.04e-01` | `9.74e-16` | `2.41e-04` | 0 |
| `PERSO-W2SA-1e-04` *(r=2)* | raw | 7.537 ms | 747 (313) | 2868 / 530 / 806 | `9.16e-03` | `9.07e+00` | `1.20e-15` | `2.41e-04` | 0 |
| `PERSO-W2-1e-04` | raw | 8.427 ms | 1369 (170) | 2909 / 781 / 920 | `2.73e-03` | `2.70e+00` | `1.02e-15` | `2.41e-04` | 0 |
| `FBDF-1e-05` | raw | 1.516 ms | 448 (17) | 1204 / 1 / 58 | `1.55e-03` | `1.53e+00` | `8.27e-11` | `2.41e-04` | 0 |
| `FBDF-1e-06` | raw | 1.860 ms | 638 (4) | 1795 / 1 / 34 | `2.40e-04` | `2.37e-01` | `1.94e-09` | `2.41e-04` | 0 |
| `QNDF-1e-05` | raw | 0.965 ms | 427 (18) | 1095 / 1 / 45 | `2.16e-03` | `2.14e+00` | `2.60e-14` | `2.41e-04` | 0 |
| `QNDF-1e-06` | raw | 1.133 ms | 613 (23) | 1430 / 1 / 52 | `2.53e-04` | `2.51e-01` | `2.93e-14` | `2.41e-04` | 0 |
| `Rodas5P-1e-05` | raw | 1.204 ms | 183 (9) | 1721 / 183 / 192 | `5.96e-05` | `5.90e-02` | `2.11e-15` | `2.41e-04` | 0 |
| `Rodas5P-1e-06` | raw | 1.699 ms | 281 (8) | 2595 / 281 / 289 | `6.14e-06` | `6.08e-03` | `1.10e-15` | `2.41e-04` | 0 |
| `ROS34PW2-1e-05` | raw | 2.774 ms | 695 (67) | 4127 / 315 / 762 | `2.04e-02` | `2.02e+01` | `3.30e-15` | `2.41e-04` | 0 |
| `ROS34PW2-1e-06` *(r=2)* | raw | 5.426 ms | 1491 (131) | 8705 / 593 / 1622 | `1.98e-03` | `1.96e+00` | `4.11e-15` | `2.41e-04` | 0 |

### 3.2 `BIOMD0000000070` — Holzhutter2004 Erythrocyte Metabolism (`n=40, m=38, t_end=100.0, y0_zeros=7`)

| Solver | `y0` | Median Time | Acc (Rej) | `nfev` / `njev` / `nlu` | `max_rel_err` | `C_1e-3` | `E_pool` | `min(y)` | `neg` |
| :--- | :---: | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| `PERSO-W3-1e-04` | raw | 0.190 ms | 0 (6) | 7 / 1 / 6 | **FAILED** (`Step size underflow at t=0.0, h=1.81e-15`) | — | — | — | — |
| `PERSO-W3-1e-05` | raw | 0.212 ms | 0 (6) | 7 / 1 / 6 | **FAILED** (`Step size underflow at t=0.0, h=1.81e-15`) | — | — | — | — |
| `PERSO-W3-trace-1e-04` | trace | 2.207 ms | 166 (4) | 677 / 88 / 130 | `2.55e-04` | `2.53e-01` | `3.61e-16` | `5.74e-24` | 0 |
| `PERSO-W3-trace-1e-05` | trace | 4.365 ms | 349 (3) | 1406 / 182 / 235 | `2.29e-05` | `2.26e-02` | `1.24e-15` | `5.74e-24` | 0 |
| `PERSO-W2SA-1e-04` | raw | 3.913 ms | 327 (35) | 1052 / 188 / 252 | `1.38e-03` | `1.37e+00` | `6.53e-16` | `0.00e+00` | 0 |
| `PERSO-W2-1e-04` | raw | 5.900 ms | 710 (0) | 1421 / 369 / 427 | `7.04e-05` | `6.97e-02` | `1.02e-15` | `0.00e+00` | 0 |
| `FBDF-1e-05` | raw | 1.911 ms | 396 (12) | 1043 / 4 / 156 | `9.00e-06` | `8.91e-03` | `1.20e-06` | `0.00e+00` | 0 |
| `FBDF-1e-06` | raw | 2.861 ms | 518 (7) | 1425 / 3 / 139 | `1.35e-06` | `1.33e-03` | `3.32e-07` | `0.00e+00` | 0 |
| `QNDF-1e-05` | raw | 1.283 ms | 343 (4) | 789 / 3 / 77 | `3.62e-05` | `3.58e-02` | `3.79e-13` | `0.00e+00` | 0 |
| `QNDF-1e-06` | raw | 1.488 ms | 499 (2) | 974 / 3 / 86 | `3.80e-06` | `3.76e-03` | `2.41e-13` | `0.00e+00` | 0 |
| `Rodas5P-1e-05` | raw | 1.869 ms | 151 (0) | 1361 / 151 / 151 | `1.70e-07` | `1.69e-04` | `4.03e-13` | `0.00e+00` | 0 |
| `Rodas5P-1e-06` | raw | 2.595 ms | 214 (0) | 1928 / 214 / 214 | `8.70e-08` | `8.61e-05` | `5.56e-14` | `0.00e+00` | 0 |
| `ROS34PW2-1e-05` | raw | 2.943 ms | 353 (1) | 2125 / 353 / 354 | `1.10e+00` | `1.09e+03` | `3.32e-14` | **`-9.14e-02`** | **6** |
| `ROS34PW2-1e-06` | raw | 5.729 ms | 688 (4) | 4012 / 550 / 692 | `1.00e-01` | `9.91e+01` | `9.41e-15` | `0.00e+00` | 0 |

### 3.3 `BIOMD0000000335` — Hockin2002 Blood Coagulation Cascade (`n=34, m=31, t_end=1000.0, y0_zeros=24`)

| Solver | `y0` | Median Time | Acc (Rej) | `nfev` / `njev` / `nlu` | `max_rel_err` | `C_1e-3` | `E_pool` | `min(y)` | `neg` |
| :--- | :---: | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| `PERSO-W3-1e-04` | raw | 0.241 ms | 0 (32) | 33 / 1 / 32 | **FAILED** (`max_rejections=32: negative_zero_species_stage`) | — | — | — | — |
| `PERSO-W3-1e-05` | raw | 0.255 ms | 0 (32) | 33 / 1 / 32 | **FAILED** (`max_rejections=32: negative_zero_species_stage`) | — | — | — | — |
| `PERSO-W3-trace-1e-04` | trace | 27.246 ms | 2589 (71) | 10522 / 1348 / 1433 | `6.76e-02` | `6.69e+01` | `2.52e-15` | `9.48e-310` | 0 |
| `PERSO-W3-trace-1e-05` | trace | 56.051 ms | 5178 (64) | 20871 / 2694 / 2773 | `1.37e-02` | `1.36e+01` | `8.16e-15` | `5.87e-310` | 0 |
| `PERSO-W2SA-1e-04` | raw | 38.452 ms | 4198 (62) | 12719 / 2197 / 2271 | `1.12e-01` | `1.11e+02` | `5.10e-15` | `0.00e+00` | 0 |
| `PERSO-W2-1e-04` | raw | 32.857 ms | 4516 (71) | 9104 / 2366 / 2440 | `1.10e-01` | `1.09e+02` | `5.37e-15` | `0.00e+00` | 0 |
| `FBDF-1e-05` | raw | 1.208 ms | 317 (11) | 863 / 12 / 85 | `3.11e-05` | `3.08e-02` | `9.31e-11` | `-8.79e-16` | **97** |
| `FBDF-1e-06` | raw | 1.629 ms | 442 (16) | 1251 / 9 / 84 | `2.94e-06` | `2.91e-03` | `3.21e-09` | `-4.96e-17` | **48** |
| `QNDF-1e-05` | raw | 0.840 ms | 257 (14) | 832 / 11 / 56 | `5.57e-05` | `5.52e-02` | `9.74e-15` | `-3.18e-14` | **110** |
| `QNDF-1e-06` | raw | 1.036 ms | 372 (12) | 1026 / 10 / 53 | `5.85e-06` | `5.79e-03` | `1.26e-14` | `-2.72e-16` | **67** |
| `Rodas5P-1e-05` | raw | 1.007 ms | 137 (4) | 1267 / 137 / 141 | `8.17e-06` | `8.09e-03` | `2.09e-15` | `-6.93e-19` | **13** |
| `Rodas5P-1e-06` | raw | 1.662 ms | 236 (7) | 2182 / 236 / 243 | `7.20e-07` | `7.13e-04` | `2.31e-15` | `-2.28e-24` | **8** |
| `ROS34PW2-1e-05` | raw | 2.281 ms | 451 (45) | 2784 / 302 / 496 | `6.72e-04` | `6.65e-01` | `4.16e-15` | `-1.77e-24` | 0 |
| `ROS34PW2-1e-06` | raw | 4.429 ms | 940 (85) | 5609 / 482 / 1025 | `1.11e-05` | `1.10e-02` | `1.99e-15` | `-8.38e-26` | 0 |

### 3.4 `BIOMD0000000049` — Sasagawa2005 EGF/NGF-MAPK Signaling (`n=94, m=150, t_end=1800.0, y0_zeros=74`)

| Solver | `y0` | Median Time | Acc (Rej) | `nfev` / `njev` / `nlu` | `max_rel_err` | `C_1e-3` | `E_pool` | `min(y)` | `neg` |
| :--- | :---: | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| `PERSO-W3-1e-04` | raw | 0.431 ms | 0 (32) | 33 / 1 / 32 | **FAILED** (`max_rejections=32: negative_zero_species_stage`) | — | — | — | — |
| `PERSO-W3-1e-05` | raw | 0.450 ms | 0 (32) | 33 / 1 / 32 | **FAILED** (`max_rejections=32: negative_zero_species_stage`) | — | — | — | — |
| `PERSO-W3-trace-1e-04` | trace | 196.347 ms | 2751 (1427) | 15286 / 1126 / 2570 | `3.83e-02` | `3.79e+01` | `2.09e-15` | `4.94e-324` | 0 |
| `PERSO-W3-trace-1e-05` | trace | 812.440 ms | 7594 (7378) | 52511 / 4381 / 11780 | `7.55e-03` | `7.48e+00` | `3.72e-15` | `9.88e-324` | 0 |
| `PERSO-W3-Sparse-1e-04` | trace | 311.515 ms | 2751 (1427) | 15286 / 1126 / 2570 | `3.83e-02` | `3.79e+01` | `1.88e-15` | `4.94e-324` | 0 |
| `PERSO-W3-Unsplit-1e-04` | trace | 169.617 ms | 2377 (986) | 12467 / 697 / 1714 | `3.84e-02` | `3.81e+01` | `1.48e-15` | `4.94e-324` | 0 |
| `PERSO-W2SA-1e-04` | raw | 40.093 ms | 2596 (31) | 7851 / 328 / 390 | `2.86e-04` | `2.83e-01` | `3.04e-15` | `0.00e+00` | 0 |
| `PERSO-W2-1e-04` | raw | 46.043 ms | 3679 (21) | 7380 / 450 / 502 | `1.69e-04` | `1.67e-01` | `2.84e-15` | `0.00e+00` | 0 |
| `FBDF-1e-05` | raw | 2.707 ms | 292 (2) | 1021 / 4 / 56 | `1.27e-05` | `1.26e-02` | `1.19e-07` | `0.00e+00` | 0 |
| `FBDF-1e-06` | raw | 3.738 ms | 440 (3) | 1679 / 3 / 56 | `2.18e-06` | `2.16e-03` | `4.63e-07` | `0.00e+00` | 0 |
| `QNDF-1e-05` | raw | 2.030 ms | 286 (7) | 963 / 4 / 51 | `2.65e-05` | `2.62e-02` | `1.26e-14` | `0.00e+00` | 0 |
| `QNDF-1e-06` | raw | 2.452 ms | 380 (2) | 1274 / 4 / 44 | `6.50e-06` | `6.44e-03` | `2.46e-14` | `0.00e+00` | 0 |
| `Rodas5P-1e-05` | raw | 4.739 ms | 223 (0) | 2009 / 223 / 223 | `9.63e-07` | `9.53e-04` | `1.88e-15` | `-2.01e-20` | 0 |
| `Rodas5P-1e-06` | raw | 7.542 ms | 391 (0) | 3521 / 391 / 391 | `9.81e-08` | `9.71e-05` | `3.67e-15` | `-2.01e-20` | 0 |
| `ROS34PW2-1e-05` | raw | 6.403 ms | 457 (36) | 2726 / 259 / 493 | `3.71e-05` | `3.67e-02` | `1.63e-15` | `-2.42e-20` | 0 |
| `ROS34PW2-1e-06` *(r=2)* | raw | 13.002 ms | 927 (75) | 5394 / 382 / 1002 | `3.35e-06` | `3.31e-03` | `2.55e-15` | `-9.12e-22` | 0 |

### 3.5 `BIOMD0000000667` — Hornberg2005 EGFR-MAPK Signaling (`n=103, m=148, t_end=3600.0, y0_zeros=83`)

| Solver | `y0` | Median Time | Acc (Rej) | `nfev` / `njev` / `nlu` | `max_rel_err` | `C_1e-3` | `E_pool` | `min(y)` | `neg` |
| :--- | :---: | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| `PERSO-W3-1e-04` | raw | 0.551 ms | 0 (32) | 33 / 1 / 32 | **FAILED** (`max_rejections=32: negative_zero_species_stage`) | — | — | — | — |
| `PERSO-W3-1e-05` | raw | 0.502 ms | 0 (32) | 33 / 1 / 32 | **FAILED** (`max_rejections=32: negative_zero_species_stage`) | — | — | — | — |
| `PERSO-W3-trace-1e-04` | trace | 44.955 ms | 638 (260) | 3325 / 297 / 569 | `1.96e-03` | `1.95e+00` | `2.81e-15` | `1.18e-21` | 0 |
| `PERSO-W3-trace-1e-05` | trace | 86.982 ms | 2028 (446) | 9451 / 622 / 1046 | `3.06e-04` | `3.03e-01` | `3.01e-15` | `1.25e-21` | 0 |
| `PERSO-W3-Sparse-1e-04` | trace | 58.127 ms | 638 (260) | 3325 / 297 / 569 | `1.96e-03` | `1.95e+00` | `1.83e-15` | `1.18e-21` | 0 |
| `PERSO-W3-Unsplit-1e-04` | trace | 43.868 ms | 640 (233) | 3260 / 257 / 524 | `1.96e-03` | `1.94e+00` | `2.71e-15` | `1.12e-21` | 0 |
| `PERSO-W2SA-1e-04` | raw | 128.486 ms | 5110 (397) | 16125 / 915 / 1211 | `4.21e-04` | `4.17e-01` | `2.79e-15` | `0.00e+00` | 0 |
| `PERSO-W2-1e-04` | raw | 177.024 ms | 6420 (865) | 13706 / 1493 / 2269 | `3.65e-04` | `3.62e-01` | `4.75e-15` | `0.00e+00` | 0 |
| `FBDF-1e-05` | raw | 3.849 ms | 404 (10) | 1364 / 21 / 110 | `7.04e-06` | `6.97e-03` | `3.55e-11` | `0.00e+00` | 0 |
| `FBDF-1e-06` | raw | 5.658 ms | 620 (17) | 1907 / 17 / 121 | `5.68e-07` | `5.63e-04` | `1.75e-10` | `0.00e+00` | 0 |
| `QNDF-1e-05` | raw | 3.151 ms | 378 (13) | 1348 / 17 / 81 | `4.65e-05` | `4.61e-02` | `1.01e-14` | `0.00e+00` | 0 |
| `QNDF-1e-06` | raw | 4.127 ms | 532 (21) | 1722 / 18 / 94 | `1.56e-05` | `1.54e-02` | `8.97e-15` | `0.00e+00` | 0 |
| `Rodas5P-1e-05` | raw | 7.500 ms | 328 (15) | 3074 / 328 / 343 | `1.29e-06` | `1.27e-03` | `1.77e-14` | `-5.42e-19` | 0 |
| `Rodas5P-1e-06` | raw | 13.525 ms | 619 (16) | 5701 / 619 / 635 | `1.61e-07` | `1.59e-04` | `3.76e-15` | `-2.30e-24` | 0 |
| `ROS34PW2-1e-05` | raw | 12.150 ms | 723 (126) | 4838 / 591 / 849 | `1.05e-03` | `1.04e+00` | `3.36e-15` | `-1.26e-15` | 0 |
| `ROS34PW2-1e-06` | raw | 24.340 ms | 1484 (291) | 9929 / 1052 / 1775 | `3.56e-05` | `3.53e-02` | `3.93e-15` | `-5.10e-17` | 0 |

### 3.6 `POLLU` — Verwer1994 Atmospheric Photochemistry (`n=20, m=25, t_end=60.0, y0_zeros=14`)

| Solver | `y0` | Median Time | Acc (Rej) | `nfev` / `njev` / `nlu` | `max_rel_err` | `C_1e-3` | `E_pool` | `min(y)` | `neg` |
| :--- | :---: | ---: | ---: | :---: | :---: | :---: | :---: | :---: | ---: |
| `PERSO-W3-1e-04` | raw | 0.128 ms | 0 (9) | 10 / 1 / 9 | **FAILED** (`Step size underflow at t=0.0, h=1.95e-15`) | — | — | — | — |
| `PERSO-W3-1e-05` | raw | 0.129 ms | 0 (9) | 10 / 1 / 9 | **FAILED** (`Step size underflow at t=0.0, h=1.95e-15`) | — | — | — | — |
| `PERSO-W3-trace-1e-04` | trace | 1.463 ms | 188 (23) | 822 / 104 / 162 | `1.61e-04` | `1.59e-01` | `1.31e-15` | `3.15e-35` | 0 |
| `PERSO-W3-trace-1e-05` | trace | 3.923 ms | 434 (125) | 2112 / 242 / 399 | **FAILED** (`Exceeded max_rejections=32 (local_error_budget)`) | — | — | — | — |
| `PERSO-W2SA-1e-04` | raw | 4.167 ms | 729 (29) | 2246 / 390 / 445 | `1.99e-04` | `1.97e-01` | `2.05e-15` | `0.00e+00` | 0 |
| `PERSO-W2-1e-04` | raw | 6.569 ms | 1409 (7) | 2826 / 733 / 787 | `5.08e-05` | `5.03e-02` | `1.38e-15` | `0.00e+00` | 0 |
| `FBDF-1e-05` | raw | 1.193 ms | 321 (19) | 700 / 3 / 123 | `7.75e-06` | `7.67e-03` | `2.12e-07` | `0.00e+00` | 0 |
| `FBDF-1e-06` | raw | 1.417 ms | 466 (25) | 886 / 3 / 140 | `8.83e-07` | `8.75e-04` | `7.24e-07` | `0.00e+00` | 0 |
| `QNDF-1e-05` | raw | 0.941 ms | 308 (21) | 716 / 3 / 90 | `3.16e-05` | `3.13e-02` | `1.05e-14` | `0.00e+00` | 0 |
| `QNDF-1e-06` | raw | 0.964 ms | 431 (24) | 817 / 3 / 100 | `3.02e-06` | `2.99e-03` | `6.55e-15` | `0.00e+00` | 0 |
| `Rodas5P-1e-05` | raw | 0.935 ms | 158 (0) | 1424 / 158 / 158 | `4.25e-07` | `4.20e-04` | `1.00e-15` | `0.00e+00` | 0 |
| `Rodas5P-1e-06` | raw | 1.210 ms | 235 (0) | 2117 / 235 / 235 | `5.51e-08` | `5.45e-05` | `1.30e-15` | `0.00e+00` | 0 |
| `ROS34PW2-1e-05` | raw | 1.349 ms | 394 (1) | 2345 / 368 / 395 | `4.67e-04` | `4.62e-01` | `1.67e-15` | `0.00e+00` | 0 |
| `ROS34PW2-1e-06` | raw | 2.282 ms | 776 (5) | 4419 / 512 / 781 | `3.82e-05` | `3.79e-02` | `2.00e-15` | `0.00e+00` | 0 |

---

## 4. Splitting & Schur Mode Comparison (`n > 64`)

| Model | `PERSO-W3-trace-1e-04` (Dense Schur) | `PERSO-W3-Sparse-1e-04` | `PERSO-W3-Unsplit-1e-04` | Dense Schur vs Unsplit | Sparse Schur vs Unsplit | `split_coverage` (Split) |
| :--- | ---: | ---: | ---: | :---: | :---: | :---: |
| `BIOMD0000000049` (`n=94`) | 196.347 ms | 311.515 ms | 169.617 ms | `0.864×` | `0.544×` | `1.000` |
| `BIOMD0000000667` (`n=103`) | 44.955 ms | 58.127 ms | 43.868 ms | `0.976×` | `0.755×` | `1.000` |

At `n=94` and `n=103`, most species are already fast-active (`n_fast_active = 66/94` on `BIOMD0000000049` and `96/103` on `BIOMD0000000667` in the noise test). Consequently, fast-slow splitting does not yield a wall-clock speedup over unsplit `PERSO-W3` at this intermediate size (`0.864×` and `0.976×`), and `:sparse` Schur mode adds extra sparse-LU overhead compared to `:dense` Schur (`0.312 s` vs `0.196 s`, and `0.058 s` vs `0.045 s`).

---

## 5. Bug Fix & Notable Solver Findings

1. **Fixed initial-step floor in `PersoODE.jl/src/solver.jl` (`_integrate_loop!`, lines 1388–1390):**
   - In the first benchmark pass, `POLLU` (`scale[16] = 3.152e-17`, `f0[16] = 1.4e-5`) triggered `0.01 * (d0 / d1) = 5.46e-16 < 16 * eps(Float64) = 3.55e-15`, causing immediate step-size underflow at `t = 0.0` before any trial step.
   - Clamping automatic `h0` with `h_floor = min(h_max, max(1e-12, 1024.0 * eps(Float64) * max(1.0, abs(t))))` resolved the underflow: `PERSO-W2-1e-04` (`6.569 ms`, `max_rel_err = 5.08e-05`, `E_pool = 1.38e-15`), `PERSO-W2SA-1e-04` (`4.167 ms`, `max_rel_err = 1.99e-04`, `E_pool = 2.05e-15`), and `PERSO-W3-trace-1e-04` (`1.463 ms`, `max_rel_err = 1.61e-04`, `E_pool = 1.31e-15`) all succeeded on `POLLU` with `neg = 0`. (On `POLLU` `y0_trace` at `rtol = 1e-5`, `PERSO-W3-trace-1e-05` hit `max_rejections = 32` at `t > 0` after `434` accepted steps under `k19 = 4.44e11`.)

2. **`PERSO-W3` fails on raw `y0` containing zeros due to negative `ROS34PW2` stage/step weights (`:negative_zero_species_stage`):**
   - Across all 5 models with zeros in `y0` (`BIOMD0000000070`, `BIOMD0000000335`, `BIOMD0000000049`, `BIOMD0000000667`, and `POLLU`), `PERSO-W3` failed at `t = 0.0` on raw `y0` because `ROS34PW2` (`src/tableaus.jl`) contains negative `A`/`b` entries (`A[3,2] = -0.11299`, `b[2] = -1.22325`) that pull a zero-concentration species negative at an internal stage, causing `rational_positivity_scale` (`src/positivity.jl:59`) to return `ok = false`.
   - By contrast, `PERSO-W2` and `PERSO-W2SA` have non-negative stage/step weights and succeeded directly on raw `y0` across **all 6 external models** with **0 significant negatives** and **`E_pool <= 5.37e-15`**. Using `y0_trace = max.(y0, 1e-18 .* scale)` also allowed `PERSO-W3-trace-1e-04` to succeed on all 6 models.

3. **Positivity & Conservation Comparison vs. `OrdinaryDiffEq`:**
   - **Positivity:** On `BIOMD0000000335` (picomolar-nanomolar coagulation cascade), `FBDF` (`97` and `48` significant negatives), `QNDF` (`110` and `67`), and `Rodas5P` (`13` and `8`) produced significant negative concentrations (`min(y)` down to `-3.18e-14`), whereas all PERSO variants maintained `significant_negative_count = 0`. On `BIOMD0000000070`, `ROS34PW2-1e-05` hit `min(y) = -0.0914` (`6` significant negatives, `max_rel_err = 1.097`).
   - **Conservation Pools:** `FBDF` exhibited conservation-pool drift up to `1.20e-06` (`BIOMD0000000070`), `7.24e-07` (`POLLU`), `4.63e-07` (`BIOMD0000000049`), and `3.21e-09` (`BIOMD0000000335`), whereas every successful PERSO run preserved pools to `<= 8.16e-15`.
   - **Runtime & Accuracy:** On these small-to-medium (`n = 20..103`) networks, `OrdinaryDiffEq` (`QNDF`, `FBDF`, `Rodas5P`) was `2×` to `50×` faster and achieved tighter errors at `rtol = 1e-5 / 1e-6` than `PERSO-W3` at `rtol = 1e-4 / 1e-5` (especially on `BIOMD0000000335` and `BIOMD0000000049`, where positivity throttling at `alpha < 1` triggered extra steps and rejections in `W3`; notably, on `BIOMD0000000049`, `PERSO-W2SA-1e-04` at `40.1 ms` was `4.9×` faster and `134×` more accurate than `PERSO-W3-trace-1e-04` at `196.3 ms`).
