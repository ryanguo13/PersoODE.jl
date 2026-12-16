# Scheduled events and SciML solutions

## Add pulses without extra dependencies

In this example, A converts to B at unit rate. Each pulse adds 0.125 to A.
Between pulses the sum A + B stays constant. After 100 pulses the sum is 13.5.

```julia
using PersoODE

sys = ReactionSystem(reshape([-1., 1.], 2, 1), (v, y) -> (v[1] = y[1]),
                     [1., 0.]; pools = [1. 1.])
solver = PERSOSolver(sys, ones(2); config = PERSOConfig(rtol = 1e-6))
doses = 0.1:0.1:10.0
events = PresetTimeEvents(doses, (y, t) -> (y[1] += 0.125))
native = solve(solver, 0.:0.05:10.; events)
@assert sum(native.u[:, end]) ≈ 13.5
@assert native.stats.event_count == 100
@assert native.stats.controller_resets == 0
```

The solver visits each distinct stop in the closed time span, including stops
outside the output grid. The callback modifies the state in place and must
preserve its length and leave every entry finite and nonnegative. Native output
at a stop includes the jump. You can reuse the same schedule across solves.

The solver checks pool errors against the baseline for each segment and adds
weighted jumps to the open ledger when `ledger_weights` are present. A jump
invalidates cached fluxes, gradients and factors. The step controller and
structural partitions remain available.

## Use SciMLBase and Plots

Load SciMLBase to enable `PERSO()` and the reaction network constructor for
`ODEProblem`. The following example reuses `sys` and `doses` above. Install
DiffEqCallbacks for `PresetTimeCallback` and Plots for plotting.

```julia
using SciMLBase, DiffEqCallbacks, Plots

prob = ODEProblem(sys, (0., 10.))
cb = PresetTimeCallback(collect(doses), i -> (i.u[1] += 0.125))
alg = PERSO(variant=:W3, scale=ones(2))
sol = solve(prob, alg; callback=cb, reltol=1e-6, saveat=0.5)
left = sol(0.1)
right = sol(0.1; continuity=:right)
@assert right - left ≈ [0.125, 0.]
@assert isapprox(sol(0.062; idxs=1), exp(-0.062); rtol=1e-4)
plot(sol)
```

For an ordinary `DiscreteCallback` the condition runs at each accepted endpoint.
Use `tstops` to guarantee a stop at an exact time. `PresetTimeCallback` schedules
its own stops. A `CallbackSet` can combine discrete callbacks. By default, both
sides of a jump are saved. Use `save_positions=(false, false)` on the callback
to suppress extra saves. The interpolant still preserves both sides.

The SciML solution retains state and stage data for each accepted step even
with a sparse `saveat` grid. Within a step, `sol(t)` uses the same positivity
kernel and stage coefficients as the native solver. For W3 this gives the
second-order dense extension. Queries must be within the solved interval.
`sol(t)` selects the left limit at a jump and `continuity=:right` selects the
post-event state.

The adapter accepts forward, autonomous `ReactionSystem` problems. A generic
ODE right-hand side lacks the reaction decomposition needed for PERSO.
The adapter supports state interpolation and discrete events. Continuous
root finding and interpolation of derivatives are outside this interface.
The `p` keyword on `ODEProblem` supplies callback data. Rates still use the
network's `flux!(v, y)` function.
