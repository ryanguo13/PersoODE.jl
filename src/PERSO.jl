module PERSO

using LinearAlgebra
using Printf
using SparseArrays

include("types.jl")
include("positivity.jl")
include("tableaus.jl")
include("screening.jl")
include("block_schur.jl")
include("solver.jl")

export ReactionSystem,
       InPlaceFluxJacobian,
       PERSOTableau,
       PERSOConfig,
       PERSOStats,
       PERSOSolution,
       PERSOError,
       PERSOSolver,
       make_perso_tableau,
       sigma_rational,
       rational_positivity_scale,
       cancellation_safe_add!,
       build_stoichiometric_components,
       FastGroupScreen,
       StructuralBlockSchur,
       SchurDescriptor,
       SchurFactor,
       build_structural_separator,
       build_desc,
       factor_schur,
       solve!,
       step_fixed,
       integrate_fixed,
       integrate,
       solve

end # module PERSO
