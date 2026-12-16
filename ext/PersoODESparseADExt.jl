module PersoODESparseADExt

using PersoODE: ReactionSystem, InPlaceFluxJacobian
using SparseArrays: SparseMatrixCSC, nnz, nonzeros, nzrange, rowvals
using ForwardDiff: Dual, partials
using SparseConnectivityTracer: TracerSparsityDetector, jacobian_sparsity
using SparseMatrixColorings: ColoringProblem, GreedyColoringAlgorithm, coloring, column_colors

# Bound the size of each dual number even when a rate depends on many species.
const MAX_WIDTH = 8
struct FluxTag end

struct ColoredFlux{F, N}
    flux!::F
    colors::Vector{Int}
    nzcolors::Vector{Int}
    ncolors::Int
    states::Vector{Dual{FluxTag, Float64, N}}
    rates::Vector{Dual{FluxTag, Float64, N}}
end

function (work::ColoredFlux{F, N})(G, y) where {F, N}
    Base.require_one_based_indexing(y)
    length(y) == length(work.states) || throw(DimensionMismatch("wrong state length"))
    rows, values = rowvals(G), nonzeros(G)
    for offset in 0:N:(work.ncolors - 1)
        @inbounds for j in eachindex(work.states)
            lane = N == 1 ? 1 : work.colors[j] - offset
            seed = ntuple(i -> Float64(i == lane), Val(N))
            work.states[j] = Dual{FluxTag}(Float64(y[j]), seed)
        end
        work.flux!(work.rates, work.states)
        # Columns of the same color never share a structural nonzero row.
        if N < MAX_WIDTH || work.ncolors == N
            @inbounds for k in eachindex(values)
                lane = N == 1 ? 1 : work.nzcolors[k]
                values[k] = partials(work.rates[rows[k]], lane)
            end
        else
            # For multiple batches, skip whole columns outside the active batch.
            @inbounds for j in eachindex(work.colors)
                lane = work.colors[j] - offset
                1 <= lane <= N || continue
                for k in nzrange(G, j)
                    values[k] = partials(work.rates[rows[k]], lane)
                end
            end
        end
    end
    return G
end

function prepare_jacobian(system::ReactionSystem)
    n, m = size(system.S)
    # A numerical or local trace at y0 can miss a zero substrate or inactive branch.
    pattern = jacobian_sparsity(system.flux!, zeros(m), system.y0, TracerSparsityDetector())
    G = SparseMatrixCSC{Float64, Int}(pattern)
    result = coloring(pattern, ColoringProblem(), GreedyColoringAlgorithm())
    colors = column_colors(result)
    ncolors = nnz(pattern) == 0 ? 0 : maximum(colors)
    nzcolors = Int[]
    if 1 < ncolors <= MAX_WIDTH
        sizehint!(nzcolors, nnz(G))
        for j in eachindex(colors), _ in nzrange(G, j)
            push!(nzcolors, colors[j])
        end
    end
    T = Dual{FluxTag, Float64, clamp(ncolors, 1, MAX_WIDTH)}
    work = ColoredFlux(system.flux!, colors, nzcolors, ncolors, Vector{T}(undef, n), Vector{T}(undef, m))
    return InPlaceFluxJacobian(G, work)
end

end # module
