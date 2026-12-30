module PersoODECatalystExt

import Catalyst
import PersoODE
import Symbolics
using SparseArrays: SparseMatrixCSC, findnz, nonzeros, rowvals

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

struct SparseJacKernel{K}
    update!::K
end

function (kernel::SparseJacKernel)(G, y)
    kernel.update!(nonzeros(G), y)
    return G
end

function compile_kernel(expressions, species, params, p)
    _, evaluate! = Symbolics.build_function(expressions, species, params;
        expression = Val(false), iip_config = (false, true), cse = true)
    return Kernel(evaluate!, p)
end

function _nonempty_row_mask(A::SparseMatrixCSC)
    mask = falses(size(A, 1))
    rows = rowvals(A)
    vals = nonzeros(A)
    for k in eachindex(rows, vals)
        iszero(vals[k]) || (mask[rows[k]] = true)
    end
    return mask
end

function _nonempty_row_mask(A::AbstractMatrix)
    mask = falses(size(A, 1))
    for j in axes(A, 2), i in axes(A, 1)
        iszero(A[i, j]) || (mask[i] = true)
    end
    return mask
end

function _contains_derivative(ex)
    u = Symbolics.unwrap(ex)
    Symbolics.is_derivative(u) && return true
    Symbolics.iscall(u) || return false
    return any(_contains_derivative, Symbolics.arguments(u))
end

function _solve_linear_target(eq, target)
    expr = try
        Symbolics.unwrap(Symbolics.symbolic_linear_solve(eq, target))
    catch err
        err isa AssertionError && throw(ArgumentError(
            "Non-linear algebraic equation is not supported: $eq"))
        rethrow()
    end
    for v in Symbolics.get_variables(expr)
        isequal(Symbolics.unwrap(v), target) && throw(ArgumentError(
            "Cyclic algebraic equation for $target: $eq"))
    end
    return expr
end

function _check_acyclic_rules(rules::Dict{Any, Any})
    state = Dict{Any, Int}()
    function visit(node)
        st = get(state, node, 0)
        st == 2 && return
        st == 1 && throw(ArgumentError("Cyclic algebraic equations involving $node"))
        state[node] = 1
        for v in Symbolics.get_variables(rules[node])
            uv = Symbolics.unwrap(v)
            haskey(rules, uv) && visit(uv)
        end
        state[node] = 2
    end
    for k in keys(rules)
        visit(k)
    end
end

function _extract_algebraic_rules(rn, all_species, params, S_full)
    eqs = vcat(Catalyst.nonreactions(rn), Catalyst.observed(rn))
    for eq in eqs
        (_contains_derivative(eq.lhs) || _contains_derivative(eq.rhs)) &&
            throw(ArgumentError("Differential non-reaction equations are not supported: $eq"))
    end

    has_stoich = _nonempty_row_mask(S_full)
    stoich_species = Set{Any}(Symbolics.unwrap(all_species[i]) for i in eachindex(all_species) if has_stoich[i])
    param_set = Set{Any}(Symbolics.unwrap(k) for k in params)

    alg_candidates = Set{Any}(Symbolics.unwrap(v) for v in Catalyst.nonspecies(rn))
    for (i, s) in enumerate(all_species)
        if Catalyst.isbc(s) && !(Symbolics.unwrap(s) in stoich_species)
            push!(alg_candidates, Symbolics.unwrap(s))
        end
    end
    for eq in Catalyst.observed(rn)
        lhs = Symbolics.unwrap(eq.lhs)
        if !(lhs in stoich_species) && !(lhs in param_set) && !(lhs isa Number)
            push!(alg_candidates, lhs)
        end
    end

    rules = Dict{Any, Any}()
    pending = collect(eqs)
    while !isempty(pending)
        progress = false
        next_pending = eltype(pending)[]
        for eq in pending
            lhs = Symbolics.unwrap(eq.lhs)
            rhs = Symbolics.unwrap(eq.rhs)
            if lhs in alg_candidates
                haskey(rules, lhs) && throw(ArgumentError("Duplicate algebraic equation for $lhs"))
                rules[lhs] = rhs
                progress = true
            elseif rhs in alg_candidates && !(lhs isa Number && iszero(lhs))
                haskey(rules, rhs) && throw(ArgumentError("Duplicate algebraic equation for $rhs"))
                rules[rhs] = lhs
                progress = true
            else
                cands = Any[]
                for v in Symbolics.get_variables(lhs - rhs)
                    uv = Symbolics.unwrap(v)
                    if uv in alg_candidates && !haskey(rules, uv)
                        push!(cands, uv)
                    end
                end
                if isempty(cands)
                    throw(ArgumentError("Unsupported non-reaction equation: $eq"))
                elseif length(cands) == 1
                    target = only(cands)
                    rules[target] = _solve_linear_target(eq, target)
                    progress = true
                else
                    push!(next_pending, eq)
                end
            end
        end
        isempty(next_pending) && break
        progress || throw(ArgumentError(
            "Unsupported or cyclic algebraic equations: $(first(next_pending))"))
        pending = [Symbolics.Equation(
            Symbolics.fixpoint_sub(Symbolics.unwrap(e.lhs), rules),
            Symbolics.fixpoint_sub(Symbolics.unwrap(e.rhs), rules)) for e in next_pending]
    end

    for dict in (Catalyst.bindings(rn), Catalyst.initial_conditions(rn))
        for (k, v) in dict
            uk = Symbolics.unwrap(k)
            if uk in alg_candidates && !haskey(rules, uk)
                rules[uk] = Symbolics.unwrap(v)
            end
        end
    end

    _check_acyclic_rules(rules)
    return rules
