module PersoODECatalystExt

import Catalyst
import PersoODE
import Symbolics
using SparseArrays: SparseMatrixCSC, findnz, nonzeros

# Normalize keys once at setup. Numeric vectors follow Catalyst's ordering.
function set_values!(values, vars, input, label)
    input === nothing && return
    if input isa AbstractVector && !(eltype(input) <: Pair) && all(x -> x isa Real, input)
        length(input) == length(vars) || throw(DimensionMismatch(
            "$label needs $(length(vars)) entries in Catalyst order"))
        for (var, x) in zip(vars, input)
            values[var] = x
        end
    else
        names = Dict(Symbolics.tosymbol(v; escape = false) => v for v in vars)
        allowed = Set(vars)
        for entry in input
            entry isa Pair || throw(ArgumentError("$label must be a vector or a map of pairs"))
            key, x = entry
            var = key isa Symbol ? get(names, key, nothing) : Symbolics.unwrap(key)
            var in allowed || throw(ArgumentError("Unknown $label key $key"))
            values[var] = x
        end
    end
end

function resolve_value(var, values)
    x = Symbolics.value(get(values, var, nothing))
    if x !== nothing && !(x isa Number)
        x = Symbolics.value(Symbolics.fixpoint_sub(x, values; fold = Val(true)))
    end
    x isa Real && isfinite(Float64(x)) || throw(ArgumentError("Missing or non-numeric value for $var"))
    return Float64(x)
end

# Capture the parameter vector in a concrete callable so both generated kernels
# have the same two-argument interface as hand-written PersoODE kernels.
struct Kernel{F}
    evaluate!::F
    p::Vector{Float64}
end

function (kernel::Kernel)(out, y)
    kernel.evaluate!(out, y, kernel.p)
    return out
end

function compile_kernel(expressions, species, params, p)
    _, evaluate! = Symbolics.build_function(expressions, species, params;
        expression = Val(false), iip_config = (false, true))
    return Kernel(evaluate!, p)
end

"""
    PersoODE.ReactionSystem(rn::Catalyst.ReactionSystem, u0=nothing, p=nothing;
                            groups=:auto, jac=true, pools=:auto)

Compile an autonomous, reaction-only network. Supply ordered numeric vectors or
maps keyed by species and parameter names. Omitted values use Catalyst defaults.
The symbolic flux Jacobian and conservation laws are computed at construction.
"""
function PersoODE.ReactionSystem(rn::Catalyst.ReactionSystem, u0 = nothing, p = nothing;
        groups = :auto, jac::Bool = true, pools = :auto)
    isempty(Catalyst.get_systems(rn)) || throw(ArgumentError("Flatten the Catalyst network first"))
    Catalyst.isautonomous(rn) && !Catalyst.isspatial(rn) ||
        throw(ArgumentError("PersoODE requires autonomous, non-spatial reaction rates"))
    isempty(Catalyst.nonreactions(rn)) && isempty(Catalyst.nonspecies(rn)) ||
        throw(ArgumentError("Only pure reaction networks are supported"))
    isempty(Catalyst.continuous_events(rn)) && isempty(Catalyst.discrete_events(rn)) ||
        throw(ArgumentError("Catalyst events cannot be imported automatically"))
    species, params = Catalyst.species(rn), Catalyst.parameters(rn)
    any(Catalyst.isbc, species) && throw(ArgumentError("Boundary species require explicit handling"))
    values = Dict{Any, Any}(Catalyst.initial_conditions(rn))
    merge!(values, Catalyst.bindings(rn))
    set_values!(values, species, u0, "u0")
    set_values!(values, params, p, "p")
    y0 = Float64[resolve_value(s, values) for s in species]
    parameters = Float64[resolve_value(k, values) for k in params]

    S = Catalyst.netstoichmat(rn; sparse = true)
    if pools === :auto
        laws = Catalyst.conservationlaws(rn)
        pools = isempty(laws) ? nothing : laws
    end
    combinatoric = Catalyst.get_combinatoric_ratelaws(rn)
    rates = Symbolics.Num[Catalyst.oderatelaw(rx; combinatoric_ratelaw = combinatoric)
                          for rx in Catalyst.reactions(rn)]
    flux! = compile_kernel(rates, species, params, parameters)
    # A catalyst can affect a rate even when its net stoichiometry is zero.
    dependencies = Symbolics.jacobian_sparsity(rates, species)
    flux_jac = if jac
        rows, cols, _ = findnz(dependencies)
        derivatives = Symbolics.sparsejacobian_vals(rates, species, rows, cols)
        template = SparseMatrixCSC{Float64, Int}(dependencies)
        update! = compile_kernel(derivatives, species, params, parameters)
        PersoODE.InPlaceFluxJacobian(template, (G, y) -> begin
            update!(nonzeros(G), y)
            return G
        end)
    end
    return PersoODE.ReactionSystem(S, flux!, y0, groups; dependencies, flux_jac, pools)
end

end # module
