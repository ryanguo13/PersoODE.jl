# PersoODE.jl Benchmark & Verification Report

**Artifacts in `PersoODE.jl/benchmarks/`:**
- [bench_perso.jl](bench_perso.jl) — Self-contained Julia verification and benchmark suite (`k-ecoli457`, canonical stiff/positivity suite, and `DifferentialEquations.jl` baselines).
- [results_julia.json](results_julia.json) — Complete machine-readable results from `julia benchmarks/bench_perso.jl`.

**Environment & Reproducibility Metadata (from `results_julia.json`):**
- Julia `1.13.4`, `DifferentialEquations v8.1.1` (default `@v1.13` environment with `PersoODE.jl` on `LOAD_PATH`), OS `NT-x86_64-w64-mingw32`.
- Single-threaded execution pinned at startup (`OPENBLAS_NUM_THREADS=1`, `OMP_NUM_THREADS=1`, `MKL_NUM_THREADS=1`, `NUMEXPR_NUM_THREADS=1`, `BLAS.set_num_threads(1)`).
- Timing protocol: `1` warmup + `5` randomized interleaved repeats per benchmark group; wall-clock reported as median (with IQR and all 5 timings saved in `results_julia.json`).
- Total benchmark suite wall-clock: `92.83 s`.

---

## 1. Zero-Allocation `k-ecoli457` Model & Jacobian Verification

All `28` binary files in `benchmarks/data/kecoli457/` (`3003` states, `5239` reactions, `2666` groups, `456` enzyme pools, `457` net fluxes, `200` output times) load in `9.66 ms`.

| Metric | Observed Value | Status |
|---|---|---|
| `@allocated flux!(v, y0)` | `0` bytes | Pass |
| `@allocated fj(y0)` (`InPlaceFluxJacobian`) | `0` bytes | Pass |
| `@allocated ode_rhs!(du, y0, p, t)` | `0` bytes | Pass |
| `@allocated ode_jac!(J, y0, p, t)` | `0` bytes | Pass |
| `‖S * flux(y0)‖_∞` | `659.9193278129569` | Matches `meta.json` (`659.9193278129569`) |
| `‖flux(y0)‖_∞` | `9.53580891974614e6` | Matches `meta.json` (`9535808.91974614`) |
| `G_template` / `J_proto` nonzeros | `7377` / `16588` | Exact canonical CSC |
| `max |G - complex_step|` (perturbed state) | `1.192e-7` (rel `4.720e-16`) | `< 1e-6` |
| `max_rel |G - central_fd|` (`eps_fd = 1e-6`) | `7.054e-10` (abs `1.220e-3` on `O(1e8)` entries) | `< 1e-8` rel |
| `max |J_ode - S * G|` | `0.0` | Exact |
| Negative fractional-order `DomainError` guard | `true` | Pass |

---

## 2. Empirical Order Verification & 10% Linear-Solver Noise Immunity

### 2.1 Smooth Coupled Fast–Slow Nonlinear Order (`N = 16, 32, 64, 128`)

| Variant | Kernel | `E(16)` | `E(32)` | `E(64)` | `E(128)` | Final Slope |
|---|---|---|---|---|---|---|
| `W2` | `auto` ($\sigma_2$) | `2.104e-04` | `5.575e-05` | `1.436e-05` | `3.644e-06` | **`1.978`** |
| `W2_Cayley` | `auto` ($\sigma_2$) | `2.358e-04` | `6.201e-05` | `1.592e-05` | `4.032e-06` | **`1.981`** |
| `W2SA` | `auto` ($\sigma_2$) | `2.446e-04` | `6.445e-05` | `1.655e-05` | `4.195e-06` | **`1.980`** |
| `W3` | `auto` ($\sigma_3$) | `1.200e-05` | `1.599e-06` | `2.064e-07` | `2.621e-08` | **`2.977`** |
| `W3` (mismatched) | `sigma2` ($\sigma_2$) | `3.260e-04` | `8.553e-05` | `2.192e-05` | `5.548e-06` | **`1.982`** (degraded) |
| `W3` | `none` | `8.446e-06` | `1.128e-06` | `1.458e-07` | `1.854e-08` | **`2.975`** |
| `W2` | `none` | `1.845e-04` | `4.593e-05` | `1.146e-05` | `2.862e-06` | **`2.001`** |

### 2.2 10% Linear-Solver Noise Immunity on `k-ecoli457` (`h = 1e-4`, `456` Enzyme Pools)

