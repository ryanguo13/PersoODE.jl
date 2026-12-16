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

function build_biochem_network(M = 100)
    n_per, r_per = 12, 16
    n, m = n_per * M, r_per * M
    I_s, J_s, V_s = Int[], Int[], Float64[]
    I_j, J_j = Int[], Int[]
    for blk in 0:(M-1)
        s0 = blk * n_per
        r0 = blk * r_per
        # Stoichiometry across 16 coupled reactions (reversible MM, bimolecular, Hill, feedback)
        append!(I_s, [s0+1, s0+2]);          append!(J_s, [r0+1, r0+1]);         append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+2, s0+3, s0+4]);    append!(J_s, [r0+2, r0+2, r0+2]);   append!(V_s, [-1.0, -1.0, 1.0])
        append!(I_s, [s0+4, s0+5, s0+6]);    append!(J_s, [r0+3, r0+3, r0+3]);   append!(V_s, [-1.0, 1.0, 1.0])
        append!(I_s, [s0+5, s0+7]);          append!(J_s, [r0+4, r0+4]);         append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+6, s0+7, s0+8]);    append!(J_s, [r0+5, r0+5, r0+5]);   append!(V_s, [-1.0, -1.0, 1.0])
        append!(I_s, [s0+8, s0+9]);          append!(J_s, [r0+6, r0+6]);         append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+9, s0+10, s0+11]);  append!(J_s, [r0+7, r0+7, r0+7]);   append!(V_s, [-1.0, -1.0, 1.0])
        append!(I_s, [s0+11, s0+12, s0+1]);  append!(J_s, [r0+8, r0+8, r0+8]);   append!(V_s, [-1.0, 1.0, 1.0])
        append!(I_s, [s0+12, s0+3]);         append!(J_s, [r0+9, r0+9]);         append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+1, s0+5, s0+10]);   append!(J_s, [r0+10, r0+10, r0+10]); append!(V_s, [-1.0, -1.0, 1.0])
        append!(I_s, [s0+2, s0+6]);          append!(J_s, [r0+11, r0+11]);       append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+3, s0+9]);          append!(J_s, [r0+12, r0+12]);       append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+4, s0+10]);         append!(J_s, [r0+13, r0+13]);       append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+7, s0+11]);         append!(J_s, [r0+14, r0+14]);       append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+8, s0+12]);         append!(J_s, [r0+15, r0+15]);       append!(V_s, [-1.0, 1.0])
        append!(I_s, [s0+1, s0+12]);         append!(J_s, [r0+16, r0+16]);       append!(V_s, [-1.0, 1.0])

        # Flux Jacobian sparsity (rates x species, including regulatory dependencies)
        for (rxn, deps) in (
            (1, (1, 2, 12)), (2, (2, 3)), (3, (4,)), (4, (5, 7)),
            (5, (6, 7)), (6, (8, 10)), (7, (9, 10, 11)), (8, (11,)),
            (9, (1, 12)), (10, (1, 5)), (11, (2, 6)), (12, (3, 9)),
            (13, (4, 10)), (14, (7, 11)), (15, (8, 12)), (16, 1:12),
        )
            for sp in deps
                push!(I_j, r0 + rxn)
                push!(J_j, s0 + sp)
            end
        end
    end
    S = sparse(I_s, J_s, V_s, n, m)
    G_hand = sparse(I_j, J_j, ones(length(I_j)), m, n)
    return S, G_hand
end

function biochem_flux!(v, y)
    M = length(v) ÷ 16
    @inbounds for blk in 0:(M-1)
        s0 = blk * 12
        r0 = blk * 16
        s1, s2, s3, s4 = y[s0+1], y[s0+2], y[s0+3], y[s0+4]
        s5, s6, s7, s8 = y[s0+5], y[s0+6], y[s0+7], y[s0+8]
        s9, s10, s11, s12 = y[s0+9], y[s0+10], y[s0+11], y[s0+12]

        v[r0+1] = (2.5 * s1 - 0.8 * s2) / (1.0 + s1 + 0.5 * s2 + 0.4 * s12)
        v[r0+2] = 1.4 * s2 * s3 / ((0.5 + s2) * (0.6 + s3))
        v[r0+3] = 1.8 * s4 / (0.3 + s4)
        v[r0+4] = (1.2 * s5 - 0.5 * s7) / (0.8 + s5 + s7)
        v[r0+5] = 0.9 * s6 * s7 / (0.4 + s6 * s7)
        a10 = s10^2
        v[r0+6] = 2.0 * s8 * a10 / ((0.5 + s8) * (0.3 + a10))
        v[r0+7] = 1.5 * s9 * s10 - 0.3 * s11
        v[r0+8] = 1.1 * s11 / (0.7 + s11)
        v[r0+9] = 0.7 * s12 / (0.5 + s12 + 0.2 * s1)
        v[r0+10] = 0.6 * s1 * s5 / (0.9 + s1 + s5)
        v[r0+11] = 0.4 * s2 / (0.5 + s2 + 0.3 * s6)
        v[r0+12] = 0.5 * s3 / (0.4 + s3 + 0.2 * s9)
        v[r0+13] = 0.8 * s4 / (0.6 + s4 + 0.1 * s10)
        v[r0+14] = 0.9 * s7 / (0.5 + s7 + 0.3 * s11)
        v[r0+15] = 1.0 * s8 / (0.7 + s8 + 0.2 * s12)
        v[r0+16] = 3.0 * s1 / (1.0 + s1 + 0.1 * (s2 + s3 + s4 + s5 + s6 + s7 + s8 + s9 + s10 + s11 + s12))
    end
end

