# Internal Architecture & API

```@meta
CurrentModule = PersoODE
```

## Internal Modules Overview

- **`tableaus.jl`:** Constructs and transforms Rosenbrock-W and Cayley extent-pullback tableaus (`_transform_rosenbrock`, `make_perso_tableau`) into stage-solve coefficients `(gamma, A_u, C, m, m_hat, m_diff, m_d2)` for `:W2`, `:W2_Cayley`, `:W2SA`, and `:W3`.
- **`positivity.jl`:** Implements overflow-free smooth rational positivity kernels (`sigma_rational`, `rational_positivity_scale`), float64 cancellation-safe state updates (`cancellation_safe_add!`), and bipartite stoichiometric connected-component discovery (`build_stoichiometric_components`).
- **`screening.jl`:** Provides CSC-based fast/slow reaction-group time-scale screening (`FastGroupScreen`, `eval_full_gradient`, `evaluate!`) using a supplied Jacobian, a colored Jacobian from the sparse AD extension, or complex-step differentiation. Preallocated slots sum contributions to each group and state before computing weighted absolute row sums.
- **`block_schur.jl`:** Implements vertex-separator block-diagonal Schur elimination (`build_structural_separator`, `StructuralBlockSchur`, `build_desc`, `factor_schur`, `SchurDescriptor`, `SchurFactor`, and `CommonSolve.solve!` / `CommonSolve.solve` for zero-allocation sparse and dense separator solves).

## Internal Types and Functions

```@autodocs
Modules = [PersoODE]
Public = false
```

## Internal CommonSolve Methods

```@docs
solve!(::Vector{Float64}, ::PersoODE.SchurFactor, ::AbstractVector{Float64})
solve(::PersoODE.SchurFactor, ::AbstractVector{Float64})
```
