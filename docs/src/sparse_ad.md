# Automatic sparse flux Jacobians

Load the three optional packages before constructing a solver. A solver built
without a supplied `flux_jac` then computes the sparse matrix of rate derivatives
with one row per reaction and one column per species. A supplied Jacobian always
takes precedence. With the extension inactive, the default remains complex-step
differentiation.

```julia
using PersoODE, ForwardDiff, SparseConnectivityTracer, SparseMatrixColorings

# A transfers to B. Species C and D regulate the transfer rate.
function transfer!(v, y)
    v[1] = max(y[1], 0.0) * ifelse(y[1] > 0.5, y[3], y[4])
    return nothing
end

S = reshape([-1.0, 1.0, 0.0, 0.0], 4, 1)
system = ReactionSystem(S, transfer!, [1.0, 0.0, 0.8, 0.2])
solver = PERSOSolver(system, ones(4); pools = [1.0 1.0 0.0 0.0])
sol = solve(solver, [0.0, 0.1, 0.3])

jac = solver.system.flux_jac
@assert jac isa InPlaceFluxJacobian
@assert jac(system.y0) == [0.8 0.0 1.0 0.0]
@assert jac([0.2, 0.8, 0.8, 0.2]) == [0.2 0.0 0.0 0.2]
```

The solver traces the flux once with `TracerSparsityDetector`. This global trace
keeps both branches of `ifelse` and derivatives that vanish at the initial state.
It also adds regulators to the solver's structural dependencies. The original
`ReactionSystem` stays unchanged. Graph coloring groups species whose derivatives
can share a direction. Each call to `flux!` with dual numbers propagates up to twelve colors in a single pass,
or chunks larger color counts into batches of eight. The solver precomputes per-lane
extraction tables and reuses the dual buffers and sparse matrix.
Copy `jac(y)` to keep a snapshot across calls. Use a separate solver per thread.

## Writing compatible fluxes

- Assign every rate on every call. Keep arguments generic and allow tracer and
  dual values in any temporary storage. A fixed `Vector{Float64}` scratch buffer
  cannot hold these values.
- Prefer `ifelse` over state-dependent `if` or `?:` when both branches are valid
  to evaluate. At a kink or jump a unique derivative may not exist. The example
  checks each smooth branch away from the switching point.
- Supply `flux_jac` for unsupported operations or control flow. Global tracing
  errors propagate during setup. Rebuild the solver if captured data change the
  dependency pattern.
- For allocation-free Jacobian updates, use an allocation-free in-place rate
  function. Returning a freshly allocated vector from an out-of-place function
  adds that allocation to each dual evaluation.

## Reproducing the checks

From the repository root, run these commands in a fresh Julia session.

```julia
using Pkg
Pkg.activate(; temp = true)
Pkg.develop(path = pwd())
Pkg.add(["ForwardDiff", "SparseConnectivityTracer", "SparseMatrixColorings"])
include("test/extensions/sparse_ad.jl")
include("benchmark/sparse_ad.jl")
```

The benchmark checks agreement with analytic derivatives and zero bytes
allocated per warmed update. It reports median times for 11 batches of 300
updates on 3,000 states (and a 1,200-state, 1,600-reaction biochemical network).
Setup and compilation are excluded. The speed ratio
depends on the rate law. For simple products an analytic kernel can fill the
sparse values directly with very little arithmetic.
