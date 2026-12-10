# PERSO.jl

[![CI](https://github.com/ryanguo13/PERSO.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/ryanguo13/PERSO.jl/actions/workflows/CI.yml)

**Push-Through Extent-Resolvent Stoichiometric Operator (`PERSO`)** — a single-step, history-free, positivity-preserving fast–slow Rosenbrock-W solver for stiff autonomous metabolic and reaction-network ODEs $\dot{y} = S\,w(y)$ in Julia.

## Mathematical & Structural Properties

1. **Woodbury Push-Through Extent-Pullback Resolvent:**
   - Dynamically partitions reaction groups into fast ($F$) and slow ($S$) modes via `FastGroupScreen` without any multistep history or controller resets (`controller_resets == 0`).
   - Factors only the active fast species subspace $A_F$ via dense LU ($n \le 64$) or `StructuralBlockSchur` vertex-separator elimination ($n > 64$), then pulls the active solve $\tilde{z}_{A_F}$ back into reaction-extent space before applying the stoichiometry $S$.
   - Preserves all linear stoichiometric invariants $L^T y(t) = L^T y_0$ up to machine roundoff even under `10%` linear-solver noise and `schur_refine_steps = 0`.
2. **Order-Matched Smooth Rational Positivity Guard ($\sigma_p$):**
   - Derivative-free rational extent limiter $\sigma_p(\tau) = \frac{1 + \tau + \dots + \tau^{p-1}}{1 + \tau + \dots + \tau^p}$ gated on stoichiometric net depletion $\tau = \max_{i:\Delta y_i < 0} (-\Delta y_i / y_i)$ with overflow-free reciprocal evaluation and `cancellation_safe_add!`.
   - `positivity_kernel = :auto` matches $\sigma_2$ to 2nd-order variants (`:W2`, `:W2_Cayley`, `:W2SA`) and $\sigma_3$ to 3rd-order `:W3` (`ROS34PW2`), preserving classical empirical order without 1st-order Patankar damping bias and without clipping or projection (`clipping_count == 0`, `projection_count == 0`).
3. **Zero-Allocation Hot Paths:**
   - Preallocated `PERSOWorkspace`, cached `PartitionEntry` buffers, in-place `InPlaceFluxJacobian` updates, and zero-allocation `StructuralBlockSchur` solves.

## Installation & Environment

`PERSO.jl` depends only on Julia standard libraries (`LinearAlgebra`, `Printf`, `SparseArrays`) and targets Julia `>= 1.10`.

Install directly from GitHub using `Pkg`:
```julia
using Pkg
Pkg.add(url = "https://github.com/ryanguo13/PERSO.jl")
```

For local development or running the test suite:
```julia
using Pkg
Pkg.develop(path = "/path/to/PERSO.jl")
Pkg.test("PERSO")
```

## Quickstart Example

```julia
using SparseArrays
using PERSO

# Stiff reversible enzyme-binding + catalysis network (B0b):
#   R1: E + S -> ES  (fast)
#   R2: ES -> E + S  (fast)
#   R3: ES -> E + P  (slow)
S = sparse([
    -1.0  1.0  1.0;
    -1.0  1.0  0.0;
     1.0 -1.0 -1.0;
     0.0  0.0  1.0
])

function flux!(v, y)
    @inbounds begin
        v[1] = 4e4 * y[1] * y[2]
        v[2] = 2e4 * y[3]
        v[3] = 0.7 * y[3]
    end
    return v
end

# Optional zero-allocation sparse flux Jacobian (n_rxns x n_states)
G_tpl = sparse([1, 1, 2, 3], [1, 2, 3, 3], ones(4), 3, 4)
flux_jac = InPlaceFluxJacobian(G_tpl, (G, y) -> begin
    G[1, 1] = 4e4 * y[2]
    G[1, 2] = 4e4 * y[1]
    G[2, 3] = 2e4
    G[3, 3] = 0.7
    return G
end)

y0 = [0.2, 1.3, 1e-18, 0.1]
groups = [[1, 2], [3]]
pools = [1.0 0.0 1.0 0.0; 0.0 1.0 1.0 1.0] # E_total and S_total

sys = ReactionSystem(S, flux!, y0, groups; flux_jac = flux_jac)
cfg = PERSOConfig(variant = :W3, rtol = 1e-4, positivity_kernel = :auto)
solver = PERSOSolver(sys, ones(4); config = cfg, pools = pools)

times = [0.0; 10.0 .^ range(-6, 0; length = 24)]
sol = solve(solver, times)

println("Accepted steps: ", sol.stats.accepted_steps,
        ", min(y): ", sol.stats.min_output,
        ", max pool error: ", sol.stats.max_committed_pool_error)
```

Available variants in `PERSOConfig(variant = ...)`:
- `:W2` — 2-stage L-stable Rosenbrock-W with non-negative stage weights.
- `:W2_Cayley` — 2-stage L-stable Cayley midpoint W2.
- `:W2SA` — 3-stage stiffly accurate W2 with L-stable embedded error estimator and non-negative weights.
- `:W3` — 4-stage stiffly accurate L-stable 3rd-order `ROS34PW2` with stage-consistent degree-2 dense output.

## Verification & Headline Benchmarks

Run the full verification and benchmark suite (from the default Julia environment with `DifferentialEquations` installed):
```powershell
julia benchmarks/bench_perso.jl
```

Verified highlights from [benchmarks/BENCHMARK_REPORT.md](benchmarks/BENCHMARK_REPORT.md) and [benchmarks/results_julia.json](benchmarks/results_julia.json) (Julia `1.13.4`, single-threaded BLAS, 1 warmup + 5 interleaved repeats):

- **Zero-Allocation `k-ecoli457` (`3003` states, `5239` reactions, `456` enzyme pools):** `0` bytes allocated per call for `flux!`, `InPlaceFluxJacobian`, `ode_rhs!`, and `ode_jac!`; complex-step Jacobian max absolute error `1.19e-7` (relative `4.72e-16`).
- **Empirical W-Method Orders:** `1.978` (`W2`), `1.981` (`W2_Cayley`), `1.980` (`W2SA`), `2.977` (`W3` with $\sigma_3$), degrading to `1.982` when `W3` is intentionally paired with mismatched $\sigma_2$.
- **10% Linear-Solver Noise Immunity (`k-ecoli457`, `schur_refine_steps = 0`):** `4.68e-17` relative drift across all `456` enzyme pools vs `4.88e-3` in direct species-space updates (`1.04e14x` immunity ratio).
- **Canonical Stiff & Positivity Suite (`B0a` ratio `1e6`, `B0b`, `Robertson [0, 10^4]`):** Strictly positive trajectories (`clipping_count = 0`, `projection_count = 0`) and machine-precision invariant conservation (`<= 1.33e-15`) even under `h = 100.0` macro-steps where unthrottled `W2` reaches `-12.86` (`B0b`) and `-7.03e9` (`Robertson`).
- **`k-ecoli457` Full-Trajectory Performance (`t in [0, 1e-4]`):**
  - `PERSO-W3-Dense-1e-03`: **`0.5449 s`** (`736` acc, `C_1e-5 = 0.1468`, `Net_1e-3 = 0.5392`, `E_pool = 4.20e-11`, `0` resets) — **`2.51x` faster** than Python `PERSO` (`1.3692 s`) and **`1.80x` faster** than unsplit `PERSO-W3-Unsplit-1e-03` (`0.9794 s`).
  - `PERSO-W3-Dense-1e-05`: **`0.6683 s`** (`893` acc, `C_1e-5 = 0.0651`, `Net_1e-3 = 0.3006`, `E_pool = 1.60e-11`, `0` resets) — **`2.33x` faster** than Python `PERSO` (`1.5548 s`).
  - vs `OrdinaryDiffEq` (`KLUFactorization`, zero-alloc sparse `J = S * G`): `QNDF-KLU-1e-08` (`0.0560 s`) and `FBDF-KLU-1e-08` (`0.0897 s`) remain faster than single-step `PERSO-W3` via higher-order multistep reuse (`1` Jacobian, `49–58` LUs vs `94–111` Jacobians, `143–166` LUs), whereas `PERSO-W3` avoids `ROS34PW2-KLU-1e-07`'s `C_1e-3 = 77.01` blowup and `Rodas5P-KLU-1e-07`'s `Net_1e-3 = 3.4857` loss.

## External Multi-Domain Benchmark Suite (6 Downloaded Models)

Six external public stiff models (BioModels SBML + SciMLBenchmarks `POLLU`) are downloaded with SHA-256 provenance under `benchmarks/models/` and compiled into zero-allocation (`0 B`) Julia adapters (`benchmarks/bench_external_models.jl`, full report in [benchmarks/EXTERNAL_MODELS_REPORT.md](benchmarks/EXTERNAL_MODELS_REPORT.md)):

| Model | Domain | `n / m / Pools` | `10%` Noise `E_pool` (Immunity) | `PERSO-W2SA` (`raw y0`) | `PERSO-W3` (`rtol=1e-4`) | Baseline Observations (`OrdinaryDiffEq`) |
|---|---|---|---|---|---|---|
| `BIOMD0000000061` | Yeast Glycolysis | `22 / 24 / 2` | `1.64e-17` (`4.80e8×`) | `7.54 ms`, `E_pool=1.20e-15` | `3.17 ms` (`raw`), `E_pool=4.62e-16` | `QNDF` `0.97 ms`, `FBDF` `E_pool=1.94e-9` |
| `BIOMD0000000070` | Human Erythrocyte | `40 / 38 / 7` | `2.64e-17` (`7.14e14×`) | `3.91 ms`, `E_pool=6.53e-16` | `2.21 ms` (`trace`), `E_pool=3.61e-16` | `ROS34PW2-1e-05`: `min=-9.14e-2` (`6` neg); `FBDF` `E_pool=1.20e-6` |
| `BIOMD0000000335` | Blood Coagulation | `34 / 31 / 10` | `6.27e-17` (`6.86e8×`) | `38.45 ms`, `neg=0`, `E_pool=5.10e-15` | `27.25 ms` (`trace`), `neg=0` | `FBDF`/`QNDF`/`Rodas5P` hit `8–110` significant negatives |
| `BIOMD0000000049` | EGF/NGF-MAPK | `94 / 150 / 18` | `5.66e-17` (`2.38e14×`) | `40.09 ms`, `err=2.86e-4`, `E_pool=3.04e-15` | `196.35 ms` (`trace`), `E_pool=2.09e-15` | `FBDF` `2.71 ms`, `E_pool=4.63e-7` |
| `BIOMD0000000667` | EGFR-MAPK | `103 / 148 / 8` | `5.50e-17` (`3.91e9×`) | `128.49 ms`, `err=4.21e-4`, `E_pool=2.79e-15` | `44.96 ms` (`trace`), `E_pool=2.81e-15` | `FBDF` `3.85 ms`; `Rodas5P`/`ROS34PW2` slightly `< 0` |
| `POLLU` | Atmospheric Chem | `20 / 25 / 3` | `3.84e-17` (`5.59e12×`) | `4.17 ms`, `err=1.99e-4`, `E_pool=2.05e-15` | `1.46 ms` (`trace`), `E_pool=1.31e-15` | `QNDF` `0.94 ms`; `FBDF` `E_pool=7.24e-7` |

*(Honest trade-off: `W2` and `W2SA` have non-negative tableau weights and integrate all 6 models directly from raw `y0` with `neg = 0`, whereas 4-stage `W3` (`ROS34PW2`) has negative $A_{32}$ and requires trace initialization `max.(y0, 1e-18 .* scale)` when `y0` contains exact zeros.)*
