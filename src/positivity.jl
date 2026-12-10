"""Overflow-free rational positivity kernels, cancellation-safe updates, and bipartite stoichiometric components."""

"""
    sigma_rational(u::Float64, order::Int=2) -> Float64

Smooth rational positivity kernel:
`sigma_p(u) = sum_{j=0}^{p-1} u^j / sum_{j=0}^p u^j`.

Properties for all `u >= 0` and `order >= 1`:
1. `0 < sigma_p(u) <= 1` and `u * sigma_p(u) < 1` strictly;
2. `sigma_p(u) - 1 = -u^p / (1 + u + ... + u^p) = O(u^p)`, preserving `p`-th order accuracy;
3. Overflow-free evaluation for arbitrarily large `u` via reciprocal formulation when `u > 1`.
"""
@inline function sigma_rational(u::Float64, order::Int = 2)::Float64
    if u <= 0.0
        return 1.0
    end
    if order <= 1
        return 1.0 / (1.0 + u)
    end
    if u <= 1.0
        num = 1.0
        term = 1.0
        for _ in 1:(order - 1)
            term *= u
            num += term
        end
        return num / (num + term * u)
    end
    inv_u = 1.0 / u
    num = 1.0
    term = 1.0
    for _ in 1:(order - 1)
        term *= inv_u
        num += term
    end
    return inv_u * num / (num + term * inv_u)
end

"""
    rational_positivity_scale(y, dy, order) -> (alpha, tau, ok)

Compute scalar extent guard `alpha = sigma_p(tau)` ensuring `y + alpha * dy > 0` on
positive species. Returns `(0.0, Inf, false)` if any entry has `dy[i] < 0.0 && !(y[i] > 0.0)`.
"""
function rational_positivity_scale(
    y::AbstractVector{Float64},
    dy::AbstractVector{Float64},
    order::Int,
)::Tuple{Float64, Float64, Bool}
    @boundscheck length(y) == length(dy) ||
        throw(DimensionMismatch("length(y)=$(length(y)) must match length(dy)=$(length(dy))"))
    tau = 0.0
    has_neg = false
    @inbounds for i in eachindex(y, dy)
        yi = y[i]
        dyi = dy[i]
        if dyi < 0.0
            if !(yi > 0.0)
                return (0.0, Inf, false)
            end
            ratio = -dyi / yi
            if !has_neg || ratio > tau
                tau = ratio
                has_neg = true
            end
        end
    end
    has_neg || return (1.0, 0.0, true)
    return (sigma_rational(tau, order), tau, true)
end

"""
    rational_positivity_scale(y, dy, idx, order) -> (alpha, tau, ok)

Indexed overload over species subset `idx` for `block_budget` component loops without slicing.
"""
function rational_positivity_scale(
    y::AbstractVector{Float64},
    dy::AbstractVector{Float64},
    idx::AbstractVector{Int},
    order::Int,
)::Tuple{Float64, Float64, Bool}
    @boundscheck length(y) == length(dy) ||
        throw(DimensionMismatch("length(y)=$(length(y)) must match length(dy)=$(length(dy))"))
    tau = 0.0
    has_neg = false
    @inbounds for k in eachindex(idx)
        i = idx[k]
        yi = y[i]
        dyi = dy[i]
        if dyi < 0.0
            if !(yi > 0.0)
                return (0.0, Inf, false)
            end
            ratio = -dyi / yi
            if !has_neg || ratio > tau
                tau = ratio
                has_neg = true
            end
        end
    end
    has_neg || return (1.0, 0.0, true)
    return (sigma_rational(tau, order), tau, true)
end

@inline function _positivity_inv_denom(tau::Float64, order::Int)::Float64
    if order <= 0
        return 1.0
    elseif tau <= 1.0
        denom = 1.0
        term = 1.0
        for _ in 1:order
            term *= tau
            denom += term
        end
        return 1.0 / denom
    else
        inv_tau = 1.0 / tau
        denom_rev = 1.0
        term = 1.0
        for _ in 1:order
            term *= inv_tau
            denom_rev += term
        end
        if order * log10(tau) > 300.0
            return 0.0
        else
            return (inv_tau^order) / denom_rev
        end
    end
end

