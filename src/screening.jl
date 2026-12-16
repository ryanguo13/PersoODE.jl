"""Fast CSC-based group time-scale screening for PERSO adaptive splitting."""

@noinline function _call_flux!(f, v::Vector{Float64}, y::Vector{Float64})::Nothing
    f(v, y)
    return nothing
end

@noinline function _call_flux!(f, v::Vector{Float64}, y::AbstractVector{Float64})::Nothing
    f(v, y)
    return nothing
end

@noinline function _call_flux_complex!(f, v::Vector{ComplexF64}, y::Vector{ComplexF64})::Nothing
    f(v, y)
    return nothing
end

@noinline function _call_jac_update!(u, G::SparseMatrixCSC{Float64, Int}, y::Vector{Float64})::Nothing
    u(G, y)
    return nothing
end

@noinline function _call_jac_update!(u, G::SparseMatrixCSC{Float64, Int}, y::AbstractVector{Float64})::Nothing
    u(G, y)
    return nothing
end

@noinline function _call_jac_oop_sparse(fj, y::AbstractVector{Float64})::SparseMatrixCSC{Float64, Int}
    G = fj(y)
    return G isa SparseMatrixCSC{Float64, Int} ? G : sparse(Float64.(G))
end

"""
    FastGroupScreen(system::ReactionSystem, scale::AbstractVector{<:Real})

Precomputed stoichiometric group classifier and flux Jacobian evaluator for
fast evaluation of per-group time-scale proxies `kappa`.
"""
struct FastGroupScreen
    system::ReactionSystem
    flux!::Any
    flux_jac::Any
    jac_template::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    jac_update!::Any
    S::SparseMatrixCSC{Float64, Int}
    scale::Vector{Float64}
    rxn_group::Vector{Int}
    rxn_sign::Vector{Float64}
    factors::Vector{Float64}
    row_slot::Vector{Int}
    slot_group::Vector{Int}
    slot_row::Vector{Int}
    column::Vector{Float64}
    touched::Vector{Int}
    seen::Vector{Bool}
    z_c::Vector{ComplexF64}
    v_c::Vector{ComplexF64}
    row_acc::Vector{Float64}
end

function FastGroupScreen(@nospecialize(system::ReactionSystem), scale::AbstractVector{<:Real})
    S = copy(system.S)
    dropzeros!(S)
    n_states, n_rxns = size(S)

    scale_vec = scale isa Vector{Float64} ? copy(scale) : Float64.(collect(scale))
    length(scale_vec) == n_states ||
        throw(DimensionMismatch("length(scale)=$(length(scale_vec)) must match n_states=$n_states"))
    all(x -> isfinite(x) && x > 0.0, scale_vec) ||
        throw(ArgumentError("scale entries must be finite and strictly positive"))

    colptr = S.colptr
    rowval = S.rowval
    nzval = S.nzval

    n_groups = length(system.groups)
    first = Vector{Int}(undef, n_groups)
    rxn_group = zeros(Int, n_rxns)
    rxn_sign = ones(n_rxns)
    # Collinear groups use one slot each. Other groups use one slot per
    # distinct (group, state) so cancellations occur before taking abs.
    row_slot = zeros(Int, nnz(S))
    slot_group = Int[]
    slot_row = Int[]

    for i in 1:n_groups
        group = system.groups[i]
        c0 = group[1]
        first[i] = c0
        if length(group) == 1
            rxn_group[c0] = i
            continue
        end

        s0 = colptr[c0]
        e0 = colptr[c0 + 1] - 1
        len0 = e0 - s0 + 1
        idx0 = @view rowval[s0:e0]
        dat0 = @view nzval[s0:e0]

        local_signs = Float64[1.0]
        is_gen = false
        for k in 2:length(group)
            cj = group[k]
            s1 = colptr[cj]
            e1 = colptr[cj + 1] - 1
            if e1 - s1 + 1 != len0 || @view(rowval[s1:e1]) != idx0
                is_gen = true
                break
            end
            dat1 = @view nzval[s1:e1]
            if dat1 == dat0
                push!(local_signs, 1.0)
            else
                all_neg = true
                @inbounds for m in 1:len0
                    if dat1[m] != -dat0[m]
                        all_neg = false
                        break
                    end
                end
                if all_neg
                    push!(local_signs, -1.0)
                else
                    is_gen = true
                    break
                end
            end
        end

        if is_gen
            slots = Dict{Int, Int}()
            for j in group, p in nzrange(S, j)
                row_slot[p] = get!(slots, rowval[p]) do
                    push!(slot_group, i)
                    push!(slot_row, rowval[p])
                    n_groups + length(slot_row)
                end
            end
        else
            for k in 1:length(group)
                rxn_group[group[k]] = i
                rxn_sign[group[k]] = local_signs[k]
            end
        end
    end

    n_slots = n_groups + length(slot_row)
    factors = zeros(Float64, n_groups)
    @inbounds for i in 1:n_groups
        c0 = first[i]
        s0 = colptr[c0]
        e0 = colptr[c0 + 1] - 1
        if e0 >= s0
            mx = 0.0
            for p in s0:e0
                v = abs(nzval[p]) / scale_vec[rowval[p]]
                if v > mx
                    mx = v
                end
            end
            factors[i] = mx
        end
    end

    z_c = Vector{ComplexF64}(undef, n_states)
    v_c = Vector{ComplexF64}(undef, n_rxns)
    flux! = system.flux!
    flux_jac = system.flux_jac
    jac_template = flux_jac isa InPlaceFluxJacobian ? (flux_jac.template::SparseMatrixCSC{Float64, Int}) : nothing
    jac_update! = flux_jac isa InPlaceFluxJacobian ? flux_jac.update! : nothing
    return FastGroupScreen(
        system, flux!, flux_jac, jac_template, jac_update!,
        S, scale_vec, rxn_group, rxn_sign, factors,
        row_slot, slot_group, slot_row, zeros(n_slots),
        Vector{Int}(undef, n_slots), fill(false, n_slots),
        z_c, v_c, zeros(n_slots),
    )
