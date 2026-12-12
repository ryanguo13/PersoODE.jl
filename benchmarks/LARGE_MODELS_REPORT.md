# PersoODE.jl Large-Scale Stiff Reaction-Network Benchmark Report

**Generated:** 2026-12-10  
**Script:** [`bench_large_models.jl`](bench_large_models.jl)  
**BNG Loader:** [`bng_loader.jl`](bng_loader.jl)  
**Raw Results:** [`results_large_models.json`](results_large_models.json)  
**Environment:** Julia `1.13.4` (`NT-x86_64-w64-mingw32`), `DifferentialEquations` `v8.1.1`, single-threaded BLAS (`OPENBLAS_NUM_THREADS=1`, `BLAS.set_num_threads(1)`). Main 5-model suite wall time: `1686.18 s` (plus targeted `fceri_gamma2` `PERSO-W3-trace-1e-04` run against the same `FBDF(UMFPACK, 1e-9)` reference).

---

## 1. Suite Overview, Provenance & Zero-Allocation Verification

Five large public stiff reaction-network models spanning `n = 118` to `3,744` species and `m = 102` to `58,276` reactions were evaluated:

| Model ID | Source & Domain | `n` | `m` | Groups | Pools | `t_end` | `y0` Zeros | `scale` Range | Ref Algorithm & Cross-Check |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | :---: | :---: |
| `BIOMD0000000175` | BioModels SBML — Birtwistle2007 ErbB | `118` | `102` | `102` | `24` | `1800.0` | `98` | `[1.27e-3, 7.72e2]` | `Rodas5P(KLU, 1e-11)` vs `FBDF`: `2.79e-10` |
| `BIOMD0000000205` | BioModels SBML — Ung2008 EGFR Endocytosis | `194` | `205` | `205` | `36` | `3600.0` | `156` | `[1.00e-20, 3.00e3]` | `Rodas5P(KLU, 1e-11)` vs `FBDF`: `1.94e-10` |
| `egfr_net` | SciMLBenchmarks BNG — Blinov2006 EGFR | `356` | `3,749` | `1,889` | `5` | `10.0` | `350` | `[4.81e-2, 1.20e6]` | `Rodas5P(KLU, 1e-11)` vs `FBDF`: `1.56e-09` |
| `BCR` | ReactionNetworkImporters BNG — Barua2012 BCR | `1,122` | `24,388` | `22,165` | `6` | `10,000.0` | `127` | `[7.37e-15, 3.00e5]` | `FBDF(UMFPACK, 1e-9)` vs `QNDF`: `2.06e-05`; `bcr.gdat`: `1.85e-04` |
| `fceri_gamma2` | SciMLBenchmarks BNG — Faeder2003 FcεRI | `3,744` | `58,276` | `31,906` | `4` | `150.0` | `3,740` | `[1.00e-20, 6.00e3]` | `FBDF(UMFPACK, 1e-9)` vs `QNDF`: `4.18e-07` |

- **Zero-Allocation Callback Verification (`0 B`):** Across all 5 models, `flux!`, `InPlaceFluxJacobian`, `ode_rhs!`, and pre-contracted `ode_jac!` allocated **`0` bytes** per call with `0.0` max absolute contraction error against `S * G`:
  - `BIOMD0000000175`: `G_nnz = 424`, `J_nnz = 996`
  - `BIOMD0000000205`: `G_nnz = 420`, `J_nnz = 956`
  - `egfr_net`: `G_nnz = 5,249`, `J_nnz = 8,431` (complex-step `flux_jac` rel error `1.32e-16`)
  - `BCR`: `G_nnz = 42,391`, `J_nnz = 31,369` (complex-step `flux_jac` rel error `1.39e-17`)
  - `fceri_gamma2`: `G_nnz = 77,284`, `J_nnz = 119,824` (complex-step `flux_jac` rel error `6.94e-19`)
- **Official BioNetGen Cross-Check (`BCR` vs `bcr.gdat`):** Evaluating the 9 BioNetGen observables on `[0, 10000]` matches the published `bcr.gdat` trajectory to `max_rel_diff = 1.85e-04`.
- **Linear Solver Selection (`n >= 500`):** On the giant single-SCC combinatorial BioNetGen graphs (`BCR`, `fceri_gamma2`), `UMFPACKFactorization()` was `7.4×` faster than `KLUFactorization()` (`46.56 s` vs `344.91 s` for `FBDF(1e-8)` on `fceri_gamma2`), so baselines use `KLUFactorization()` for `n < 500` and `UMFPACKFactorization()` for `n >= 500`.

---