Injecting `10%` i.i.d. Gaussian noise via `linear_solver_hook` directly into the active-subspace solve `z_act` (`n_fast_active = 1126`) with `schur_refine_steps = 0`:

| Update Formulation | Relative 456-Pool Drift |
|---|---|
| `PERSOSolver` (`W3`, `schur_mode=:dense`, `schur_refine_steps=0`) | **`4.684e-17`** |
| Direct species-space update (`dy_ss[f_active] = z_noisy`) | **`4.878e-03`** |
| Immunity factor | **`1.041e+14x`** |

---

## 3. Canonical Stiff & Positivity Suite (`B0a` ratio `1e6`, `B0b`, `Robertson [0, 1e4]`)

### 3.1 `B0a` Reversible Linear Chain (`ratio = 1e6`, $t \in [0, 1]$, `rtol = 1e-4`)

| Initial State | Method | Median Time (ms) | Acc (Rej) | `nfev` | Endpoint Err | Fast Net-Flux Err | `min_y` | Pool Err |
|---|---|---|---|---|---|---|---|---|
| `fast_equilibrium` | `PERSO-W2` | `0.115` | `43 (0)` | `87` | `5.237e-6` | `2.899e-4` | `0.1` | `4.44e-16` |
| `fast_equilibrium` | `PERSO-W2SA` | `0.101` | `29 (0)` | `88` | `9.453e-6` | `1.482e-6` | `0.1` | `2.22e-16` |
| `fast_equilibrium` | `PERSO-W3` | `0.058` | `7 (0)` | `29` | `1.320e-6` | `4.381e-5` | `0.1` | **`0.0`** |
| `fast_equilibrium` | `ROS34PW2` | `0.036` | `15 (0)` | `92` | `5.219e-7` | `9.185e-8` | `0.1` | `2.50e-16` |
| `fast_equilibrium` | `Rodas5P` | `0.031` | `5 (0)` | `47` | `4.798e-11` | `0.0` | `0.1` | `9.16e-16` |
| `fast_equilibrium` | `FBDF` | `0.051` | `18 (2)` | `33` | `1.871e-6` | `3.293e-7` | `0.1` | `3.70e-10` |
| `fast_equilibrium` | `QNDF` | `0.041` | `19 (0)` | `46` | `1.249e-5` | `2.199e-6` | `0.1` | `2.53e-14` |
| `far_positive` `[1, 1e-18, 1e-18]` | `PERSO-W2` | `0.486` | `220 (0)` | `441` | `3.636e-6` | `1.350e-7` | `1e-18` | `1.11e-15` |
| `far_positive` | `PERSO-W2SA` | `0.231` | `83 (0)` | `250` | `6.544e-6` | `4.534e-7` | `1e-18` | `4.44e-16` |
| `far_positive` | `PERSO-W3` | `0.181` | `50 (2)` | `207` | `7.161e-7` | `3.597e-7` | `1e-18` | `4.44e-16` |
| `far_positive` | `ROS34PW2` | `0.078` | `67 (0)` | `404` | `4.089e-7` | `7.206e-8` | `1e-18` | `5.34e-16` |
| `far_positive` | `Rodas5P` | `0.057` | `28 (0)` | `254` | `2.928e-11` | `0.0` | `1e-18` | `2.58e-15` |
| `far_positive` | `FBDF` | `0.119` | `73 (6)` | `125` | `1.499e-6` | `4.645e-8` | `1e-18` | `6.85e-6` |
| `far_positive` | `QNDF` | `0.080` | `71 (1)` | `158` | `9.573e-6` | `1.685e-6` | `1e-18` | `9.12e-14` |

Fixed 64-step `B0a` (`fast_equilibrium`): `W2` err `2.160e-6` (net `2.492e-4`), `W2SA` err `1.642e-6` (net `5.609e-6`), `W3` err `9.263e-11` (net `1.232e-5`). On coarse fixed-64 from `far_positive`, `W2` (`8.201e-4`) and `W2SA` (`3.771e-3`) preserve `min_y = 1e-18`, while `W3` (which has negative $A_{32}$) drops to subnormal `7.188e-315` (`err = 0.678`).

### 3.2 `B0b` Dual-Pool Enzyme Kinetics ($t \in [0, 1]$, `y0 = [0.2, 1.3, 1e-18, 0.1]`, `rtol = 1e-4`)

