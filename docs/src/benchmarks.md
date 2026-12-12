# Benchmarks

All verification and benchmark suites were executed on Julia `1.13.4` (`NT-x86_64-w64-mingw32`, `DifferentialEquations v8.1.1`) with single-threaded BLAS (`OPENBLAS_NUM_THREADS=1`, `OMP_NUM_THREADS=1`, `MKL_NUM_THREADS=1`, `NUMEXPR_NUM_THREADS=1`, `BLAS.set_num_threads(1)`), using 1 warmup plus 5 randomized interleaved repeats (median wall-clock reported).

## Reproducing Benchmarks

To keep `main` lightweight for `Pkg.add`, the benchmark scripts, SBML/BioNetGen model fixtures, and raw JSON reports are maintained on the dedicated `benchmarks` branch:

```bash
git fetch origin benchmarks
git checkout benchmarks
```

From the `benchmarks` branch (with `DifferentialEquations` installed in the active environment):

```julia
julia benchmarks/bench_perso.jl
julia benchmarks/bench_external_models.jl
julia benchmarks/bench_large_models.jl
```

Detailed reports and raw results on the `benchmarks` branch:
- [`benchmarks/BENCHMARK_REPORT.md`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/BENCHMARK_REPORT.md) and [`benchmarks/results_julia.json`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/results_julia.json)
- [`benchmarks/EXTERNAL_MODELS_REPORT.md`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/EXTERNAL_MODELS_REPORT.md) and [`benchmarks/results_external_models.json`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/results_external_models.json)
- [`benchmarks/LARGE_MODELS_REPORT.md`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/LARGE_MODELS_REPORT.md) and [`benchmarks/results_large_models.json`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/results_large_models.json)

---

## Verification & `k-ecoli457` Headline Results

- **Zero-Allocation `k-ecoli457` (`3003` states, `5239` reactions, `456` enzyme pools):** `0` bytes allocated per call for `flux!`, `InPlaceFluxJacobian`, `ode_rhs!`, and `ode_jac!`; complex-step Jacobian max absolute error `1.19e-7` (relative `4.72e-16`).
- **Empirical W-Method Orders:** `1.978` (`W2`), `1.981` (`W2_Cayley`), `1.980` (`W2SA`), `2.977` (`W3` with ``\sigma_3``), degrading to `1.982` when `W3` is intentionally paired with mismatched ``\sigma_2``.
- **10% Linear-Solver Noise Immunity (`k-ecoli457`, `schur_refine_steps = 0`):** `4.68e-17` relative drift across all `456` enzyme pools vs `4.88e-3` in direct species-space updates (`1.04e14x` immunity ratio).
- **Canonical Stiff & Positivity Suite (`B0a` ratio `1e6`, `B0b`, `Robertson [0, 10^4]`):** Strictly positive trajectories (`clipping_count = 0`, `projection_count = 0`) and machine-precision invariant conservation (`<= 1.33e-15`) even under `h = 100.0` macro-steps where unthrottled `W2` reaches `-12.86` (`B0b`) and `-7.03e9` (`Robertson`).
- **`k-ecoli457` Full-Trajectory Performance (`t in [0, 1e-4]`):**
  - `PERSO-W3-Dense-1e-03`: **`0.5449 s`** (`736` acc, `C_1e-5 = 0.1468`, `Net_1e-3 = 0.5392`, `E_pool = 4.20e-11`, `0` resets) — **`2.51x` faster** than Python `PERSO` (`1.3692 s`) and **`1.80x` faster** than unsplit `PERSO-W3-Unsplit-1e-03` (`0.9794 s`).
  - `PERSO-W3-Dense-1e-05`: **`0.6683 s`** (`893` acc, `C_1e-5 = 0.0651`, `Net_1e-3 = 0.3006`, `E_pool = 1.60e-11`, `0` resets) — **`2.33x` faster** than Python `PERSO` (`1.5548 s`).
  - vs `OrdinaryDiffEq` (`KLUFactorization`, zero-alloc sparse `J = S * G`): `QNDF-KLU-1e-08` (`0.0560 s`) and `FBDF-KLU-1e-08` (`0.0897 s`) remain faster than single-step `PERSO-W3` via higher-order multistep reuse (`1` Jacobian, `49–58` LUs vs `94–111` Jacobians, `143–166` LUs), whereas `PERSO-W3` avoids `ROS34PW2-KLU-1e-07`'s `C_1e-3 = 77.01` blowup and `Rodas5P-KLU-1e-07`'s `Net_1e-3 = 3.4857` loss.

---

## External Multi-Domain Benchmark Suite (6 Downloaded Models)

Six external public stiff models (BioModels SBML + SciMLBenchmarks `POLLU`) are downloaded with SHA-256 provenance under `benchmarks/models/` on the `benchmarks` branch and compiled into zero-allocation (`0 B`) Julia adapters ([`benchmarks/bench_external_models.jl`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/bench_external_models.jl), full report in [`benchmarks/EXTERNAL_MODELS_REPORT.md`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/EXTERNAL_MODELS_REPORT.md)):