## 2. `StructuralBlockSchur` Topology & Sparse Schur Assembly

| Model ID | `n` | `n_M` (Separator) | `n_E` (Eliminated) | `% Eliminated` | Blocks (`max_blk`) | Setup (s) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `BIOMD0000000175` | `118` | `31` | `87` | **`73.7%`** | `43` (`22`) | `0.5264` *(JIT)* |
| `BIOMD0000000205` | `194` | `22` | `172` | **`88.7%`** | `20` (`35`) | `0.0002` |
| `egfr_net` | `356` | `290` | `66` | `18.5%` | `27` (`21`) | `0.0003` |
| `BCR` | `1,122` | `934` | `188` | `16.8%` | `25` (`36`) | `0.0120` |
| `fceri_gamma2` | `3,744` | `3,674` | `70` | `1.9%` | `61` (`10`) | `0.0056` |

- **Sparse Schur Optimization (`src/block_schur.jl`):** Benchmarking `BCR` and `fceri_gamma2` revealed that `factor_schur(..., schur_mode = :sparse)` previously allocated a dense `n_M × n_M` matrix `A_MM` (`108 MB` per LU on `fceri_gamma2`) and `n_E × n_M` `W_E` before converting to sparse. Refactoring the `:sparse` path to assemble `A_MM_sp`, `A_EM_sp`, `A_EE_inv`, `W_E_sparse`, and `S_schur_sp` directly in CSC format eliminated the dense `O(n_M^2)` memory bottleneck while keeping `solve!` `0 B` allocating (verified in `test/runtests.jl` Testsets 7 and 8).
- **Structural Contrast:** Curated SBML signaling pathways (`BIOMD0000000175`, `BIOMD0000000205`) exhibit high block elimination (`73.7%–88.7%`), whereas rule-based BioNetGen graphs (`egfr_net`, `BCR`, `fceri_gamma2`) form tightly coupled combinatorial cores (`1.9%–18.5%` elimination), making sparse UMFPACK factorization of the separator essential.

---

## 3. 10% Linear-Solver Noise Immunity (`schur_refine_steps = 0`)

| Model ID | `h_test` | Mode | Pools | `n_fast_active` / `n` | `alpha` | `tau` | `E_pool_perso` | `E_pool_species_space` | Immunity Factor |
| :--- | :---: | :---: | ---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `BIOMD0000000175` | `1.8e-1` | `:dense` | `24` | `114 / 118` | `1.40e-6` | `1.09e6` | `4.48e-17` | `1.41e-02` | **`3.15e+14`** |
| `BIOMD0000000205` | `3.6e-1` | `:dense` | `36` | `186 / 194` | `1.56e-7` | `6.40e6` | `7.25e-18` | `1.59e-03` | **`2.19e+14`** |
| `egfr_net` | `1.0e-3` | `:dense` | `5` | `2 / 356` | `1.0000` | `8.32e-3` | `7.41e-17` | `1.06e-12` | **`1.43e+04`** |
| `BCR` | `1.0e+0` | `:sparse` | `6` | `1122 / 1122` | `2.28e-5` | `4.74e4` | `9.38e-17` | `6.73e-06` | **`7.17e+10`** |
| `fceri_gamma2` | `1.5e-2` | `:sparse` | `4` | `3744 / 3744` | `9.89e-4` | `1.01e3` | `3.21e-17` | `1.45e-04` | **`4.50e+12`** |

---

## 4. Full-Trajectory Performance, Accuracy, Positivity & Pool Conservation

*(Time reported as median seconds; `min = minimum(y_mat)`; `neg = count(y < -1e-12 * scale)`; all `PERSO` runs had `clipping_count = 0`, `projection_count = 0`, `controller_resets = 0`.)*

### 4.1 `BIOMD0000000175` (`n = 118, m = 102, 24 pools, 98 y0 zeros`)

