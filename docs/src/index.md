# PersoODE.jl

**Push-Through Extent-Resolvent Stoichiometric Operator (`PERSO`)** — a single-step, history-free, positivity-preserving fast–slow Rosenbrock-W solver for stiff autonomous metabolic and reaction-network ODEs ``\dot{y} = S\,w(y)`` in Julia.

## Mathematical & Structural Guarantees

1. **Woodbury Push-Through Extent-Pullback Resolvent:**
   - Dynamically partitions reaction groups into fast (``F``) and slow (``S``) modes via [`PersoODE.FastGroupScreen`](@ref) without any multistep history or controller resets (`controller_resets == 0`).
   - Factors only the active fast species subspace ``A_F`` via dense LU (``n \le 64``) or [`PersoODE.StructuralBlockSchur`](@ref) vertex-separator elimination (``n > 64``), then pulls the active solve ``\tilde{z}_{A_F}`` back into reaction-extent space before applying the stoichiometry ``S``.
   - Preserves all linear stoichiometric invariants ``L^T y(t) = L^T y_0`` up to machine roundoff even under `10%` linear-solver noise and `schur_refine_steps = 0`.
2. **Order-Matched Smooth Rational Positivity Guard (``\sigma_p``):**
   - Derivative-free rational extent limiter ``\sigma_p(\tau) = \frac{1 + \tau + \dots + \tau^{p-1}}{1 + \tau + \dots + \tau^p}`` gated on stoichiometric net depletion ``\tau = \max_{i:\Delta y_i < 0} (-\Delta y_i / y_i)`` with overflow-free reciprocal evaluation and [`PersoODE.cancellation_safe_add!`](@ref).
   - `positivity_kernel = :auto` matches ``\sigma_2`` to 2nd-order variants (`:W2`, `:W2_Cayley`, `:W2SA`) and ``\sigma_3`` to 3rd-order `:W3` (`ROS34PW2`), preserving classical empirical order without 1st-order Patankar damping bias and without clipping or projection (`clipping_count == 0`, `projection_count == 0`).
3. **Zero-Allocation Hot Paths:**
   - Preallocated [`PersoODE.PERSOWorkspace`](@ref), cached [`PersoODE.PartitionEntry`](@ref) buffers, in-place [`InPlaceFluxJacobian`](@ref) updates, and zero-allocation [`PersoODE.StructuralBlockSchur`](@ref) solves.

## Installation & Ecosystem Compatibility

`PersoODE.jl` targets Julia `>= 1.10` and depends on `CommonSolve.jl`, `PrecompileTools.jl` and Julia standard libraries (`LinearAlgebra`, `Printf`, `SparseArrays`).

Install the registered release from Julia's General registry.

```julia
using Pkg
Pkg.add("PersoODE")
```

This documentation tracks the `main` branch and may describe changes ahead of the registered release. To follow it exactly, install the development version from GitHub.

```julia
using Pkg
Pkg.add(url = "https://github.com/ryanguo13/PersoODE.jl", rev = "main")
```

Use `solve(solver, times)` for adaptive integration. It extends `CommonSolve.solve` and can be used alongside `DifferentialEquations.jl`. The in-place `CommonSolve.solve!` method handles internal Schur linear solves.

Optional integrations include [automatic sparse Jacobians](sparse_ad.md), [Catalyst and SBML models](catalyst.md), and [scheduled events and SciML callbacks](events.md).

## Documentation Contents

- **[Quickstart & Variants](@ref)**: End-to-end `B0b` enzyme-kinetics example, Jacobian options, solver variant comparison (`:W2`, `:W2_Cayley`, `:W2SA`, `:W3`), initialization guidance, and dense vs `:sparse` Schur selection.
- **[Mathematical Theory & Formal Proofs](@ref)**: Structural No-Go barriers, Pillar I Woodbury extent-pullback and Pillar II rational positivity guard (``\sigma_p``) theorems, Rosenbrock-W stability, Lean 4.36.0 machine-verification summary, and literature positioning.
- **[Benchmarks](@ref)**: Complete verification metrics on `k-ecoli457`, the 6-model external multi-domain SBML/`POLLU` suite, the 5-model large-scale signaling suite up to `n = 3,744, m = 58,276`, and instructions for reproducing runs from the `benchmarks` branch.
- **[Public API](@ref)**: Reference documentation for all exported types and integration functions, including `CommonSolve.solve`.
- **[Internal Architecture & API](@ref)**: Architectural overview of `tableaus.jl`, `positivity.jl`, `screening.jl`, and `block_schur.jl`, plus full docstrings for all internal symbols and `CommonSolve.solve!`.