| Method | Median Time (ms) | Acc (Rej) | `nfev` | Max Err | `min_y` | Pool Err |
|---|---|---|---|---|---|---|
| `PERSO-W2` | `0.346` | `145 (0)` | `291` | `1.113e-5` | `1e-18` | `6.73e-16` |
| `PERSO-W2SA` | `0.190` | `43 (1)` | `132` | `6.183e-5` | `1e-18` | `7.08e-16` |
| `PERSO-W3` | `0.157` | `40 (0)` | `161` | `2.337e-5` | `1e-18` | `9.85e-16` |
| `ROS34PW2` | `0.068` | `53 (2)` | `332` | `2.391e-5` | `1e-18` | `5.55e-16` |
| `Rodas5P` | `0.057` | `27 (0)` | `245` | `2.842e-8` | `1e-18` | `7.77e-16` |
| `FBDF` | `0.129` | `65 (5)` | `122` | `2.347e-6` | `1e-18` | `2.93e-8` |
| `QNDF` | `0.075` | `61 (3)` | `95` | `6.551e-5` | `1e-18` | `1.87e-14` |

Extreme macro-step positivity stress (`h = 0.1, 1.0, 10.0, 100.0` on `B0b`): `W2` without positivity kernel goes negative (`min_y = -0.277` at `h=10`, `-12.86` at `h=100`), whereas `PERSO-W2`, `PERSO-W2SA`, and `PERSO-W3` stay strictly positive (`min_y >= 1.18e-54`, `3.99e-2`, `5.18e-7` at `h=100`) with dual-pool error `<= 2.22e-16`.

### 3.3 `Robertson` ($t \in [0, 10^4]$, `scale = [1, 1e-4, 1]`)

| Method | Median Time (ms) | Acc (Rej) | `nfev` | Max Scaled Err | `min_y` | Mass Err |
|---|---|---|---|---|---|---|
| `PERSO-W2(y0=[1,0,0])` (`rtol=1e-4`) | `1.698` | `575 (179)` | `1330` | `3.471e-5` | `0.0` | `1.33e-15` |
| `PERSO-W2SA(y0=[1,0,0])` (`rtol=1e-4`) | `1.329` | `293 (194)` | `1268` | `7.312e-5` | `0.0` | `6.66e-16` |
| `PERSO-W3(y0=pos)` (`rtol=1e-5`) | `0.774` | `236 (5)` | `960` | `8.777e-6` | `1e-18` | `1.11e-15` |
| `ROS34PW2-1e-5` | `0.273` | `289 (3)` | `1746` | `2.032e-3` | `1e-18` | `1.33e-15` |
| `Rodas5P-1e-5` | `0.149` | `100 (0)` | `902` | `1.385e-7` | `1e-18` | `6.66e-16` |
| `FBDF-1e-5` | `0.406` | `261 (11)` | `783` | `3.183e-6` | `1e-18` | `3.74e-8` |
| `QNDF-1e-5` | `0.258` | `217 (15)` | `724` | `5.995e-6` | `1e-18` | `6.55e-15` |

Macro-steps `h = 0.1, 1.0, 100.0` on Robertson (`[1, 1e-18, 1e-18]`): `W2_unthrottled` goes deeply negative (`-7.03`, `-7029.4`, `-7.03e9`), while `PERSO-W2/W2SA/W3` remain strictly positive (`>= 2.24e-101`) with `mass_err = 0.0`.

---

## 4. Full `3003`-State `k-ecoli457` Benchmark (1 Warmup + 5 Repeats)

