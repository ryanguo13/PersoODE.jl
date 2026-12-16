module PersoODE

using LinearAlgebra
using Printf
using SparseArrays
import CommonSolve: solve, solve!

include("types.jl")
include("positivity.jl")
include("tableaus.jl")
include("screening.jl")
include("block_schur.jl")
include("events.jl")
include("solver.jl")
include("precompile.jl")

export ReactionSystem,
       auto_groups,
       PresetTimeEvents,
       PERSO,
       InPlaceFluxJacobian,
       PERSOConfig,
       PERSOStats,
       PERSOSolution,
       PERSOError,
       PERSOSolver,
       step_fixed,
       integrate_fixed,
       integrate,
       solve,
       solve!

end # module PersoODE