| Solver | `y0` | Median (s) | Acc (Rej) | `max_rel_err` | `C_1e-3` | `E_pool` | `min` | `neg` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| `PERSO-W2SA-1e-04` | `raw` | `0.0680` | `3351 (121)` | `2.65e-04` | `2.62e-01` | **`2.43e-15`** | `0.00e+00` | **`0`** |
| `PERSO-W2-1e-04` | `raw` | `0.0924` | `5754 (197)` | `2.09e-04` | `2.07e-01` | **`9.19e-15`** | `0.00e+00` | **`0`** |
| `PERSO-W3-Dense/Sparse-1e-04` | `raw` | — | — | — | — | — | — | *(t=0 underflow)* |
| `FBDF-1e-05` (`KLU`) | `raw` | `0.0035` | `290 (1)` | `1.09e-05` | `1.08e-02` | `1.52e-07` | `0.00e+00` | `0` |
| `QNDF-1e-05` (`KLU`) | `raw` | `0.0026` | `282 (1)` | `3.75e-05` | `3.71e-02` | `2.29e-14` | `0.00e+00` | `0` |
| `Rodas5P-1e-05` (`KLU`) | `raw` | `0.0063` | `217 (0)` | `2.29e-06` | `2.27e-03` | `5.11e-15` | `-1.42e-12` | `0` |
| `ROS34PW2-1e-05` (`KLU`) | `raw` | `0.0086` | `421 (16)` | `3.83e-03` | `3.79e+00` | `2.61e-15` | `-1.55e-12` | **`1`** |