| Solver | Median (s) | Acc (Rej) | `C_1e-3` | `C_1e-5` | `F_1e-3` | `F_1e-5` | `Net_1e-2` | `Net_1e-3` | `E_pool` | `min_raw` | Split (Sw/Rst) | `nfev / njev / nlu` |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `PERSO-W3-Dense-1e-03` | `0.5449` | `736 (19)` | `0.0015` | `0.1468` | `0.0038` | `0.3796` | `0.0539` | `0.5392` | `4.20e-11` | `0.0` | `1.0 (2/0)` | `3002 / 94 / 143` |
| `PERSO-W3-Sparse-1e-03` | `0.6083` | `736 (19)` | `0.0015` | `0.1468` | `0.0038` | `0.3796` | `0.0539` | `0.5392` | `4.48e-11` | `0.0` | `1.0 (2/0)` | `3002 / 94 / 143` |
| `PERSO-W3-Dense-1e-05` | `0.6683` | `893 (19)` | `0.0007` | **`0.0651`** | `0.0023` | `0.2275` | `0.0301` | `0.3006` | **`1.60e-11`** | `0.0` | `1.0 (2/0)` | `3630 / 111 / 166` |
| `PERSO-W3-Unsplit-1e-03` | `0.9794` | `426 (23)` | `0.0020` | `0.1989` | `0.0033` | `0.3307` | `0.0539` | `0.5392` | `3.42e-11` | `0.0` | `0.0 (0/0)` | `1774 / 51 / 108` |
| `PERSO-W2-Dense-1e-04rtol` | `0.2006` | `246 (6)` | `0.1005` | `10.048` | `0.3850` | `38.497` | `1.8506` | `18.506` | `9.76e-11` | `0.0` | `1.0 (2/0)` | `499 / 32 / 66` |
| `FBDF-KLU-1e-07` | `0.0669` | `271 (1)` | `0.0043` | `0.4273` | `0.0059` | `0.5905` | `0.0318` | `0.3181` | `1.73e-11` | `0.0` | `0.0 (0/0)` | `509 / 1 / 56` |
| `FBDF-KLU-1e-08` | `0.0897` | `420 (1)` | **`0.0006`** | **`0.0561`** | **`0.0006`** | **`0.0561`** | `0.0148` | `0.1476` | `8.12e-11` | `0.0` | `0.0 (0/0)` | `818 / 1 / 58` |
| `QNDF-KLU-1e-07` | **`0.0409`** | `253 (0)` | `0.0306` | `3.0608` | `0.0121` | `1.2091` | `0.1321` | `1.3212` | `9.24e-11` | `0.0` | `0.0 (0/0)` | `261 / 1 / 41` |
| `QNDF-KLU-1e-08` | `0.0560` | `382 (1)` | `0.0044` | `0.4402` | `0.0016` | `0.1601` | **`0.0142`** | **`0.1418`** | `3.91e-11` | `0.0` | `0.0 (0/0)` | `418 / 1 / 49` |
| `Rodas5P-KLU-1e-07` | `0.0940` | `89 (7)` | `0.0021` | `0.2051` | `0.0063` | `0.6317` | `0.3486` | `3.4857` | `2.77e-10` | `0.0` | `0.0 (0/0)` | `859 / 89 / 96` |
| `ROS34PW2-KLU-1e-07` | `0.2229` | `315 (0)` | `77.008` | `7700.8` | `78.189` | `7818.9` | `9611.4` | `96114` | `4.97e-11` | `0.0` | `0.0 (0/0)` | `1799 / 222 / 315` |

All runs on `k-ecoli457` recorded `significant_negative_count = 0`, `clipping_count = 0`, and `projection_count = 0`.

### 4.1 `PersoODE.jl` Phase Timing Breakdown on `k-ecoli457`

| Configuration | Median Total (s) | Schur Setup (s) | LU (s) | Schur Solve (s) | Flux (s) | Jacobian (s) | Screen / Part (s) |
|---|---|---|---|---|---|---|---|
| `PERSO-W3-Dense-1e-03` | `0.5449` | `0.0010` | `0.1656` | `0.0971` | `0.0269` | `0.0141` | `0.0044` |
| `PERSO-W3-Sparse-1e-03` | `0.6083` | `0.0035` | `0.2159` | `0.1008` | `0.0284` | `0.0147` | `0.0043` |
| `PERSO-W3-Dense-1e-05` | `0.6683` | `0.0011` | `0.2053` | `0.1177` | `0.0333` | `0.0175` | `0.0082` |
| `PERSO-W3-Unsplit-1e-03` | `0.9794` | `0.0012` | `0.5392` | `0.2037` | `0.0186` | `0.0177` | `0.0004` |
| `PERSO-W2-Dense-1e-04rtol` | `0.2006` | `0.0011` | `0.1075` | `0.0237` | `0.0052` | `0.0050` | `0.0020` |

Notice how dynamic splitting (`PERSO-W3-Dense-1e-03`, `0.5449 s`) beats unsplit `PERSO-W3-Unsplit-1e-03` (`0.9794 s`) by **`1.80x`** even though it takes `1.73x` more steps (`736` vs `426`), because restricting factorizations to `StructuralBlockSchur` on active fast species $A_F$ cuts `lu_seconds` by `3.26x` (`0.1656 s` vs `0.5392 s`) and `solve_seconds` by `2.10x`.

---

## 5. Cross-Language & Cross-Method Comparison

Comparing against the Python and compiled-C baselines documented in `MetabolismNetworkComputing/operator_lab/py/ENGINEERING_REPORT.md` and `MetabolismNetworkComputing/README.md`:

