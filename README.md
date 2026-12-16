<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/src/assets/logo-wordmark-dark.svg">
    <img alt="PersoODE.jl" src="docs/src/assets/logo-wordmark.svg" width="360">
  </picture>
</h1>

[![CI](https://github.com/ryanguo13/PersoODE.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/ryanguo13/PersoODE.jl/actions/workflows/CI.yml)
[![Docs | dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://ryanguo13.github.io/PersoODE.jl/dev/)
[![codecov](https://codecov.io/gh/ryanguo13/PersoODE.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/ryanguo13/PersoODE.jl)
[![Aqua QA](https://raw.githubusercontent.com/JuliaTesting/Aqua.jl/master/badge.svg)](https://github.com/JuliaTesting/Aqua.jl)

**Push-Through Extent-Resolvent Stoichiometric Operator (`PERSO`)** — a single-step, history-free, positivity-preserving fast–slow Rosenbrock-W solver for stiff autonomous metabolic and reaction-network ODEs $\dot{y} = S\,w(y)$ in Julia.

## Mathematical & Structural Guarantees

1. **Woodbury Push-Through Extent-Pullback Resolvent:**
   - Dynamically partitions reaction groups into fast ($F$) and slow ($S$) modes via `FastGroupScreen` without any multistep history or controller resets (`controller_resets == 0`).
   - Factors only the active fast species subspace $A_F$ via dense LU ($n \le 64$) or `StructuralBlockSchur` vertex-separator elimination ($n > 64$), then pulls the active solve $\tilde{z}_{A_F}$ back into reaction-extent space before applying the stoichiometry $S$.
   - Preserves all linear stoichiometric invariants $L^T y(t) = L^T y_0$ up to machine roundoff even under `10%` linear-solver noise and `schur_refine_steps = 0`.
2. **Order-Matched Smooth Rational Positivity Guard ($\sigma_p$):**
   - Derivative-free rational extent limiter $\sigma_p(\tau) = \frac{1 + \tau + \dots + \tau^{p-1}}{1 + \tau + \dots + \tau^p}$ gated on stoichiometric net depletion $\tau = \max_{i:\Delta y_i < 0} (-\Delta y_i / y_i)$ with overflow-free reciprocal evaluation and `cancellation_safe_add!`.
   - `positivity_kernel = :auto` matches $\sigma_2$ to 2nd-order variants (`:W2`, `:W2_Cayley`, `:W2SA`) and $\sigma_3$ to 3rd-order `:W3` (`ROS34PW2`), preserving classical empirical order without 1st-order Patankar damping bias and without clipping or projection (`clipping_count == 0`, `projection_count == 0`).
3. **Zero-Allocation Hot Paths:**
   - Preallocated `PERSOWorkspace`, cached `PartitionEntry` buffers, in-place `InPlaceFluxJacobian` updates, and zero-allocation `StructuralBlockSchur` solves.

## Installation

`PersoODE.jl` requires Julia 1.10 or later and depends on `CommonSolve.jl`, `PrecompileTools.jl` and three standard libraries (`LinearAlgebra`, `Printf`, `SparseArrays`). The adaptive solver extends `CommonSolve.solve`.

Install the registered release from Julia's General registry.

```julia
using Pkg
Pkg.add("PersoODE")
```

The [dev documentation](https://ryanguo13.github.io/PersoODE.jl/dev/) tracks `main`. To use the same code, install the development version from GitHub.

```julia
using Pkg
Pkg.add(url = "https://github.com/ryanguo13/PersoODE.jl", rev = "main")
```

For local development or running the test suite:
```julia
using Pkg
Pkg.develop(path = "/path/to/PersoODE.jl")
Pkg.test("PersoODE")
```

## Optional integrations

- [Sparse automatic differentiation](docs/src/sparse_ad.md) builds a reusable flux Jacobian when you load `ForwardDiff`, `SparseConnectivityTracer` and `SparseMatrixColorings`. Explicit Jacobians take precedence.
- [Catalyst and SBML](docs/src/catalyst.md) convert a reaction network to a stoichiometric matrix, grouped rates, a sparse symbolic Jacobian and conservation laws.
- [Events and SciML](docs/src/events.md) covers native `PresetTimeEvents` and the optional `PERSO()` algorithm for discrete callbacks, interpolation and plotting.

The optional packages live in a separate test environment. From the repository root, run the integration tests with

```sh
julia --project=test/extensions -e 'using Pkg; Pkg.develop(path=pwd()); Pkg.instantiate()'
julia --project=test/extensions test/extensions/runtests.jl
```

## Quickstart Example

```julia
using SparseArrays
using PersoODE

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

Column `sol.u[:, k]` holds the state at `times[k]`. On `main`, `solve` raises `PERSOError` if the step budget runs out before the final time. See [output times and step limits](https://ryanguo13.github.io/PersoODE.jl/dev/quickstart/#Output-times-and-step-limits) for details.

Available variants in `PERSOConfig(variant = ...)`:
- `:W2` — 2-stage L-stable Rosenbrock-W with non-negative stage weights.
- `:W2_Cayley` — 2-stage L-stable Cayley midpoint W2.
- `:W2SA` — 3-stage stiffly accurate W2 with L-stable embedded error estimator and non-negative weights.
- `:W3` — 4-stage stiffly accurate L-stable 3rd-order `ROS34PW2` with stage-consistent degree-2 dense output.

## Benchmark Highlights & Reproducibility

Verified highlights (Julia `1.13.4`, single-threaded BLAS, 1 warmup + 5 interleaved repeats; full tables and methodology on the [Documentation Benchmarks page](https://ryanguo13.github.io/PersoODE.jl/dev/benchmarks/)):

- **`k-ecoli457` (`3,003` states, `5,239` reactions, `456` enzyme pools):** `0 B` allocated per call for `flux!`, `InPlaceFluxJacobian`, `ode_rhs!`, and `ode_jac!`. `PERSO-W3-Dense-1e-03` runs in `0.5449 s` (`2.51×` faster than Python `PERSO` at `1.3692 s`, `1.80×` faster than unsplit `PERSO-W3-Unsplit` at `0.9794 s`), and `PERSO-W3-Dense-1e-05` achieves `C_1e-5 = 0.0651`, `E_pool = 1.60e-11`, and `0` resets while avoiding `ROS34PW2-KLU`'s `C_1e-3 = 77.01` blowup.
- **Empirical W-Method Orders:** `1.978` (`W2`), `1.981` (`W2_Cayley`), `1.980` (`W2SA`), and `2.977` (`W3` with $\sigma_3$), degrading to `1.982` when `W3` is intentionally paired with mismatched $\sigma_2$.
- **10% Linear-Solver Noise Immunity (`k-ecoli457`, `schur_refine_steps = 0`):** `4.68e-17` relative drift across all `456` enzyme pools vs `4.88e-3` in direct species-space updates (`1.04e14×` immunity ratio), with `clipping_count == 0` and `projection_count == 0`.
- **External Multi-Domain Suite (6 SBML + `POLLU` models, `n = 20..103`):** Non-negative `:W2`/`:W2SA` integrate all 6 models directly from raw `y0` with `neg = 0` and `E_pool <= 5.37e-15` (where `FBDF`/`QNDF`/`Rodas5P` hit `8–110` significant negatives on `BIOMD0000000335`), and `:W3` with trace initialization succeeds across all 6 models with `1.64e-17`–`6.27e-17` noise-test pool drift (`10^8×`–`10^14×` immunity).
- **Large-Scale Signaling Networks (5 SBML/BioNetGen models up to `fceri_gamma2` `n = 3,744, m = 58,276`):** `StructuralBlockSchur` achieves up to `88.7%` vertex elimination (`BIOMD0000000205`), `W3-Sparse` delivers an `11.4×` splitting speedup on `egfr_net` (`47.8 ms`, beating `Rodas5P` and `ROS34PW2`), and `W3-Sparse` completes `fceri_gamma2` in `28.56 s` (`E_pool = 1.60e-15`, `neg = 0`, faster than `Rodas5P` at `39.93 s` and `ROS34PW2` at `72.58 s`).

To keep `main` lightweight for `Pkg.add`, benchmark scripts, model fixtures, and raw JSON reports live on the `benchmarks` branch:
```bash
git fetch origin benchmarks
git checkout benchmarks
```