end

"""
    PersoODE.ReactionSystem(rn::Catalyst.ReactionSystem, u0=nothing, p=nothing;
                            groups=:auto, jac=true, pools=:auto)

Compile an autonomous, reaction-only network (with optional acyclic algebraic
assignment/output rules). Supply ordered numeric vectors or maps keyed by
dynamic species and parameter names. Omitted values use Catalyst defaults.
The symbolic flux Jacobian and conservation laws are computed at construction.
"""
function PersoODE.ReactionSystem(rn::Catalyst.ReactionSystem, u0 = nothing, p = nothing;
        groups = :auto, jac::Bool = true, pools = :auto)
    isempty(Catalyst.get_systems(rn)) || throw(ArgumentError("Flatten the Catalyst network first"))
    Catalyst.isautonomous(rn) && !Catalyst.isspatial(rn) ||
        throw(ArgumentError("PersoODE requires autonomous, non-spatial reaction rates"))
    isempty(Catalyst.continuous_events(rn)) && isempty(Catalyst.discrete_events(rn)) ||
        throw(ArgumentError("Catalyst events cannot be imported automatically"))

    all_species, params = Catalyst.species(rn), Catalyst.parameters(rn)
    S_full = Catalyst.netstoichmat(rn; sparse = true)
    rules = _extract_algebraic_rules(rn, all_species, params, S_full)

    assigned_vars = Set{Any}(keys(rules))
    keep_idx = [i for (i, s) in enumerate(all_species) if !(Symbolics.unwrap(s) in assigned_vars)]
    dynamic_species = all_species[keep_idx]
    isempty(dynamic_species) && throw(ArgumentError("Network has no dynamic species"))
    any(Catalyst.isbc, dynamic_species) && throw(ArgumentError("Boundary species require explicit handling"))

    values = Dict{Any, Any}(Catalyst.initial_conditions(rn))
    merge!(values, Catalyst.bindings(rn))
    for (k, v) in rules
        values[k] = v
    end
    set_values!(values, dynamic_species, u0, "u0")
    set_values!(values, params, p, "p")
    y0 = Float64[resolve_value(s, values) for s in dynamic_species]
    parameters = Float64[resolve_value(k, values) for k in params]

    S = length(keep_idx) == length(all_species) ? S_full : S_full[keep_idx, :]
    if pools === :auto
        laws = Catalyst.conservationlaws(rn)
        if !isempty(laws) && length(keep_idx) < length(all_species)
            laws = laws[:, keep_idx]
            keep_rows = findall(_nonempty_row_mask(laws))
            laws = laws[keep_rows, :]
        end
        pools = isempty(laws) ? nothing : laws
    end
    combinatoric = Catalyst.get_combinatoric_ratelaws(rn)
    rates = Symbolics.Num[Catalyst.oderatelaw(rx; combinatoric_ratelaw = combinatoric)
                          for rx in Catalyst.reactions(rn)]
    if !isempty(rules)
        rates = Symbolics.Num[Symbolics.Num(Symbolics.fixpoint_sub(Symbolics.unwrap(r), rules))
                              for r in rates]
    end
    allowed_vars = Set{Any}(Symbolics.unwrap(s) for s in dynamic_species)
    union!(allowed_vars, Symbolics.unwrap(k) for k in params)
    for r in rates
        for v in Symbolics.get_variables(r)
            Symbolics.unwrap(v) in allowed_vars || throw(ArgumentError(
                "Reaction rate depends on unsupported non-species variable $v"))
        end
    end

    flux! = compile_kernel(rates, dynamic_species, params, parameters)
    # A catalyst can affect a rate even when its net stoichiometry is zero.
    dependencies = Symbolics.jacobian_sparsity(rates, dynamic_species)
    flux_jac = if jac
        rows, cols, _ = findnz(dependencies)
        derivatives = Symbolics.sparsejacobian_vals(rates, dynamic_species, rows, cols)
        template = SparseMatrixCSC{Float64, Int}(dependencies)
        update! = compile_kernel(derivatives, dynamic_species, params, parameters)
        PersoODE.InPlaceFluxJacobian(template, SparseJacKernel(update!))
    end
    return PersoODE.ReactionSystem(S, flux!, y0, groups; dependencies, flux_jac, pools)
end

end # module
