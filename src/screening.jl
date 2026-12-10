"""Fast CSC-based group time-scale screening for PERSO adaptive splitting."""

"""
    FastGroupScreen(system::ReactionSystem, scale::AbstractVector{<:Real})

Precomputed stoichiometric group classifier and flux Jacobian evaluator for
fast evaluation of per-group time-scale proxies `kappa`.
"""
struct FastGroupScreen{RS<:ReactionSystem}
    system::RS
    S::SparseMatrixCSC{Float64, Int}
    scale::Vector{Float64}
    mapping::SparseMatrixCSC{Float64, Int}
    factors::Vector{Float64}
    general::Vector{Int}
    z_c::Vector{ComplexF64}
    v_c::Vector{ComplexF64}
    v_r::Vector{Float64}
    row_acc::Vector{Float64}
end

function FastGroupScreen(system::ReactionSystem, scale::AbstractVector{<:Real})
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
    rows = Int[]
    cols = Int[]
    signs = Float64[]
    general = Int[]

    for i in 1:n_groups
        group = system.groups[i]
        c0 = group[1]
        first[i] = c0
        if length(group) == 1
            push!(rows, i)
            push!(cols, c0)
            push!(signs, 1.0)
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
            push!(general, i)
        else
            for k in 1:length(group)
                push!(rows, i)
                push!(cols, group[k])
                push!(signs, local_signs[k])
            end
        end
    end

    mapping = sparse(rows, cols, signs, n_groups, n_rxns)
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
    v_r = Vector{Float64}(undef, n_rxns)
    row_acc = Vector{Float64}(undef, n_states)

    return FastGroupScreen(
        system,
        S,
        scale_vec,
        mapping,
        factors,
        general,
        z_c,
        v_c,
        v_r,
        row_acc,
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

    fj = screen.system.flux_jac
    if fj isa InPlaceFluxJacobian
        return fj(y)
    elseif fj !== nothing
        G = fj(y)
        return G isa SparseMatrixCSC{Float64, Int} ? G : sparse(Float64.(G))
    end

    z_c = screen.z_c
    v_c = screen.v_c
    colptr = Vector{Int}(undef, n_states + 1)
    rowval = Int[]
    nzval = Float64[]
    colptr[1] = 1
    for j in 1:n_states
        @inbounds for k in 1:n_states
            z_c[k] = ComplexF64(y[k], 0.0)
        end
        @inbounds z_c[j] += 1e-24im
        screen.system.flux!(v_c, z_c)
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

"""
    evaluate!(kap::Vector{Float64}, screen::FastGroupScreen, y::AbstractVector{Float64}; need_kappa::Bool=true)

Compute `(kap, G)` at state `y`. When `need_kappa` is `false`, returns `(nothing, G)`
without modifying `kap`.
"""
function evaluate!(
    kap::Vector{Float64},
    screen::FastGroupScreen,
    y::AbstractVector{Float64};
    need_kappa::Bool = true,
)
    G = eval_full_gradient(screen, y)
    if !need_kappa
        return (nothing, G)
    end

    n_groups = length(screen.factors)
    length(kap) == n_groups ||
        throw(DimensionMismatch("length(kap)=$(length(kap)) must match n_groups=$n_groups"))

    fill!(kap, 0.0)
    MG = screen.mapping * G
    mg_colptr = MG.colptr
    mg_rowval = MG.rowval
    mg_nzval = MG.nzval
    scale = screen.scale
    @inbounds for col in 1:size(MG, 2)
        sc = scale[col]
        for p in mg_colptr[col]:(mg_colptr[col + 1] - 1)
            kap[mg_rowval[p]] += abs(mg_nzval[p]) * sc
        end
    end

    factors = screen.factors
    @inbounds for i in 1:n_groups
        kap[i] *= factors[i]
    end

    if !isempty(screen.general)
        n_states = size(screen.S, 1)
        row_acc = screen.row_acc
        for i in screen.general
            group = screen.system.groups[i]
            SG = screen.S[:, group] * G[group, :]
            fill!(row_acc, 0.0)
            sg_colptr = SG.colptr
            sg_rowval = SG.rowval
            sg_nzval = SG.nzval
            @inbounds for col in 1:size(SG, 2)
                sc = scale[col]
                for p in sg_colptr[col]:(sg_colptr[col + 1] - 1)
                    row_acc[sg_rowval[p]] += abs(sg_nzval[p]) * sc
                end
            end
            mx = 0.0
            @inbounds for r in 1:n_states
                v = row_acc[r] / scale[r]
                if !isfinite(v) || v > mx
                    mx = v
                end
            end
            kap[i] = mx
        end
    end

    if !all(isfinite, kap)
        throw(PERSOError("Nonfinite group time-scale proxy"))
    end
    return (kap, G)
end