*(Note: A targeted `W3-trace` check on `BIOMD0000000175` also hit `max_steps` at `t = 8.71e-4` due to `W3`'s negative $A_{32}$ weight on trace species; non-negative `W2SA` / `W2` integrate cleanly from raw `y0`.)*

### 4.2 `BIOMD0000000205` (`n = 194, m = 205, 36 pools, 156 y0 zeros`)

| Solver | `y0` | Median (s) | Acc (Rej) | `max_rel_err` | `C_1e-3` | `E_pool` | `min` | `neg` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| `PERSO-W2SA-1e-04` | `raw` | `0.1877` | `5350 (236)` | `4.69e-03` | `4.65e+00` | `6.76e-15` | `0.00e+00` | **`0`** |
| `PERSO-W2-1e-04` | `raw` | `0.3236` | `11648 (152)` | `9.91e-04` | `9.81e-01` | `3.14e-15` | `0.00e+00` | **`0`** |
| `PERSO-W3-Dense-1e-04` | `trace` | `0.7957` | `5928 (5312)` | `1.94e-02` | `1.92e+01` | **`1.26e-15`** | `0.00e+00` | **`0`** |
| `PERSO-W3-Sparse-1e-04` | `trace` | `1.1873` | `5928 (5312)` | `1.94e-02` | `1.92e+01` | `3.14e-15` | `0.00e+00` | **`0`** |
| `PERSO-W3-Unsplit-1e-04` | `trace` | `0.7629` | `3422 (1723)` | `1.95e-02` | `1.93e+01` | `3.14e-15` | `0.00e+00` | **`0`** |
| `FBDF-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0058` / `0.0076` | `376` / `549` | `1.02e-05` / `1.72e-06` | `1.01e-2` / `1.70e-3` | `1.40e-09` / `6.32e-07` | `-1.20e-11` / `-5.40e-12` | **`1` / `11`** |
| `QNDF-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0045` / `0.0052` | `347` / `480` | `6.60e-05` / `6.33e-06` | `6.54e-2` / `6.26e-3` | `7.03e-15` / `1.92e-14` | `-8.79e-11` / `-9.05e-12` | **`2` / `3`** |
| `Rodas5P-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0094` / `0.0181` | `268` / `478` | `1.85e-06` / `4.36e-07` | `1.83e-3` / `4.32e-4` | `3.46e-15` / `8.80e-15` | `-3.21e-17` / `-3.21e-17` | **`8` / `8`** |
| `ROS34PW2-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0135` / `0.0269` | `580` / `1200` | `1.30e-04` / `7.01e-06` | `1.29e-1` / `6.94e-3` | `2.67e-15` / `2.18e-15` | `-8.72e-11` / `-1.91e-12` | **`5` / `1`** |

*(Every tested `OrdinaryDiffEq` baseline produces `1–11` significant negative concentrations on `BIOMD0000000205`, whereas all `PERSO` variants maintain `neg = 0`.)*

### 4.3 `egfr_net` (`n = 356, m = 3,749, 5 pools, 350 y0 zeros`)

| Solver | `y0` | Median (s) | Acc (Rej) | `max_rel_err` | `C_1e-3` | `E_pool` | `min` | `neg` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| **`PERSO-W3-Sparse-1e-04`** | `trace` | **`0.0478`** | `176 (25)` | `2.75e-04` | `2.72e-01` | **`5.10e-16`** | `2.27e-20` | **`0`** |
| `PERSO-W3-Dense-1e-04` | `trace` | `0.0566` | `176 (25)` | `2.75e-04` | `2.72e-01` | `6.54e-16` | `2.27e-20` | **`0`** |
| `PERSO-W3-Sparse-1e-05` | `trace` | `0.1035` | `351 (45)` | `2.55e-05` | `2.52e-02` | `4.74e-16` | `4.81e-20` | **`0`** |
| `PERSO-W3-Unsplit-1e-04` | `trace` | `0.5450` | `154 (67)` | `8.11e-04` | `8.03e-01` | `3.58e-16` | `2.92e-21` | **`0`** |
| `PERSO-W2SA-1e-04` | `raw` | `0.3693` | `654 (231)` | `2.04e-04` | `2.02e-01` | `5.69e-16` | `0.00e+00` | **`0`** |
| `PERSO-W2-1e-04` | `raw` | `0.4768` | `969 (197)` | `8.74e-05` | `8.65e-02` | `1.63e-15` | `0.00e+00` | **`0`** |
| `FBDF-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0325` / `0.0361` | `114` / `171` | `2.64e-05` / `2.35e-06` | `2.61e-2` / `2.32e-3` | `1.61e-10` / `4.06e-08` | `0.00e+00` | `0` |
| `QNDF-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0258` / `0.0305` | `105` / `155` | `1.71e-04` / `2.08e-05` | `1.69e-1` / `2.06e-2` | `3.27e-15` / `1.91e-14` | `0.00e+00` | `0` |
| `Rodas5P-1e-05` / `1e-06` (`KLU`) | `raw` | `0.0834` / `0.1321` | `61` / `95` | `1.02e-06` / `8.88e-08` | `1.01e-3` / `8.79e-5` | `4.28e-16` / `1.45e-15` | `-2.97e-09` | **`6` / `6`** |
| `ROS34PW2-1e-05` / `1e-06` (`KLU`) | `raw` | `0.2595` / `0.5003` | `198` / `408` | `2.32e-05` / `2.02e-06` | `2.30e-2` / `2.00e-3` | `8.05e-16` / `1.92e-15` | `-2.68e-08` / `-1.41e-09` | **`7` / `0`** |

*(Dynamic splitting gives **`11.40×` speedup** (`0.0478 s` vs `0.5450 s` unsplit), outperforming both `Rodas5P-1e-05` (`0.0834 s`, `6` neg) and `ROS34PW2-1e-05` (`0.2595 s`, `7` neg).)*

### 4.4 `BCR` (`n = 1,122, m = 24,388, 6 pools, 127 y0 zeros`)

| Solver | `y0` | Median (s) | Acc (Rej) | `max_rel_err` | `C_1e-3` | `E_pool` | `min` | `neg` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| `PERSO-W3-Sparse-1e-04` | `trace` | `35.4741` | `5840 (592)` | `6.84e-02` | `6.78e+01` | **`2.01e-14`** | `1.51e-116` | **`0`** |
| `PERSO-W3-Dense-1e-04` | `trace` | `40.0393` | `5840 (592)` | `6.84e-02` | `6.78e+01` | **`1.41e-14`** | `1.51e-116` | **`0`** |
| `PERSO-W3-Sparse-1e-05` | `trace` | `84.7483` | `22833 (956)` | `1.85e-02` | `1.83e+01` | **`1.91e-14`** | `2.34e-312` | **`0`** |
| `PERSO-W3-Unsplit-1e-04` | `trace` | `31.3957` | `2093 (709)` | `8.76e-02` | `8.68e+01` | `5.20e-14` | `2.34e-46` | **`0`** |
| `PERSO-W2SA-1e-04` / `W2-1e-04` | `raw` | — | — | — | — | — | — | *(>90 s timeout)* |
| `FBDF-1e-05` / `1e-06` (`UMFPACK`) | `raw` | `4.0382` / `4.2556` | `1006` / `1493` | `5.04e-03` / `4.42e-04` | `4.99e+0` / `4.37e-1` | `1.13e-12` / `1.93e-11` | `-3.89e-05` / `-5.83e-06` | **`135` / `186`** |
| `QNDF-1e-05` / `1e-06` (`UMFPACK`) | `raw` | `3.2798` / `3.8589` | `938` / `1340` | `1.33e-02` / `5.27e-04` | `1.32e+1` / `5.22e-1` | `8.32e-14` / `4.96e-14` | `-7.66e-06` / `-8.28e-07` | **`233` / `49`** |
| `Rodas5P-1e-05` / `1e-06` (`UMFPACK`) | `raw` | `12.9807` / `22.8402` | `761` / `1477` | `2.76e-05` / `1.59e-06` | `2.74e-2` / `1.58e-3` | `1.11e-13` / `1.41e-13` | `-3.54e-14` / `-2.24e-15` | `0` / `0` |
| `ROS34PW2-1e-05` / `1e-06` (`UMFPACK`) | `raw` | `33.1527` / `67.3006` | `2006` / `4224` | `2.05e-02` / `3.58e-03` | `2.02e+1` / `3.54e+0` | `8.33e-14` / `4.56e-14` | `-6.84e-10` / `-3.14e-20` | **`306`** / `0` |

### 4.5 `fceri_gamma2` (`n = 3,744, m = 58,276, 4 pools, 3,740 y0 zeros`)

| Solver | `y0` | Median (s) | Acc (Rej) | `max_rel_err` | `C_1e-3` | `E_pool` | `min` | `neg` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| **`PERSO-W3-trace-1e-04`** | `trace` | **`28.5647`** | `2883 (45)` | `1.10e-03` | `1.09e+00` | **`1.60e-15`** | `5.17e-73` | **`0`** |
| **`PERSO-W2SA-1e-04`** | `raw` | `63.1164` | `5743 (46)` | `1.93e-04` | `1.92e-01` | **`3.39e-15`** | `0.00e+00` | **`0`** |
| **`PERSO-W2-1e-04`** | `raw` | `68.1236` | `7974 (30)` | `4.89e-05` | `4.84e-02` | **`3.02e-15`** | `0.00e+00` | **`0`** |
| `PERSO-W3-Sparse-1e-04` | `raw` | — | — | — | — | — | — | *(t=0 underflow)* |
| `FBDF-1e-05` (`UMFPACK`) | `raw` | `15.0891` | `180 (1)` | `8.44e-05` | `8.36e-02` | `1.10e-09` | `0.00e+00` | `0` |
| `QNDF-1e-05` (`UMFPACK`) | `raw` | `12.4065` | `192 (4)` | `3.33e-04` | `3.30e-01` | `7.43e-15` | `0.00e+00` | `0` |
| `Rodas5P-1e-05` (`UMFPACK`) | `raw` | `39.9296` | `137 (0)` | `8.76e-07` | `8.68e-04` | `3.18e-15` | `-8.78e-17` | `0` |
| `ROS34PW2-1e-05` (`UMFPACK`) | `raw` | `72.5799` | `255 (5)` | `1.69e-04` | `1.68e-01` | `9.17e-16` | `-1.23e-12` | **`7`** |

---

## 5. Key Engineering Takeaways

1. **Positivity & Conservation Hold Without Compromise at `3,744` States:** Across every completed `PERSO` run on all 5 large models, `significant_negative_count = 0`, `clipping_count = 0`, `projection_count = 0`, `controller_resets = 0`, and `E_pool <= 5.20e-14`. By contrast, `FBDF`/`QNDF` produced `49–233` significant negatives on `BCR`, `ROS34PW2-1e-05` produced negatives on all 5 models (up to `306` on `BCR` and `7` on `fceri_gamma2`), and all 4 `OrdinaryDiffEq` solvers produced `1–11` negatives on `BIOMD0000000205`.
2. **Competitive Rosenbrock Performance at Scale:** With 100%-sparse `:sparse` Schur assembly, `PERSO-W3` beat `Rodas5P` and `ROS34PW2` on `egfr_net` (`0.0478 s` vs `0.0834 s` / `0.2595 s`, with `11.4×` splitting speedup over unsplit `0.5450 s`) and beat both on `fceri_gamma2` (`28.56 s` vs `39.93 s` `Rodas5P` and `72.58 s` `ROS34PW2`, while preserving strict positivity).
3. **Where Multistep BDF/QNDF Still Win:** On dense combinatorial graphs where `StructuralBlockSchur` eliminates `< 20%` of states (`BCR` `16.8%`, `fceri_gamma2` `1.9%`), 5th-order multistep `QNDF` (`3.28 s` on `BCR`, `12.41 s` on `fceri_gamma2`) and `FBDF` (`4.04 s`, `15.09 s`) require far fewer steps and LU factorizations than single-step 2nd/3rd-order `PERSO`, and `W2SA` / `W2` at `rtol = 1e-4` timed out (`>90 s`) on `BCR`'s `[0, 10000]` stiff transient where 3rd-order `W3` succeeded in `35.47 s`.
4. **Raw Exact-Zero vs Trace Initialization:** Non-negative `W2SA` and `W2` integrated `BIOMD0000000175`, `BIOMD0000000205`, `egfr_net`, and `fceri_gamma2` directly from raw `y0` containing up to `3,740` exact zeros, whereas `W3` (`ROS34PW2`, negative $A_{32}$) requires trace initialization `max.(y0, 1e-18 .* scale)` on `y0` with exact zeros and can still hit step-count limits on certain SBML kinetics (`BIOMD0000000175`).
