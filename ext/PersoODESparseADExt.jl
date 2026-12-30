module PersoODESparseADExt

import PersoODE
using PersoODE: ReactionSystem, InPlaceFluxJacobian
using SparseArrays: SparseMatrixCSC, nnz, nonzeros, nzrange, rowvals
using ForwardDiff: Dual, Partials, partials
using SparseConnectivityTracer: TracerSparsityDetector, jacobian_sparsity
using SparseMatrixColorings: ColoringProblem, GreedyColoringAlgorithm, coloring, column_colors

# Propagate up to 12 colors in one pass; larger systems chunk in AVX2-friendly batches of 8.
const SINGLE_BATCH_MAX_WIDTH = 12
const MAX_WIDTH = 8
struct FluxTag end

struct BatchTable
    lane_nzidx::Vector{Int}
    lane_rows::Vector{Int}
    offsets::Vector{Int}
    active_offsets::Vector{Int}
end

struct ColoredFlux{F, N}
    flux!::F
    ncolors::Int
    states::Vector{Dual{FluxTag, Float64, N}}
    rates::Vector{Dual{FluxTag, Float64, N}}
    batches::Vector{BatchTable}
    dirty::Base.RefValue{Bool}
end

# Reusing a prepared solver.system can reuse the read-only extraction tables.
# Copy the seeded duals and their recovery flag together after a failed update.
function PersoODE._solver_jacobian_update(work::ColoredFlux)
    return ColoredFlux(work.flux!, work.ncolors, copy(work.states), similar(work.rates),
                       work.batches, Ref(work.dirty[]))
end

@generated function _extract_lanes!(values::Vector{Float64},
                                    rates::Vector{Dual{FluxTag, Float64, N}},
                                    lane_nzidx::Vector{Int},
                                    lane_rows::Vector{Int},
                                    offsets::Vector{Int}) where {N}
    exprs = Expr[]
    for l in 1:N
        push!(exprs, quote
            @inbounds begin
                s = offsets[$l]
                e = offsets[$(l + 1)] - 1
                @simd for idx in s:e
                    values[lane_nzidx[idx]] = partials(rates[lane_rows[idx]], $l)
                end
            end
        end)
    end
    return quote
        $(exprs...)
        return nothing
    end
end

function _clear_active_lanes!(states_f64, batches::Vector{BatchTable})
    @inbounds for b in eachindex(batches)
        ao = batches[b].active_offsets
        @simd for idx in eachindex(ao)
            states_f64[ao[idx]] = 0.0
        end
    end
    return nothing
end

function (work::ColoredFlux{F, N})(G, y) where {F, N}
    Base.require_one_based_indexing(y)
    states = work.states
    length(y) == length(states) || throw(DimensionMismatch("wrong state length"))
    work.ncolors == 0 && return G

    rows, values = rowvals(G), nonzeros(G)
    rates = work.rates
    states_f64 = reinterpret(Float64, states)
    stride = N + 1
    @inbounds @simd for j in eachindex(y)
        states_f64[(j - 1) * stride + 1] = Float64(y[j])
    end

    if N == 1
        work.flux!(rates, states)
        @inbounds @simd for k in eachindex(values)
            values[k] = partials(rates[rows[k]], 1)
        end
    elseif work.ncolors <= N
        work.flux!(rates, states)
        tab = @inbounds work.batches[1]
        _extract_lanes!(values, rates, tab.lane_nzidx, tab.lane_rows, tab.offsets)
    else
        batches = work.batches
        if work.dirty[]
            _clear_active_lanes!(states_f64, batches)
            work.dirty[] = false
        end
        work.dirty[] = true
        @inbounds for b in eachindex(batches)
            tab = batches[b]
            ao = tab.active_offsets
            @simd for idx in eachindex(ao)
                states_f64[ao[idx]] = 1.0
            end
            work.flux!(rates, states)
            _extract_lanes!(values, rates, tab.lane_nzidx, tab.lane_rows, tab.offsets)
            @simd for idx in eachindex(ao)
                states_f64[ao[idx]] = 0.0
            end
        end
        work.dirty[] = false
    end
    return G
