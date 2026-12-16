# Catalyst and SBML

Add Catalyst to your PersoODE environment. For XML files, also add SBMLToolkit.
Loading Catalyst activates the PersoODE extension through Catalyst's Symbolics dependency.

```julia
import Pkg
Pkg.add(["Catalyst", "SBMLToolkit"])
```

## Solve an SBML model

The repository includes an SBML Level 3 Version 2 model of first-order transfer
from A to B. Run these four lines from the repository root, or replace the
path with your own SBML file.

```julia
using PersoODE, SBMLToolkit
rn = readSBML("test/extensions/transfer.xml", ReactionSystemImporter())
sys = PersoODE.ReactionSystem(rn)
sol = solve(PERSOSolver(sys, ones(length(sys.y0))), 0.0:0.1:1.0)
```

The importer reads initial amounts and kinetic parameters from the file. For
this model, A decays as `exp(-2t)` and A + B stays at 1. Check the largest
drift over accepted steps with `sol.stats.max_committed_pool_error`. Choose
species scales appropriate to your own model in place of the vector of ones.

### BioModels example BIOMD0000000335

The Hockin 2002 model includes one assignment rule for the reported quantity
`IIa_plus_1_2mIIa`. It does not feed back into any reaction. For this file
only, remove that output rule from the in-memory copy before conversion.
The result contains all 34 dynamic species and 10 conservation laws. The
reported quantity can be calculated from the solution as `IIa + 1.2 * mIIa`
in the model's unit-volume compartment.

```julia
using PersoODE, SBMLToolkit
model = readSBML("BIOMD0000000335.xml", DefaultImporter())
filter!(rule -> rule.variable != "IIa_plus_1_2mIIa", model.rules)
sys = PersoODE.ReactionSystem(SBMLToolkit.ReactionSystem(model))
sol = solve(PERSOSolver(sys, fill(1e-9, length(sys.y0)), PERSOConfig(variant = :W2)), 0.0:1.0:600.0)
```

This example uses `:W2` because `:W3` can reject its first stage at zero
initial amounts. SBMLToolkit may warn that it could only recover the net
rate of a reversible reaction. The net rate suffices for the deterministic ODE.

## Build a network in Julia

```julia
using PersoODE
import Catalyst
rn = Catalyst.@reaction_network begin
    (kf, kr), 2X <--> Y
end
sys = PersoODE.ReactionSystem(rn, [:X => 1.0, :Y => 0.0], [:kf => 3.0, :kr => 1.0])
sol = solve(PERSOSolver(sys, ones(2)), 0.0:0.1:1.0)
```

Here Catalyst's combinatorial convention gives the forward rate `kf * X^2 / 2`.
PersoODE puts both reactions in one group and monitors the pool `X + 2Y`.
The symbolic Jacobian has one row per flux and one column per species.
Its in-place update reuses a sparse matrix, so copy `sys.flux_jac(y)` if
you need to keep a snapshot.

## Conversion options

- Supply `u0` and `p` as vectors ordered by `Catalyst.species(rn)` and
  `Catalyst.parameters(rn)`, or as dictionaries or vectors of pairs keyed by
  names or symbolic variables. Omitted entries use the model's defaults.
  Rebuild the system to change kinetic parameters.
- `groups = :auto` groups matching and opposite stoichiometric columns.
  Pass `nothing` for singleton groups or supply a partition of reaction indices.
- `pools = :auto` uses `Catalyst.conservationlaws(rn)`. Supply your own matrix
  with one law per row or use `pools = nothing` to skip this computation.
- `jac = false` skips symbolic differentiation. The solver then uses its
  usual fallback for a missing flux Jacobian.

Use a flat, autonomous, non-spatial network with fixed stoichiometry and
numeric initial conditions. Conversion rejects additional equations, boundary
species and embedded events. Check that SBMLToolkit represents the features of
your file before using the converted network.