"""
    cancellation_safe_add!(dest, y, dy, alpha, tau, order)

Compute `dest .= y .+ alpha .* dy` in-place, avoiding float64 subtraction cancellation
whenever `1 - alpha * tau_i` rounds `<= 0`. Safe when `dest === y` or `dest === dy`.
"""
function cancellation_safe_add!(
    dest::AbstractVector{Float64},
    y::AbstractVector{Float64},
    dy::AbstractVector{Float64},
    alpha::Float64,
    tau::Float64,
    order::Int,
)
    @boundscheck (length(dest) == length(y) && length(y) == length(dy)) ||
        throw(DimensionMismatch("dest, y, and dy must have equal length"))
    computed_inv_denom = false
    inv_denom = 0.0
    @inbounds for i in eachindex(dest, y, dy)
        yi = y[i]
        dyi = dy[i]
        cand = yi + alpha * dyi
        if yi > 0.0 && dyi < 0.0 && cand <= 0.0
            if !computed_inv_denom
                inv_denom = _positivity_inv_denom(tau, order)
                computed_inv_denom = true
            end
            tau_i = -dyi / yi
            rem = inv_denom + max(0.0, tau - tau_i) * alpha
            cand = yi * rem
        end
        dest[i] = cand
    end
    return dest
end

"""
    cancellation_safe_add!(dest, y, dy, idx, alpha, tau, order)

Indexed overload over species subset `idx` for `block_budget` component updates without slicing.
"""
function cancellation_safe_add!(
    dest::AbstractVector{Float64},
    y::AbstractVector{Float64},
    dy::AbstractVector{Float64},
    idx::AbstractVector{Int},
    alpha::Float64,
    tau::Float64,
    order::Int,
)
    @boundscheck (length(dest) == length(y) && length(y) == length(dy)) ||
        throw(DimensionMismatch("dest, y, and dy must have equal length"))
    computed_inv_denom = false
    inv_denom = 0.0
    @inbounds for k in eachindex(idx)
        i = idx[k]
        yi = y[i]
        dyi = dy[i]
        cand = yi + alpha * dyi
        if yi > 0.0 && dyi < 0.0 && cand <= 0.0
            if !computed_inv_denom
                inv_denom = _positivity_inv_denom(tau, order)
                computed_inv_denom = true
            end
            tau_i = -dyi / yi
            rem = inv_denom + max(0.0, tau - tau_i) * alpha
            cand = yi * rem
        end
        dest[i] = cand
    end
    return dest
end

"""
    build_stoichiometric_components(S::SparseMatrixCSC{Float64, Int}) -> Vector{Tuple{Vector{Int}, Vector{Int}}}

Find connected components `(species_idx, rxn_idx)` of the bipartite graph of `S`,
with indices sorted in ascending 1-based order.
"""
function build_stoichiometric_components(S::SparseMatrixCSC{Float64, Int})::Vector{Tuple{Vector{Int}, Vector{Int}}}
    St = SparseMatrixCSC(S')
    n_states, n_rxns = size(S)
    visited_s = falses(n_states)
    visited_r = falses(n_rxns)
    components = Tuple{Vector{Int}, Vector{Int}}[]
    r_queue = Int[]

    rows_S = rowvals(S)
    vals_S = nonzeros(S)
    rows_St = rowvals(St)
    vals_St = nonzeros(St)

    @inbounds for r0 in 1:n_rxns
        visited_r[r0] && continue
        visited_r[r0] = true
        empty!(r_queue)
        push!(r_queue, r0)
        comp_r = Int[]
        comp_s = Int[]
        while !isempty(r_queue)
            r = pop!(r_queue)
            push!(comp_r, r)
            for p in nzrange(S, r)
                vals_S[p] == 0.0 && continue
                s_idx = rows_S[p]
                if !visited_s[s_idx]
                    visited_s[s_idx] = true
                    push!(comp_s, s_idx)
                    for q in nzrange(St, s_idx)
                        vals_St[q] == 0.0 && continue
                        rn = rows_St[q]
                        if !visited_r[rn]
                            visited_r[rn] = true
                            push!(r_queue, rn)
                        end
                    end
                end
            end
        end
        sort!(comp_s)
        sort!(comp_r)
        push!(components, (comp_s, comp_r))
    end
    return components
end