end

function _make_batch_table(G::SparseMatrixCSC{Float64, Int}, colors::Vector{Int}, offset::Int, N::Int, track_active::Bool)
    rows = rowvals(G)
    counts = zeros(Int, N)
    for j in eachindex(colors)
        l = colors[j] - offset
        if 1 <= l <= N
            counts[l] += length(nzrange(G, j))
        end
    end
    offsets = Vector{Int}(undef, N + 1)
    offsets[1] = 1
    for l in 1:N
        offsets[l + 1] = offsets[l] + counts[l]
    end
    total = offsets[N + 1] - 1
    lane_nzidx = Vector{Int}(undef, total)
    lane_rows = Vector{Int}(undef, total)
    cursor = copy(offsets)
    for j in eachindex(colors)
        l = colors[j] - offset
        if 1 <= l <= N
            pos = cursor[l]
            for k in nzrange(G, j)
                lane_nzidx[pos] = k
                lane_rows[pos] = rows[k]
                pos += 1
            end
            cursor[l] = pos
        end
    end
    active_offsets = Int[]
    if track_active
        stride = N + 1
        for j in eachindex(colors)
            l = colors[j] - offset
            if 1 <= l <= N
                push!(active_offsets, (j - 1) * stride + 1 + l)
            end
        end
    end
    return BatchTable(lane_nzidx, lane_rows, offsets, active_offsets)
end

function _build_colored_flux(flux!::F, G::SparseMatrixCSC{Float64, Int}, colors::Vector{Int},
                             ncolors::Int, n::Int, m::Int, ::Val{N}) where {F, N}
    T = Dual{FluxTag, Float64, N}
    @assert isbitstype(T) && sizeof(T) == (N + 1) * sizeof(Float64) && fieldoffset(T, 1) == 0

    states = Vector{T}(undef, n)
    rates = Vector{T}(undef, m)
    batches = BatchTable[]

    if ncolors == 0
        zero_p = Partials(ntuple(_ -> 0.0, Val(N)))
        fill!(states, T(0.0, zero_p))
    elseif ncolors == 1
        one_p = Partials{1, Float64}((1.0,))
        zero_p = Partials{1, Float64}((0.0,))
        for j in 1:n
            states[j] = T(0.0, colors[j] == 1 ? one_p : zero_p)
        end
    elseif ncolors <= N
        for j in 1:n
            c = colors[j]
            states[j] = T(0.0, Partials(ntuple(i -> Float64(i == c), Val(N))))
        end
        push!(batches, _make_batch_table(G, colors, 0, N, false))
    else
        zero_p = Partials(ntuple(_ -> 0.0, Val(N)))
        fill!(states, T(0.0, zero_p))
        for offset in 0:N:(ncolors - 1)
            push!(batches, _make_batch_table(G, colors, offset, N, true))
        end
    end

    return ColoredFlux{F, N}(flux!, ncolors, states, rates, batches, Ref(false))
end

function prepare_jacobian(system::ReactionSystem)
    n, m = size(system.S)
    # A numerical or local trace at y0 can miss a zero substrate or inactive branch.
    pattern = jacobian_sparsity(system.flux!, zeros(m), system.y0, TracerSparsityDetector())
    G = SparseMatrixCSC{Float64, Int}(pattern)
    result = coloring(pattern, ColoringProblem(), GreedyColoringAlgorithm())
    colors = column_colors(result)
    ncolors = nnz(pattern) == 0 ? 0 : maximum(colors)
    width = ncolors <= SINGLE_BATCH_MAX_WIDTH ? max(ncolors, 1) : MAX_WIDTH
    work = _build_colored_flux(system.flux!, G, colors, ncolors, n, m, Val(width))
    return InPlaceFluxJacobian(G, work)
end

end # module