| Model | Domain | `n / m / Pools` | `10%` Noise `E_pool` (Immunity) | `PERSO-W2SA` (`raw y0`) | `PERSO-W3` (`rtol=1e-4`) | Baseline Observations (`OrdinaryDiffEq`) |
|---|---|---|---|---|---|---|
| `BIOMD0000000061` | Yeast Glycolysis | `22 / 24 / 2` | `1.64e-17` (`4.80e8×`) | `7.54 ms`, `E_pool=1.20e-15` | `3.17 ms` (`raw`), `E_pool=4.62e-16` | `QNDF` `0.97 ms`, `FBDF` `E_pool=1.94e-9` |
| `BIOMD0000000070` | Human Erythrocyte | `40 / 38 / 7` | `2.64e-17` (`7.14e14×`) | `3.91 ms`, `E_pool=6.53e-16` | `2.21 ms` (`trace`), `E_pool=3.61e-16` | `ROS34PW2-1e-05`: `min=-9.14e-2` (`6` neg); `FBDF` `E_pool=1.20e-6` |
| `BIOMD0000000335` | Blood Coagulation | `34 / 31 / 10` | `6.27e-17` (`6.86e8×`) | `38.45 ms`, `neg=0`, `E_pool=5.10e-15` | `27.25 ms` (`trace`), `neg=0` | `FBDF`/`QNDF`/`Rodas5P` hit `8–110` significant negatives |
| `BIOMD0000000049` | EGF/NGF-MAPK | `94 / 150 / 18` | `5.66e-17` (`2.38e14×`) | `40.09 ms`, `err=2.86e-4`, `E_pool=3.04e-15` | `196.35 ms` (`trace`), `E_pool=2.09e-15` | `FBDF` `2.71 ms`, `E_pool=4.63e-7` |
| `BIOMD0000000667` | EGFR-MAPK | `103 / 148 / 8` | `5.50e-17` (`3.91e9×`) | `128.49 ms`, `err=4.21e-4`, `E_pool=2.79e-15` | `44.96 ms` (`trace`), `E_pool=2.81e-15` | `FBDF` `3.85 ms`; `Rodas5P`/`ROS34PW2` slightly `< 0` |
| `POLLU` | Atmospheric Chem | `20 / 25 / 3` | `3.84e-17` (`5.59e12×`) | `4.17 ms`, `err=1.99e-4`, `E_pool=2.05e-15` | `1.46 ms` (`trace`), `E_pool=1.31e-15` | `QNDF` `0.94 ms`; `FBDF` `E_pool=7.24e-7` |

*(Honest trade-off: `W2` and `W2SA` have non-negative tableau weights and integrate all 6 models directly from raw `y0` with `neg = 0`, whereas 4-stage `W3` (`ROS34PW2`) has negative ``A_{32}`` and requires trace initialization `max.(y0, 1e-18 .* scale)` when `y0` contains exact zeros.)*

---

## Large-Scale Benchmark Suite (5 Models up to `n = 3,744, m = 58,276`)

Five larger stiff signaling networks — two BioModels SBML models and three SciMLBenchmarks / ReactionNetworkImporters BioNetGen (`.net`) models compiled via a zero-allocation (`0 B`) pure-Julia loader ([`benchmarks/bng_loader.jl`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/bng_loader.jl)) — are evaluated in [`benchmarks/bench_large_models.jl`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/bench_large_models.jl) (full report in [`benchmarks/LARGE_MODELS_REPORT.md`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/LARGE_MODELS_REPORT.md), raw data in [`benchmarks/results_large_models.json`](https://github.com/ryanguo13/PersoODE.jl/blob/benchmarks/benchmarks/results_large_models.json)):

| Model | Domain | `n / m / Pools` | Schur Elim | `10%` Noise Immunity | `PERSO` Highlights (`neg = 0`) | Baseline Observations (`OrdinaryDiffEq`) |
|---|---|---|---|---|---|---|
| `BIOMD0000000175` | ErbB Signaling (SBML) | `118 / 102 / 24` | `73.7%` | `4.48e-17` (`3.15e14×`) | `W2SA` (`raw`): `68.0 ms`, `E_pool=2.43e-15` | `QNDF` `2.6 ms`; `ROS34PW2-1e-05`: `1` neg |
| `BIOMD0000000205` | EGFR Endocytosis (SBML) | `194 / 205 / 36` | `88.7%` | `7.25e-18` (`2.19e14×`) | `W2SA` (`raw`): `187.7 ms`, `E_pool=6.76e-15` | All 4 (`FBDF`/`QNDF`/`Rodas5P`/`ROS34PW2`) hit `1–11` negs |
| `egfr_net` | EGFR Signaling (BNG) | `356 / 3,749 / 5` | `18.5%` | `7.41e-17` (`1.43e4×`) | `W3-Sparse` (`trace`): **`47.8 ms`** (`11.4×` vs unsplit) | Faster than `Rodas5P` (`83.4 ms`, `6` neg) & `ROS34PW2` (`259.5 ms`, `7` neg) |
| `BCR` | B-Cell Receptor (BNG) | `1,122 / 24,388 / 6` | `16.8%` | `9.38e-17` (`7.17e10×`) | `W3-Sparse` (`trace`): `35.47 s`, `E_pool=2.01e-14` | `QNDF` `3.28 s` (`233` neg); `FBDF` (`135–186` neg); `ROS34PW2` (`306` neg) |
| `fceri_gamma2` | FcεRI Signaling (BNG) | `3,744 / 58,276 / 4` | `1.9%` | `3.21e-17` (`4.50e12×`) | `W3-Sparse` (`trace`): **`28.56 s`**; `W2SA` (`raw`): `63.12 s` | `QNDF` `12.41 s`; `W3-trace` beats `Rodas5P` (`39.93 s`) & `ROS34PW2` (`72.58 s`, `7` neg) |
