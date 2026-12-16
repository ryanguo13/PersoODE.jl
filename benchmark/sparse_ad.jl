# Run with the optional dependencies from docs/src/sparse_ad.md in the environment.
using PersoODE, ForwardDiff, SparseConnectivityTracer, SparseMatrixColorings
using SparseArrays, Printf

function hill!(v, y)
    @inbounds for i in eachindex(v)
        a = y[i]^1.7
        v[i] = a / (0.4 + a)
    end
end

function hill_jac!(G, y)
    @inbounds for i in eachindex(y)
        a = y[i]^0.7
        nonzeros(G)[i] = 0.68 * a / (0.4 + y[i] * a)^2
    end
end

function binding!(v, y)
    @inbounds for i in eachindex(v)
        v[i] = 4.0 * y[2i-1] * y[2i]
    end
end

function binding_jac!(G, y)
    @inbounds for j in 1:2:length(y)
        nonzeros(G)[j] = 4.0 * y[j+1]
        nonzeros(G)[j+1] = 4.0 * y[j]
    end
end

function sigmoid!(v, y)
    @inbounds for i in eachindex(v)
        v[i] = 1 / (1 + exp(2 - 5y[i]))
    end
end

function sigmoid_jac!(G, y)
    @inbounds for i in eachindex(y)
        a = exp(2 - 5y[i])
        nonzeros(G)[i] = 5a / (1 + a)^2
    end
end

function timed_batch(jac, y, repeats)
    start = time_ns()
    for _ in 1:repeats
        jac(y)
    end
    return (time_ns() - start) / repeats
end

function compare(ad, hand, y)
    @assert ad(y) ≈ hand(y)
    bytes = @allocated ad(y)
    @assert bytes == 0
    timed_batch(ad, y, 5)
    timed_batch(hand, y, 5)
    a, h = Float64[], Float64[]
    for _ in 1:11
        push!(a, timed_batch(ad, y, 300))
        push!(h, timed_batch(hand, y, 300))
    end
    ad_ns, hand_ns = sort!(a)[6], sort!(h)[6]
    @printf("%d colors, %d B, AD %.2f µs, analytic %.2f µs, ratio %.2fx\n",
            ad.update!.ncolors, bytes, ad_ns / 1000, hand_ns / 1000, ad_ns / hand_ns)
end

function run_benchmark(n = 3000)
    y = collect(range(0.1, 2.0; length = n))
    for (flux!, update!, cols) in (
        (sigmoid!, sigmoid_jac!, 1:n),
        (hill!, hill_jac!, 1:n),
        (binding!, binding_jac!, cld.(1:n, 2)),
    )
        S = sparse(1:n, cols, -ones(n))
        solver = PERSOSolver(ReactionSystem(S, flux!, y), ones(n))
        print(flux!, " (", n, " states)  ")
        compare(solver.system.flux_jac, InPlaceFluxJacobian(sparse(S'), update!), y)
    end
end

run_benchmark()