function biochem_jac!(G, y)
    vals = nonzeros(G)
    M = length(y) ÷ 12
    @inbounds for blk in 0:(M-1)
        s0 = blk * 12
        k0 = blk * 42
        s1, s2, s3, s4 = y[s0+1], y[s0+2], y[s0+3], y[s0+4]
        s5, s6, s7, s8 = y[s0+5], y[s0+6], y[s0+7], y[s0+8]
        s9, s10, s11, s12 = y[s0+9], y[s0+10], y[s0+11], y[s0+12]

        d1 = 1.0 + s1 + 0.5 * s2 + 0.4 * s12
        n1 = 2.5 * s1 - 0.8 * s2
        inv_d1_2 = 1.0 / (d1 * d1)
        d2a = 0.5 + s2
        d2b = 0.6 + s3
        d3 = 0.3 + s4
        d4 = 0.8 + s5 + s7
        n4 = 1.2 * s5 - 0.5 * s7
        inv_d4_2 = 1.0 / (d4 * d4)
        d5 = 0.4 + s6 * s7
        inv_d5_2 = 1.0 / (d5 * d5)
        a10 = s10 * s10
        d6a = 0.5 + s8
        d6b = 0.3 + a10
        d9 = 0.5 + s12 + 0.2 * s1
        inv_d9_2 = 1.0 / (d9 * d9)
        d10 = 0.9 + s1 + s5
        inv_d10_2 = 1.0 / (d10 * d10)
        d11 = 0.5 + s2 + 0.3 * s6
        inv_d11_2 = 1.0 / (d11 * d11)
        d12 = 0.4 + s3 + 0.2 * s9
        inv_d12_2 = 1.0 / (d12 * d12)
        d13 = 0.6 + s4 + 0.1 * s10
        inv_d13_2 = 1.0 / (d13 * d13)
        d14 = 0.5 + s7 + 0.3 * s11
        inv_d14_2 = 1.0 / (d14 * d14)
        d15 = 0.7 + s8 + 0.2 * s12
        inv_d15_2 = 1.0 / (d15 * d15)
        d16 = 1.0 + s1 + 0.1 * (s2 + s3 + s4 + s5 + s6 + s7 + s8 + s9 + s10 + s11 + s12)
        inv_d16_2 = 1.0 / (d16 * d16)
        dv16_other = -0.3 * s1 * inv_d16_2

        vals[k0+1]  = (2.5 * d1 - n1) * inv_d1_2
        vals[k0+2]  = -0.14 * s12 * inv_d9_2
        vals[k0+3]  = 0.6 * s5 * (0.9 + s5) * inv_d10_2
        vals[k0+4]  = 3.0 * (d16 - s1) * inv_d16_2
        vals[k0+5]  = (-0.8 * d1 - 0.5 * n1) * inv_d1_2
        vals[k0+6]  = (0.7 * s3 / d2b) / (d2a * d2a)
        vals[k0+7]  = 0.4 * (0.5 + 0.3 * s6) * inv_d11_2
        vals[k0+8]  = dv16_other
        vals[k0+9]  = (0.84 * s2 / d2a) / (d2b * d2b)
        vals[k0+10] = 0.5 * (0.4 + 0.2 * s9) * inv_d12_2
        vals[k0+11] = dv16_other
        vals[k0+12] = 0.54 / (d3 * d3)
        vals[k0+13] = 0.8 * (0.6 + 0.1 * s10) * inv_d13_2
        vals[k0+14] = dv16_other
        vals[k0+15] = (1.2 * d4 - n4) * inv_d4_2
        vals[k0+16] = 0.6 * s1 * (0.9 + s1) * inv_d10_2
        vals[k0+17] = dv16_other
        vals[k0+18] = 0.36 * s7 * inv_d5_2
        vals[k0+19] = -0.12 * s2 * inv_d11_2
        vals[k0+20] = dv16_other
        vals[k0+21] = (-0.5 * d4 - n4) * inv_d4_2
        vals[k0+22] = 0.36 * s6 * inv_d5_2
        vals[k0+23] = 0.9 * (0.5 + 0.3 * s11) * inv_d14_2
        vals[k0+24] = dv16_other
        vals[k0+25] = (1.0 * a10 / d6b) / (d6a * d6a)
        vals[k0+26] = 1.0 * (0.7 + 0.2 * s12) * inv_d15_2
        vals[k0+27] = dv16_other
        vals[k0+28] = 1.5 * s10
        vals[k0+29] = -0.10 * s3 * inv_d12_2
        vals[k0+30] = dv16_other
        vals[k0+31] = (2.0 * s8 / d6a) * (0.6 * s10) / (d6b * d6b)
        vals[k0+32] = 1.5 * s9
        vals[k0+33] = -0.08 * s4 * inv_d13_2
        vals[k0+34] = dv16_other
        vals[k0+35] = -0.3
        vals[k0+36] = 0.77 / ((0.7 + s11)^2)
        vals[k0+37] = -0.27 * s7 * inv_d14_2
        vals[k0+38] = dv16_other
        vals[k0+39] = -0.4 * n1 * inv_d1_2
        vals[k0+40] = 0.7 * (0.5 + 0.2 * s1) * inv_d9_2
        vals[k0+41] = -0.2 * s8 * inv_d15_2
        vals[k0+42] = dv16_other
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

    S_net, G_net = build_biochem_network(100)
    y_net = collect(range(0.2, 1.5; length = size(S_net, 1)))
    solver_net = PERSOSolver(ReactionSystem(S_net, biochem_flux!, y_net), ones(size(S_net, 1)))
    print(biochem_flux!, " (", size(S_net, 1), " states, ", size(S_net, 2), " rxns)  ")
    compare(solver_net.system.flux_jac, InPlaceFluxJacobian(G_net, biochem_jac!), y_net)
end

run_benchmark()
