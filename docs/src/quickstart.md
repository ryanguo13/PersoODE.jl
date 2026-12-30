# Quickstart & Variants

## Quickstart Example (`B0b` Enzyme Kinetics)

The example below models a stiff reversible enzyme-binding and catalysis network (`B0b`):
- ``R_1: E + S \to ES`` (fast)
- ``R_2: ES \to E + S`` (fast)
- ``R_3: ES \to E + P`` (slow)

```julia
using SparseArrays
using PersoODE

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

### Choosing a flux Jacobian

By default, the solver computes complex-step derivatives with an imaginary perturbation of `1e-24im`. This requires analytic rates that support `ComplexF64`. Loading the [sparse AD extension](sparse_ad.md) switches the default to a preallocated colored Jacobian. An explicit [`InPlaceFluxJacobian`](@ref) takes precedence in either case.

## Grouping and repeated solves

Use `ReactionSystem(S, flux!, y0; groups=:auto, pools=pools)` to group equal or opposite columns and set default invariant pools. With no grouping option each reaction starts in its own group. A solver can override the system pools, including with `pools=nothing` to disable monitoring.

Reuse the same solver for successive calls to `solve(solver, times; y0=new_state)`. Each new partition creates a cache entry. Previously visited partitions reuse their structural data and buffers. The per-call counters are `stats.partition_builds` and `stats.partition_cache_hits`. Pass `reset_cache=true` to clear the cache before integration. Construct a new solver when the network structure changes.

Use one solver per concurrent task. Solvers built from the same system each
own their in-place Jacobian matrix and any sparse AD work buffers. They reuse
the rate and Jacobian update functions. If your functions capture mutable
data, give each task its own data or synchronize access.

### Pools, Open-Ledger Conservation, and Integration Entry Points

- **`pools`:** Pass a `(n_pools, n_states)` conservation matrix ``L^T`` to `PERSOSolver(...; pools = pools)` to track `max_committed_pool_error` and `max_trial_pool_error` in [`PERSOStats`](@ref). Exact stoichiometric conservation holds by construction because all updates take the form ``\Delta y = S\,\Delta \xi``.
- **`ledger_weights`:** For open networks with boundary fluxes, pass `ledger_weights` (vector of length `n_states`) to audit `ledger_increment`, `ledger_quadrature_difference`, and `ledger_residual` via 4/8-point Gauss-Legendre quadrature over the stage-consistent dense output.
- **Entry points:**
  - `solve(solver, times; y0 = nothing)` and `integrate(solver, times; y0 = nothing)` run adaptive Rosenbrock-W integration with dense output at all requested `times`.
  - `integrate_fixed(solver, y0, start, stop, steps; fixed_groups = nothing)` runs uniform fixed-step integration without adaptivity.
  - `step_fixed(solver, y, h; part = nothing, fixed_groups = nothing)` executes a single fixed step and returns `(y_cand, step_info)`.

### Output times and step limits

Pass at least two finite times that remain strictly increasing after conversion to `Float64`. The initial state belongs to `times[1]`. Each column `sol.u[:, k]` gives the state at `times[k]`. The solver can use dense output to sample several times within a single accepted step.

Even very short intervals can produce a measurable change. For a constant source of `1e15` units per second, the state increases by one unit in `1e-15` seconds.

```@example
using PersoODE
source!(v, y) = (v[1] = 1e15; return v)
sys = ReactionSystem(ones(1, 1), source!, [1.0], [[1]])
sol = solve(PERSOSolver(sys, ones(1)), [0.0, 5e-16, 1e-15])
@assert sol.u[1, :] ≈ [1.0, 1.5, 2.0] # hide
sol.u[1, :]
```

`solve` and `integrate` throw `PERSOError` if a step cannot advance the clock or if `max_steps` is exhausted before the final time. The budget counts both accepted and rejected attempts. Inspect `err.stats.failure_reason` and `err.stats.accepted_steps` to diagnose the failure.

## Variant Guide

Available variants in `PERSOConfig(variant = ...)`:

| Variant | Stages | Order | Tableau Weights | Best Suited For |
|---|---|---|---|---|
| `:W2` | 2 | 2 | All non-negative | Exact-zero `y0`, robust positivity-critical runs |
| `:W2_Cayley` | 2 | 2 | Cayley midpoint (``\alpha_{21} = 2\gamma``) | Exact Cayley midpoint on linear fast subsystems |
| `:W2SA` | 3 | 2 | Stiffly accurate, all non-negative (``A_u, m``), L-stable embedded error | Exact-zero `y0` with stronger embedded error estimator |
| `:W3` | 4 | 3 | Stiffly accurate `ROS34PW2` (negative ``A_{32}, b_2``), degree-2 dense output | Strictly positive (or trace-initialized) `y0`, higher accuracy |

### Raw Zero `y0` vs. Trace Initialization

- **Non-negative 2nd-order variants (`:W2`, `:W2SA`)** have non-negative stage and step combination weights, so they integrate cleanly directly from raw initial conditions `y0` containing exact zeros (`0.0`).
- **3rd-order `:W3` (`ROS34PW2`)** has negative internal tableau entries (``A_{32} \approx -0.11299``, ``b_2 \approx -1.22325``). If `y0` contains exact `0.0` entries on active species, an internal stage can pull a zero-concentration species negative and trigger `:negative_zero_species_stage` / step-size underflow. When running `:W3` on models with exact zeros in `y0`, initialize with a tiny trace floor:

```julia
y0_trace = max.(y0, 1e-18 .* scale)
sol = solve(solver, times; y0 = y0_trace)
```

## Dense vs. `:sparse` `StructuralBlockSchur`

- For `n_states <= 64`, `PERSOSolver` automatically uses dense `LU` factorization (`dense_linalg = true`).
- For `n_states > 64`, `PERSOSolver` builds a [`PersoODE.StructuralBlockSchur`](@ref) vertex separator:
  - `schur_mode = :dense` (default): eliminates block-diagonal components ``E`` and factors the dense separator Schur complement ``S_M`` with `lu!`. Fastest for intermediate networks (`n \approx 65..250`) or high block elimination ratios.
  - `schur_mode = :sparse`: assembles ``A_{MM}``, ``A_{EM}``, ``A_{EE}^{-1}``, ``W_E``, and the Schur complement directly in CSC sparse format and factors via sparse `UMFPACK` `lu` without dense ``O(n_M^2)`` allocation. Recommended for large combinatorial networks (`n \ge 300`, e.g., BioNetGen models `egfr_net`, `BCR`, `fceri_gamma2`).