| Implementation / Solver | Language | `k-ecoli457` Time (s) | Acc (Rej) | `C_1e-5` | `Net_1e-3` | `E_pool` | Resets |
|---|---|---|---|---|---|---|---|
| `PersoODE.jl` (`W3-Dense-1e-03`) | Julia | **`0.5449`** | `736 (19)` | `0.1468` | `0.5392` | `4.20e-11` | `0` |
| `PersoODE.jl` (`W3-Dense-1e-05`) | Julia | **`0.6683`** | `893 (19)` | **`0.0651`** | `0.3006` | `1.60e-11` | `0` |
| Python `PERSO` (`W3-Dense-1e-03`) | Python | `1.3692` | `736 (19)` | `0.1468` | `0.5392` | `2.62e-11` | `0` |
| Python `PERSO` (`W3-Dense-1e-05`) | Python | `1.5548` | `893 (19)` | `0.0651` | `0.3006` | `3.07e-11` | `0` |
| Python `M5IMEX-Split-Dense-1e-05` | Python | `0.4148` | `282 (11)` | `0.5594` | `0.2437` | `6.38e-11` | `8` |
| Python `M5IMEX-Split-COLAMD-1e-03` | Python | `0.4293` | `282 (11)` | `0.5594` | `0.2437` | `5.14e-11` | `8` |
| `OrdinaryDiffEq` `QNDF-KLU-1e-08` | Julia | **`0.0560`** | `382 (1)` | `0.4402` | `0.1418` | `3.91e-11` | `0` |
| `OrdinaryDiffEq` `FBDF-KLU-1e-08` | Julia | **`0.0897`** | `420 (1)` | **`0.0561`** | `0.1476` | `8.12e-11` | `0` |
| Compiled C `CVODE-KLU(AMD)` (WSL ref) | C + Python RHS | `0.123–0.160` | — | — | — | — | `0` |

### Key Takeaways

1. **Exact algorithmic parity & `2.3x–2.5x` Julia speedup over Python `PERSO`:** `PersoODE.jl` reproduces Python `PERSO`'s step counts (`736`, `893`, `426`, `246`), evaluation counts (`3002`, `3630`, `1774`, `499`), and trajectory accuracies (`C_1e-5 = 0.0651`, `Net_1e-3 = 0.3006`) identically while running **`2.51x` faster** at `1e-3` (`0.5449 s` vs `1.3692 s`) and **`2.33x` faster** at `1e-5` (`0.6683 s` vs `1.5548 s`).
2. **Comparison vs Python `M5IMEXSplit`:** Even across languages, 5th-order multistep `M5IMEXSplit` in Python (`0.415–0.429 s`, `282` steps) remains `1.27x–1.61x` faster in wall-clock than single-step 3rd-order `PersoODE.jl` (`0.545–0.668 s`, `736–893` steps) on `k-ecoli457`, though `PERSO-W3-Dense-1e-05` achieves `8.6x` tighter concentration error (`C_1e-5 = 0.0651` vs `0.5594`), `0` controller resets (vs `8`), and `4.68e-17` noise-immune pool conservation with `schur_refine_steps = 0`.
3. **Comparison vs compiled `OrdinaryDiffEq` (`FBDF-KLU`, `QNDF-KLU`) and C `CVODE-KLU`:** Once `k-ecoli457`'s RHS and sparse Jacobian `J = S * G` are zero-allocation compiled Julia (`0 B` per call), 5th-order variable-order multistep `QNDF-KLU-1e-08` (`0.0560 s`, `1` Jacobian, `49` LU factorizations) and `FBDF-KLU-1e-08` (`0.0897 s`, `1` Jacobian, `58` LU factorizations) outperform single-step 3rd-order `PERSO-W3-Dense-1e-05` (`0.6683 s`, `111` Jacobians, `166` LU factorizations) by **`7.5x–11.9x`**, and also beat the WSL C `CVODE-KLU(AMD)` baseline (`0.123–0.160 s`, which paid Python callback overhead). Conversely, `PERSO-W3` strongly outperforms `OrdinaryDiffEq`'s standard unsplit Rosenbrock-W solver `ROS34PW2-KLU-1e-07` (`C_1e-3 = 0.0015` vs `77.01` blowup) and `Rodas5P-KLU-1e-07` on net-flux accuracy (`Net_1e-3 = 0.5392` vs `3.4857`), while preserving strict non-negativity and machine-precision stoichiometric invariants without iterative refinement.