end

"""
    eval_full_gradient(screen::FastGroupScreen, y::AbstractVector{Float64}) -> SparseMatrixCSC{Float64, Int}

Evaluate the `(n_rxns × n_states)` flux Jacobian `dw/dy` at state `y`, using
`system.flux_jac` if available or complex-step differentiation otherwise.
"""
function eval_full_gradient(screen::FastGroupScreen, y::AbstractVector{Float64})::SparseMatrixCSC{Float64, Int}
    n_states, n_rxns = size(screen.S)
    length(y) == n_states ||
        throw(DimensionMismatch("length(y)=$(length(y)) must match n_states=$n_states"))

    if screen.jac_template !== nothing
        G = screen.jac_template
        _call_jac_update!(screen.jac_update!, G, y)
        return G
    elseif screen.flux_jac !== nothing
        return _call_jac_oop_sparse(screen.flux_jac, y)
    end

    z_c = screen.z_c
    v_c = screen.v_c
    flux! = screen.flux!
    colptr = Vector{Int}(undef, n_states + 1)
    rowval = Int[]
    nzval = Float64[]
    colptr[1] = 1
    for j in 1:n_states
        @inbounds for k in 1:n_states
            z_c[k] = ComplexF64(y[k], 0.0)
        end
        @inbounds z_c[j] += 1e-24im
        _call_flux_complex!(flux!, v_c, z_c)
        @inbounds for r in 1:n_rxns
            val = imag(v_c[r]) * 1e24
            if val != 0.0
                push!(rowval, r)
                push!(nzval, val)
            end
        end
        colptr[j + 1] = length(rowval) + 1
    end
    return SparseMatrixCSC{Float64, Int}(n_rxns, n_states, colptr, rowval, nzval)
end

@inline function _accumulate!(screen, count, slot, value)
    @inbounds if screen.seen[slot]
        screen.column[slot] += value
    else
        count += 1
        screen.touched[count] = slot
        screen.seen[slot] = true
        screen.column[slot] = value
    end
    return count
end

"""
    evaluate!(kap::Vector{Float64}, screen::FastGroupScreen, y::AbstractVector{Float64}; need_kappa::Bool=true)

Compute `(kap, G)` at state `y`. When `need_kappa` is `false`, returns `(nothing, G)`
without modifying `kap`.
"""
@inline function evaluate!(
    kap::Vector{Float64},
    screen::FastGroupScreen,
    y::AbstractVector{Float64};
    need_kappa::Bool = true,
)
    G = eval_full_gradient(screen, y)
    need_kappa || return (nothing, G)
    _classify!(kap, screen, G)
    return (kap, G)
end

function _classify!(kap, screen, G)
    n_groups = length(screen.factors)
    length(kap) == n_groups ||
        throw(DimensionMismatch("length(kap)=$(length(kap)) must match n_groups=$n_groups"))

    S = screen.S
    size(G) == reverse(size(S)) || throw(DimensionMismatch("Invalid flux Jacobian size"))
    scale = screen.scale
    acc = screen.row_acc
    fill!(acc, 0.0)
    @inbounds for j in axes(G, 2)
        count = 0
        for p in nzrange(G, j)
            r = G.rowval[p]
            group = screen.rxn_group[r]
            if group != 0
                count = _accumulate!(screen, count, group, screen.rxn_sign[r] * G.nzval[p])
            else
                for q in nzrange(S, r)
                    count = _accumulate!(screen, count, screen.row_slot[q], S.nzval[q] * G.nzval[p])
                end
            end
        end
        for k in 1:count
            slot = screen.touched[k]
            acc[slot] += abs(screen.column[slot]) * scale[j]
            screen.seen[slot] = false
        end
    end
    @inbounds for i in 1:n_groups
        kap[i] = acc[i] * screen.factors[i]
    end
    @inbounds for k in eachindex(screen.slot_row)
        i = screen.slot_group[k]
        kap[i] = max(kap[i], acc[n_groups + k] / scale[screen.slot_row[k]])
    end

    if !all(isfinite, kap)
        throw(PERSOError("Nonfinite group time-scale proxy"))
    end
    return kap
end
