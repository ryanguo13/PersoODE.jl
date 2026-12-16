using Test
using Aqua
using LinearAlgebra
using SparseArrays
using Random
using PersoODE
using PersoODE: PERSOTableau,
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
                factor_schur

# ---------------------------------------------------------------------------
# Shared test helpers (self-contained, no external dependencies)
# ---------------------------------------------------------------------------

function _rk4_integrate(S::SparseMatrixCSC{Float64, Int}, flux!, y0::Vector{Float64}, t0::Float64, t1::Float64, n_steps::Int)
    h = (t1 - t0) / n_steps
    y = copy(y0)
    n_rxns = size(S, 2)
    v = Vector{Float64}(undef, n_rxns)
    k1 = similar(y)
    k2 = similar(y)
    k3 = similar(y)
    k4 = similar(y)
    yt = similar(y)
    for _ in 1:n_steps
        flux!(v, y); mul!(k1, S, v)
        @. yt = y + 0.5 * h * k1
        flux!(v, yt); mul!(k2, S, v)
        @. yt = y + 0.5 * h * k2
        flux!(v, yt); mul!(k3, S, v)
        @. yt = y + h * k3
        flux!(v, yt); mul!(k4, S, v)
        @. y = y + (h / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
    end
    return y
end

function _b0b_stiff_system(; kon::Float64 = 4e4, koff::Float64 = 2e4, kcat::Float64 = 0.7, y0::Vector{Float64} = [0.2, 1.3, 0.0, 0.1])
    S = sparse([-1.0 1.0 1.0; -1.0 1.0 0.0; 1.0 -1.0 -1.0; 0.0 0.0 1.0])
    flux!(v, y) = begin
        v[1] = kon * y[1] * y[2]
        v[2] = koff * y[3]
        v[3] = kcat * y[3]
        return v
    end
    grad(y) = sparse([
        kon * y[2]  kon * y[1]  0.0   0.0;
        0.0         0.0         koff  0.0;
        0.0         0.0         kcat  0.0
    ])
    deps = sparse(Bool[1 1 0 0; 0 0 1 0; 0 0 1 0])
    pools = [1.0 0.0 1.0 0.0; 0.0 1.0 1.0 1.0]
    sys = ReactionSystem(S, flux!, y0, [[1, 2], [3]]; dependencies = deps, flux_jac = grad)
    return sys, pools
end

function _robertson_system(y0::Vector{Float64} = [1.0, 0.0, 0.0])
    S = sparse([-1.0 1.0 0.0; 1.0 -1.0 -1.0; 0.0 0.0 1.0])
    flux!(v, y) = begin
        v[1] = 0.04 * y[1]
        v[2] = 1e4 * y[2] * y[3]
        v[3] = 3e7 * (y[2]^2)
        return v
    end
    grad(y) = sparse([
        0.04  0.0         0.0;
        0.0   1e4 * y[3]  1e4 * y[2];
        0.0   6e7 * y[2]  0.0
    ])
    deps = sparse(Bool[1 0 0; 0 1 1; 0 1 0])
    return ReactionSystem(S, flux!, y0, [[1], [2], [3]]; dependencies = deps, flux_jac = grad)
end

function _species_diagonal_patankar_step(S::AbstractMatrix{Float64}, flux!, y::Vector{Float64}, h::Float64, n_rxns::Int)
    v = Vector{Float64}(undef, n_rxns)
    flux!(v, y)
    S_pos = max.(S, 0.0)
    S_neg = max.(-S, 0.0)
    v_pos = max.(v, 0.0)
    v_neg = max.(-v, 0.0)
    prod = S_pos * v_pos .+ S_neg * v_neg
    dest = S_neg * v_pos .+ S_pos * v_neg
    y_safe = max.(y, 1e-30)
    return (y .+ h .* prod) ./ (1.0 .+ h .* dest ./ y_safe)
end

function _synthetic_multi_pool_network(; n_pools::Int = 40)
    offsets = Int[]
    sizes = Int[]
    cur = 1
    half = n_pools ÷ 2
    for k in 1:n_pools
        sz = k <= half ? 7 : 8
        push!(offsets, cur)
        push!(sizes, sz)
        cur += sz
    end
    n_states = cur - 1

    S_rows = Int[]
    S_cols = Int[]
    S_vals = Float64[]
    fast_rxns = Int[]
    slow_rxns = Int[]
    rxn_kind = Int[]
    rxn_s1 = Int[]
    rxn_s2 = Int[]
    rxn_rate = Float64[]
    pool_rows = Int[]
    pool_cols = Int[]
    pool_vals = Float64[]
    y0 = zeros(Float64, n_states)

    rxn_idx = 0
    for k in 1:n_pools
        off = offsets[k]
        sz = sizes[k]
        E = off
        ES = off + 1
        y0[E] = 0.2 + 0.01 * (k % 5)
        y0[ES] = 0.05
        for m in 1:(sz - 2)
            y0[off + 1 + m] = 1.0 + 0.1 * m
        end
        push!(pool_rows, k); push!(pool_cols, E);  push!(pool_vals, 1.0)
        push!(pool_rows, k); push!(pool_cols, ES); push!(pool_vals, 1.0)

        M1 = off + 2
        M2 = off + 3

        # Fast reversible binding: E + M1 <-> ES
        rxn_idx += 1
        push!(S_rows, E);  push!(S_cols, rxn_idx); push!(S_vals, -1.0)
        push!(S_rows, M1); push!(S_cols, rxn_idx); push!(S_vals, -1.0)
        push!(S_rows, ES); push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(fast_rxns, rxn_idx)
        push!(rxn_kind, 1); push!(rxn_s1, E); push!(rxn_s2, M1); push!(rxn_rate, 5e4)

        rxn_idx += 1
        push!(S_rows, ES); push!(S_cols, rxn_idx); push!(S_vals, -1.0)
        push!(S_rows, E);  push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(S_rows, M1); push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(fast_rxns, rxn_idx)
        push!(rxn_kind, 2); push!(rxn_s1, ES); push!(rxn_s2, 0); push!(rxn_rate, 2e4)

        # Slow catalysis: ES -> E + M2
        rxn_idx += 1
        push!(S_rows, ES); push!(S_cols, rxn_idx); push!(S_vals, -1.0)
        push!(S_rows, E);  push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(S_rows, M2); push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(slow_rxns, rxn_idx)
        push!(rxn_kind, 2); push!(rxn_s1, ES); push!(rxn_s2, 0); push!(rxn_rate, 1.0)

        # Slow metabolite chain & recycle
        n_m = sz - 2
        for m in 2:(n_m - 1)
            sa = off + 1 + m
            sb = off + 2 + m
            rxn_idx += 1
            push!(S_rows, sa); push!(S_cols, rxn_idx); push!(S_vals, -1.0)
            push!(S_rows, sb); push!(S_cols, rxn_idx); push!(S_vals,  1.0)
            push!(slow_rxns, rxn_idx)
            push!(rxn_kind, 2); push!(rxn_s1, sa); push!(rxn_s2, 0); push!(rxn_rate, 0.5)
        end
        s_last = off + sz - 1
        rxn_idx += 1
        push!(S_rows, s_last); push!(S_cols, rxn_idx); push!(S_vals, -1.0)
        push!(S_rows, M1);     push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(slow_rxns, rxn_idx)
        push!(rxn_kind, 2); push!(rxn_s1, s_last); push!(rxn_s2, 0); push!(rxn_rate, 0.3)
    end

    # Slow cross-module metabolite coupling (leaves all enzyme pools exact)
    for k in 1:(n_pools - 1)
        m2a = offsets[k] + 3
        m2b = offsets[k + 1] + 3
        rxn_idx += 1
        push!(S_rows, m2a); push!(S_cols, rxn_idx); push!(S_vals, -1.0)
        push!(S_rows, m2b); push!(S_cols, rxn_idx); push!(S_vals,  1.0)
        push!(slow_rxns, rxn_idx)
        push!(rxn_kind, 2); push!(rxn_s1, m2a); push!(rxn_s2, 0); push!(rxn_rate, 0.1)
    end

    n_rxns = rxn_idx
    S = sparse(S_rows, S_cols, S_vals, n_states, n_rxns)
    pools = sparse(pool_rows, pool_cols, pool_vals, n_pools, n_states)

    dep_r = Int[]
    dep_c = Int[]
    dep_v = Bool[]
    for r in 1:n_rxns
        push!(dep_r, r); push!(dep_c, rxn_s1[r]); push!(dep_v, true)
        if rxn_kind[r] == 1
            push!(dep_r, r); push!(dep_c, rxn_s2[r]); push!(dep_v, true)
        end
    end
    deps = sparse(dep_r, dep_c, dep_v, n_rxns, n_states)

    flux!(v, y) = begin
        @inbounds for r in 1:n_rxns
            if rxn_kind[r] == 1
                v[r] = rxn_rate[r] * y[rxn_s1[r]] * y[rxn_s2[r]]
            else
                v[r] = rxn_rate[r] * y[rxn_s1[r]]
            end
        end
        return v
    end

    grad(y) = begin
        gr = Int[]; gc = Int[]; gv = Float64[]
        sizehint!(gr, 2 * n_rxns); sizehint!(gc, 2 * n_rxns); sizehint!(gv, 2 * n_rxns)
        for r in 1:n_rxns
            if rxn_kind[r] == 1
                push!(gr, r); push!(gc, rxn_s1[r]); push!(gv, rxn_rate[r] * y[rxn_s2[r]])
                push!(gr, r); push!(gc, rxn_s2[r]); push!(gv, rxn_rate[r] * y[rxn_s1[r]])
            else
                push!(gr, r); push!(gc, rxn_s1[r]); push!(gv, rxn_rate[r])
            end
        end
        return sparse(gr, gc, gv, n_rxns, n_states)
    end

    sys_an = ReactionSystem(S, flux!, y0, [fast_rxns, slow_rxns]; dependencies = deps, flux_jac = grad)
    sys_cs = ReactionSystem(S, flux!, y0, [fast_rxns, slow_rxns]; dependencies = deps, flux_jac = nothing)
    return sys_an, sys_cs, pools
end

_synthetic_300_state_40_pool_network() = _synthetic_multi_pool_network(; n_pools = 40)

function _measure_step_stage_pullback_alloc(solver, y, w0, h, part, fac, G_F, lu_h, st)
    PersoODE._step_stage_pullback!(solver, y, w0, h, part, fac, G_F, lu_h, st)
    return @allocated PersoODE._step_stage_pullback!(solver, y, w0, h, part, fac, G_F, lu_h, st)
end

# ---------------------------------------------------------------------------
# Test Suite
# ---------------------------------------------------------------------------

@testset "PersoODE.jl Verification & Structural Proof-Match" begin
    include("core_reuse.jl")
    include("events.jl")

    @testset "0. Aqua.jl Package Quality Assurance" begin
        Aqua.test_all(PersoODE)
        @test parentmodule(solve) !== PersoODE
        @test nameof(parentmodule(solve)) === :CommonSolve
        @test parentmodule(solve!) !== PersoODE
        @test nameof(parentmodule(solve!)) === :CommonSolve
    end

    @testset "1. Rational Positivity Kernel & Cancellation-Safe Addition" begin
        for p in (2, 3)
            for u in (0.0, 1e-6, 0.5, 1.0, 10.0, 1e6, 1e20, 1e100)
                s = sigma_rational(u, p)
                @test s > 0.0
                @test s <= 1.0
                if u > 0.0
                    @test u * s <= 1.0
                end
                if u <= 1.0
                    @test abs(s - 1.0) <= u^p + 1e-15
                end
            end
        end
        @test sigma_rational(0.0, 2) == 1.0
        @test sigma_rational(0.0, 3) == 1.0

        # rational_positivity_scale edge cases
        @test rational_positivity_scale([1.0, 2.0], [0.5, 0.1], 2) == (1.0, 0.0, true)
        @test rational_positivity_scale([0.0, 1.0], [-0.1, 0.0], 2) == (0.0, Inf, false)

        # Cancellation-safe addition at extreme tau = 1e18 (and 1e150 for p=2)
        for p in (2, 3)
            tau = 1e18
            y = [1.0, 2.0, 3.0]
            dy = [-tau, -0.5 * tau * 2.0, 1.0]
            alp, t, ok = rational_positivity_scale(y, dy, p)
            @test ok
            @test t == tau
            @test y[1] + alp * dy[1] <= 0.0  # confirm naive float64 addition cancels to <= 0
            dest = similar(y)
            cancellation_safe_add!(dest, y, dy, alp, t, p)
            @test all(dest .> 0.0)
            @test dest[3] ≈ 3.0 + alp

            # Indexed overload for block_budget
            dest_idx = copy(y)
            cancellation_safe_add!(dest_idx, y, dy, [1, 2], alp, t, p)
            @test dest_idx[1:2] == dest[1:2]
            @test dest_idx[3] == y[3]
        end

        # tau = 1e150 stays strictly positive for p = 2
        let tau = 1e150
            y = [1.0, 2.0]
            dy = [-tau, -0.5 * tau * 2.0]
            alp, t, ok = rational_positivity_scale(y, dy, 2)
            @test ok
            @test y[1] + alp * dy[1] <= 0.0
            dest = similar(y)
            cancellation_safe_add!(dest, y, dy, alp, t, 2)
            @test all(dest .> 0.0)
        end

        # Exact subnormal boundary: p = 2 at tau = 1e160 (~1e-320) and p = 3 at tau = 1e107 (~1e-321)
        # stay strictly positive as IEEE 754 Float64 subnormals; p = 3 at tau = 1e160 (~1e-480) underflows to 0.0.
        for (p, tau, expect_dom_pos) in ((2, 1e160, true), (3, 1e107, true), (3, 1e160, false))
            y = [1.0, 1.0]
            dy = [-tau, -prevfloat(tau)]
            alp, t, ok = rational_positivity_scale(y, dy, p)
            @test ok
            dest = similar(y)
            cancellation_safe_add!(dest, y, dy, alp, t, p)
            @test dest[2] > 0.0
            if expect_dom_pos
                @test dest[1] > 0.0
            else
                @test dest[1] == 0.0
            end
        end
    end

    @testset "2. Tableau Order Conditions & Nonlinear Coupled Fast-Slow Order" begin
        for var in (:W2, :W2_Cayley, :W2SA, :W3)
            tab = make_perso_tableau(var)
            s = tab.stages
            e = ones(Float64, s)
            A = tab.A
            G = tab.G
            B = A + G
            b = tab.b
            b_hat = tab.b_hat
            a = A * e
            g = G * e
            T = tab.gamma * inv(G)
            d1 = b - (transpose(T) \ tab.m_d2)

            # W2 order conditions
            @test abs(dot(b, e) - 1.0) < 1e-14
            @test abs(dot(b, a) - 0.5) < 1e-14
            @test abs(dot(b, g)) < 1e-14
            @test abs(dot(b, B * e) - 0.5) < 1e-14

            # d1 conditions
            @test abs(dot(d1, e) - 1.0) < 1e-14
            @test abs(dot(d1, g)) < 1e-14

            # L-stability R(inf) == 0
            @test abs(1.0 - dot(b, B \ e)) < 1e-14

            if var === :W3
                # All 8 classical W3 order conditions
                @test abs(dot(b, a .^ 2) - 1.0 / 3.0) < 1e-14
                @test abs(dot(b, A * a) - 1.0 / 6.0) < 1e-14
                @test abs(dot(b, G * a)) < 1e-14
                @test abs(dot(b, A * g)) < 1e-14
                @test abs(dot(b, G * g)) < 1e-14

                # Additional W3 d1 conditions
                @test abs(dot(d1, a)) < 1e-14
                @test abs(dot(d1, B \ e) - 1.0) < 1e-14

                # Embedded W2 conditions
                @test abs(dot(b_hat, e) - 1.0) < 1e-14
                @test abs(dot(b_hat, a) - 0.5) < 1e-14
                @test abs(dot(b_hat, g)) < 1e-14
            end
        end

        # 2-state nonlinear coupled fast-slow ODE order verification
        S = sparse([-1.0 1.0 0.0 0.0; 1.0 -1.0 -1.0 1.0])
        flux!(v, y) = begin
            x, z = y[1], y[2]
            v[1] = 2.0 * x * (1.0 + 0.5 * z)
            v[2] = 1.3 * z * z
            v[3] = 0.8 * z / (0.3 + z)
            v[4] = 0.2 * (1.0 + 0.3 * x)
            return v
        end
        grad(y) = begin
            x, z = y[1], y[2]
            return sparse([
                2.0 * (1.0 + 0.5 * z)  1.0 * x;
                0.0                    2.6 * z;
                0.0                    0.24 / ((0.3 + z)^2);
                0.06                   0.0
            ])
        end
        y0 = [1.2, 0.7]
        deps = sparse(Bool[1 1; 0 1; 0 1; 1 0])
        sys = ReactionSystem(S, flux!, y0, [[1, 2], [3, 4]]; dependencies = deps, flux_jac = grad)
        ref = _rk4_integrate(S, flux!, y0, 0.0, 0.5, 4096)

        for (var, expected_order) in ((:W2, 2.0), (:W2_Cayley, 2.0), (:W2SA, 2.0), (:W3, 3.0))
            errs_g = Float64[]
            errs_u = Float64[]
            for n_steps in (16, 32, 64, 128)
                sg = PERSOSolver(sys, ones(2), PERSOConfig(variant = var, positivity_kernel = :auto); fixed_groups = [1])
                su = PERSOSolver(sys, ones(2), PERSOConfig(variant = var, positivity_kernel = :none); fixed_groups = [1])
                sol_g = integrate_fixed(sg, y0, 0.0, 0.5, n_steps; fixed_groups = [1])
                sol_u = integrate_fixed(su, y0, 0.0, 0.5, n_steps; fixed_groups = [1])
                @test sol_g.stats.clipping_count == 0
                @test sol_g.stats.projection_count == 0
                push!(errs_g, norm(sol_g.u[:, end] - ref))
                push!(errs_u, norm(sol_u.u[:, end] - ref))
            end
            slopes_g = log2.(errs_g[1:end - 1] ./ errs_g[2:end])
            slopes_u = log2.(errs_u[1:end - 1] ./ errs_u[2:end])
            @test slopes_g[end] > expected_order - 0.1
            @test abs(slopes_g[end] - slopes_u[end]) < 0.05
        end

        # W3 with sigma2 degrades to order ~2
        errs_s2 = Float64[]
        for n_steps in (16, 32, 64, 128)
            ss2 = PERSOSolver(sys, ones(2), PERSOConfig(variant = :W3, positivity_kernel = :sigma2); fixed_groups = [1])
            sol_s2 = integrate_fixed(ss2, y0, 0.0, 0.5, n_steps; fixed_groups = [1])
            push!(errs_s2, norm(sol_s2.u[:, end] - ref))
        end
        slopes_s2 = log2.(errs_s2[1:end - 1] ./ errs_s2[2:end])
        @test slopes_s2[end] < 2.2
    end

    @testset "3. block_budget Decoupled Pathway Guard" begin
        S = sparse([-1.0 0.0; 1.0 0.0; 0.0 -1.0; 0.0 1.0])
        flux!(v, y) = (v[1] = 200.0 * y[1]; v[2] = 0.5 * y[3]; return v)
        grad(y) = sparse([200.0 0.0 0.0 0.0; 0.0 0.0 0.5 0.0])
        y0 = [1.0, 0.1, 2.0, 1.0]
        deps = sparse(Bool[1 0 0 0; 0 0 1 0])
        sys = ReactionSystem(S, flux!, y0, [[1], [2]]; dependencies = deps, flux_jac = grad)

        s_glob = PERSOSolver(sys, ones(4), PERSOConfig(variant = :W2, positivity_kernel = :sigma2); fixed_groups = Int[])
        s_blk = PERSOSolver(sys, ones(4), PERSOConfig(variant = :W2, positivity_kernel = :block_budget); fixed_groups = Int[])
        y_glob, _ = step_fixed(s_glob, y0, 0.25)
        y_blk, _ = step_fixed(s_blk, y0, 0.25)

        @test all(y_glob .> 0.0)
        @test all(y_blk .> 0.0)
        exact_p2 = y0[3] * exp(-0.5 * 0.25)
        @test abs(y_blk[3] - exact_p2) < 0.01
        @test abs(y_glob[3] - exact_p2) > 0.15
    end

    @testset "4. StructuralBlockSchur & 10% Linear-Solver Noise Multi-Pool Immunity" begin
        # 4a. StructuralBlockSchur exactness (:dense and :sparse, n_M==0, n_E==0, star, oversized peeling)
        adj_blk = sparse(Bool[
            1 1 0 0 0 0;
            1 1 0 0 0 0;
            0 0 1 1 0 0;
            0 0 1 1 0 0;
            0 0 0 0 1 1;
            0 0 0 0 1 1
        ])
        J_blk = sparse([
            -2.0  1.0  0.0  0.0  0.0  0.0;
             0.5 -3.0  0.0  0.0  0.0  0.0;
             0.0  0.0 -1.5  0.3  0.0  0.0;
             0.0  0.0  0.7 -2.5  0.0  0.0;
             0.0  0.0  0.0  0.0 -4.0  1.2;
             0.0  0.0  0.0  0.0  0.8 -1.0
        ])
        rhs_blk = [1.0, -2.0, 0.5, 3.0, -1.5, 2.5]
        ref_blk = (I - 0.35 * Matrix(J_blk)) \ rhs_blk
        for sm in (:dense, :sparse)
            bs = StructuralBlockSchur(adj_blk; max_blk = 4, schur_mode = sm, hub_deg = 4)
            desc = build_desc(bs, 1:6)
            @test desc.n_M == 0 && desc.n_E == 6
            fac = factor_schur(bs, J_blk, 0.35; desc = desc)
            dx = solve(fac, rhs_blk)
            @test maximum(abs.(dx .- ref_blk)) < 1e-12
        end

        adj_star = spzeros(Bool, 10, 10)
        J_star = sparse(diagm(-2.0 * ones(10)))
        for j in 2:10
            adj_star[1, j] = true
            adj_star[j, 1] = true
            J_star[1, j] = 0.3
            J_star[j, 1] = 0.2
        end
        rhs_star = collect(1.0:10.0)
        ref_star = (I - 0.2 * Matrix(J_star)) \ rhs_star
        for sm in (:dense, :sparse)
            bs_nE0 = StructuralBlockSchur(adj_star; max_blk = 1, schur_mode = sm, hub_deg = 0)
            desc_nE0 = build_desc(bs_nE0, 1:10)
            @test desc_nE0.n_E == 0 && desc_nE0.n_M == 10
            fac_nE0 = factor_schur(bs_nE0, J_star, 0.2; desc = desc_nE0)
            @test maximum(abs.(solve(fac_nE0, rhs_star) .- ref_star)) < 1e-12

            bs_star = StructuralBlockSchur(adj_star; max_blk = 4, schur_mode = sm, hub_deg = 3)
            desc_star = build_desc(bs_star, 1:10)
            @test desc_star.n_M == 1 && desc_star.n_E == 9
            fac_star = factor_schur(bs_star, J_star, 0.2; desc = desc_star)
            @test maximum(abs.(solve(fac_star, rhs_star) .- ref_star)) < 1e-12
        end

        adj_path = spzeros(Bool, 20, 20)
        for i in 1:19
            adj_path[i, i + 1] = true
            adj_path[i + 1, i] = true
        end
        J_path = sparse(Tridiagonal(fill(0.2, 19), fill(-3.0, 20), fill(0.3, 19)))
        rhs_path = sin.(1.0:20.0)
        ref_path = (I - 0.4 * Matrix(J_path)) \ rhs_path
        for sm in (:dense, :sparse)
            bs_path = StructuralBlockSchur(adj_path; max_blk = 4, schur_mode = sm, hub_deg = 12)
            @test bs_path.max_block_size <= 4
            desc_path = build_desc(bs_path, 1:20)
            fac_path = factor_schur(bs_path, J_path, 0.4; desc = desc_path)
            @test maximum(abs.(solve(fac_path, rhs_path) .- ref_path)) < 1e-12
        end

        # 4b. Dual-pool B0b 10% linear-solver noise immunity
        y_int = [0.15, 1.25, 0.05, 0.1]
        b0b_sys, b0b_pools = _b0b_stiff_system(y0 = y_int)
        rng = MersenneTwister(20261208)
        noisy_hook(z, _r, _f) = z .* (1.0 .+ 0.10 .* randn(rng, length(z))) .+ 0.05 * maximum(abs.(z)) .* randn(rng, length(z))

        last_solver = nothing
        for var in (:W2, :W2SA, :W3)
            sol_n = PERSOSolver(b0b_sys, ones(4), PERSOConfig(variant = var, positivity_kernel = :auto);
                fixed_groups = [1], pools = b0b_pools, linear_solver_hook = noisy_hook)
            res = integrate_fixed(sol_n, y_int, 0.0, 0.2, 10; fixed_groups = [1])
            pool_drift = maximum(abs.(b0b_pools * (res.u .- y_int)))
            @test pool_drift < 1e-14
            last_solver = sol_n
        end

        # Contrast: naive species-space update corrupts dual-pool invariants
        part = last_solver.part_cache[[1]]
        G_act, J_act = PersoODE._eval_active_grad(last_solver, part, y_int)
        fac = PersoODE._factor_active(last_solver, J_act, G_act, part, 0.05)
        w0 = zeros(3)
        b0b_sys.flux!(w0, y_int)
        r_act = part.S_act_all * (0.05 * w0)
        z_exact = zeros(length(part.f_active))
        ldiv!(z_exact, fac, r_act)
        z_tilde = noisy_hook(z_exact, r_act, part.f_active)
        dy_ss = zeros(4)
        dy_ss[part.f_active] .= z_tilde
        @test maximum(abs.(b0b_pools * dy_ss)) > 1e-2

        # 4c. Synthetic 300-state 40-pool sparse reversible enzyme network with 10% noise & schur_refine_steps=0
        sys300, _, pools300 = _synthetic_300_state_40_pool_network()
        pool_denom = maximum(abs.(pools300 * sys300.y0))
        for sm in (:dense, :sparse)
            rng300 = MersenneTwister(777)
            hook300(z, _r, _f) = z .* (1.0 .+ 0.10 .* randn(rng300, length(z)))
            sol300 = PERSOSolver(sys300, ones(300),
                PERSOConfig(variant = :W3, rtol = 1e-5, schur_mode = sm, schur_refine_steps = 0);
                pools = pools300, linear_solver_hook = hook300)
            y1, _ = step_fixed(sol300, sys300.y0, 1e-4)
            perso_err = maximum(abs.(pools300 * (y1 - sys300.y0))) / pool_denom
            @test perso_err < 1e-13

            part300 = first(values(sol300.part_cache))
            G_300, J_300 = PersoODE._eval_active_grad(sol300, part300, sys300.y0)
            fac300 = PersoODE._factor_active(sol300, J_300, G_300, part300, 1e-4)
            w0_300 = zeros(size(sys300.S, 2))
            sys300.flux!(w0_300, sys300.y0)
            r_300 = part300.S_act_all * (1e-4 * w0_300)
            z_300 = zeros(length(part300.f_active))
            solve!(z_300, fac300, r_300)
            z_300_noisy = hook300(z_300, r_300, part300.f_active)
            dy_300_ss = zeros(300)
            dy_300_ss[part300.f_active] .= z_300_noisy
            ss_err = maximum(abs.(pools300 * dy_300_ss)) / pool_denom
            @test ss_err > 1e-3
        end
    end

    @testset "5. Zero Driven Non-Equilibrium Steady-State Bias & Stiff B0a (ratio=1e6)" begin
        S_ex = sparse([-1.0 1.0 1.0 0.0; 1.0 -1.0 0.0 -1.0])
        flux_ex!(v, y) = begin
            v[1] = 80000.0 * y[1]
            v[2] = 99999.0 * y[2]
            v[3] = 1.0
            v[4] = 1.0 * y[2]
            return v
        end
        grad_ex(_y) = sparse([80000.0 0.0; 0.0 99999.0; 0.0 0.0; 0.0 1.0])
        y_star = [1.25, 1.0]
        deps_ex = sparse(Bool[1 0; 0 1; 0 0; 0 1])
        sys_ex = ReactionSystem(S_ex, flux_ex!, y_star, [[1, 2], [3, 4]]; dependencies = deps_ex, flux_jac = grad_ex)

        w_check = zeros(4)
        flux_ex!(w_check, y_star)
        @test norm(S_ex * w_check) == 0.0

        rng_ex = MersenneTwister(42)
        for var in (:W2, :W2_Cayley, :W2SA, :W3)
            sol_ex = PERSOSolver(sys_ex, ones(2), PERSOConfig(variant = var);
                fixed_groups = [1],
                linear_solver_hook = (z, _r, _f) -> z .* (1.0 .+ 0.10 .* randn(rng_ex, length(z))))
            for h in (0.01, 1.0, 50.0)
                y1, _ = step_fixed(sol_ex, y_star, h)
                @test maximum(abs.(y1 .- y_star)) < 1e-14
            end
        end

        # Contrast with Strang splitting at h = 0.5
        fast_flow(y, dur) = begin
            k_sum = 80000.0 + 99999.0
            y_eq_a = (99999.0 / k_sum) * (y[1] + y[2])
            y_a = y_eq_a + (y[1] - y_eq_a) * exp(-k_sum * dur)
            return [y_a, (y[1] + y[2]) - y_a]
        end
        slow_flow(y, dur) = [y[1] + dur, y[2] * exp(-dur)]
        y_strang = fast_flow(slow_flow(fast_flow(y_star, 0.25), 0.5), 0.25)
        @test maximum(abs.(y_strang .- y_star)) > 1e-2

        # Stiff B0a (ratio = 1e6) fast_equilibrium [0.36, 0.54, 0.1]
        ratio = 1e6
        S_b0a = sparse([-1.0 1.0 0.0 0.0; 1.0 -1.0 -1.0 1.0; 0.0 0.0 1.0 -1.0])
        G_b0a = sparse([3.0 * ratio 0.0 0.0; 0.0 2.0 * ratio 0.0; 0.0 0.4 0.0; 0.0 0.0 0.2])
        M_b0a = Matrix(S_b0a * G_b0a)
        b0a = ReactionSystem(S_b0a, (v, y) -> mul!(v, G_b0a, y), [1.0, 0.0, 0.0], [[1, 2], [3, 4]];
            dependencies = sparse(G_b0a .!= 0.0), flux_jac = _y -> G_b0a)
        y0_fe = [0.36, 0.54, 0.1]
        ref_fe = exp(M_b0a * 1.0) * y0_fe
        ref_net = 3.0 * ratio * ref_fe[1] - 2.0 * ratio * ref_fe[2]

        s_b0a = PERSOSolver(b0a, ones(3), PERSOConfig(variant = :W3); fixed_groups = [1])
        sol_b0a = integrate_fixed(s_b0a, y0_fe, 0.0, 1.0, 16; fixed_groups = [1])
        y_end = sol_b0a.u[:, end]
        net_end = 3.0 * ratio * y_end[1] - 2.0 * ratio * y_end[2]
        @test maximum(abs.(y_end .- ref_fe)) < 1e-6
        @test abs(net_end - ref_net) < 2e-4
    end

    @testset "6. Extreme Positivity & No-Go Stress (B0b & Robertson)" begin
        # 6a. B0b macro-steps
        b0b_sys, b0b_pools = _b0b_stiff_system()
        b0b_pos_y0 = [0.2, 1.3, 1e-18, 0.1]
        S_b0b_dense = Matrix(b0b_sys.S)

        for h in (0.1, 1.0, 10.0, 100.0)
            y_pat = _species_diagonal_patankar_step(S_b0b_dense, b0b_sys.flux!, b0b_sys.y0, h, 3)
            @test all(y_pat .> 0.0)
            @test maximum(abs.(b0b_pools * (y_pat - b0b_sys.y0))) > 1e-2

            if h >= 100.0
                sol_un = PERSOSolver(b0b_sys, ones(4), PERSOConfig(variant = :W2, positivity_kernel = :none); fixed_groups = [1])
                y_un, _ = step_fixed(sol_un, b0b_pos_y0, h)
                @test minimum(y_un) < 0.0
            end

            for var in (:W2, :W2_Cayley, :W2SA, :W3)
                sol_dyn = PERSOSolver(b0b_sys, ones(4), PERSOConfig(variant = var); pools = b0b_pools)
                y_dyn, _ = step_fixed(sol_dyn, b0b_sys.y0, h)
                @test all(y_dyn .> 0.0)
                @test maximum(abs.(b0b_pools * (y_dyn - b0b_sys.y0))) < 1e-11

                sol_fix = PERSOSolver(b0b_sys, ones(4), PERSOConfig(variant = var); fixed_groups = [1], pools = b0b_pools)
                y_fix, _ = step_fixed(sol_fix, b0b_pos_y0, h)
                @test all(y_fix .> 0.0)
                @test maximum(abs.(b0b_pools * (y_fix - b0b_pos_y0))) < 1e-11
            end
        end

        # 6b. Robertson macro-steps & adaptive [0, 1e4]
        rob_pos = _robertson_system([1.0, 1e-18, 1e-18])
        rob_scale = [1.0, 1e-4, 1.0]
        unthrottled = PERSOSolver(rob_pos, rob_scale, PERSOConfig(variant = :W2, positivity_kernel = :none); fixed_groups = [2, 3])
        y_neg, _ = step_fixed(unthrottled, rob_pos.y0, 1.0)
        @test minimum(y_neg) < -1e-2

        for var in (:W2, :W2SA, :W3)
            sol_rob = PERSOSolver(rob_pos, rob_scale, PERSOConfig(variant = var); fixed_groups = [2, 3])
            for h in (0.1, 1.0, 100.0)
                yr, _ = step_fixed(sol_rob, rob_pos.y0, h)
                @test all(yr .> 0.0)
                @test abs(sum(yr) - sum(rob_pos.y0)) < 1e-14
            end
        end

        rob_times = vcat([0.0], 10.0 .^ range(-5.0, 4.0; length = 25))
        ref_rob = integrate(
            PERSOSolver(
                _robertson_system([1.0, 1e-18, 1e-18]),
                rob_scale,
                PERSOConfig(variant = :W3, rtol = 1e-10);
                fixed_groups = [1, 2, 3],
                pools = ones(1, 3),
            ),
            rob_times,
        )

        for (var, y0_init, rtol_v) in ((:W2, [1.0, 0.0, 0.0], 1e-4), (:W2SA, [1.0, 0.0, 0.0], 1e-4), (:W3, [1.0, 1e-18, 1e-18], 1e-5))
            rs = _robertson_system(y0_init)
            sol_adap = integrate(PERSOSolver(rs, rob_scale, PERSOConfig(variant = var, rtol = rtol_v); pools = ones(1, 3)), rob_times)
            st = sol_adap.stats
            @test st.clipping_count == 0
            @test st.projection_count == 0
            @test st.controller_resets == 0
            @test st.min_output >= 0.0
            @test st.max_committed_pool_error < 1e-14
            @test maximum(abs.(sol_adap.u .- ref_rob.u) ./ rob_scale) < 2e-2
        end
    end

    @testset "7. Complex-Step Jacobian, Open-Ledger Quadrature & Zero-Allocation Hot Path" begin
        # 7a. Complex-step Jacobian fallback matches analytic flux_jac (dense n <= 64 and sparse n > 64)
        S2 = sparse([-1.0 1.0 0.0 0.0; 1.0 -1.0 -1.0 1.0])
        flux2!(v, y) = (v[1] = 2.0 * y[1] * (1.0 + 0.5 * y[2]); v[2] = 1.3 * y[2]^2; v[3] = 0.8 * y[2] / (0.3 + y[2]); v[4] = 0.2 * (1.0 + 0.3 * y[1]); return v)
        grad2(y) = sparse([2.0 * (1.0 + 0.5 * y[2]) 1.0 * y[1]; 0.0 2.6 * y[2]; 0.0 0.24 / ((0.3 + y[2])^2); 0.06 0.0])
        deps2 = sparse(Bool[1 1; 0 1; 0 1; 1 0])
        sys2_an = ReactionSystem(S2, flux2!, [1.2, 0.7], [[1, 2], [3, 4]]; dependencies = deps2, flux_jac = grad2)
        sys2_cs = ReactionSystem(S2, flux2!, [1.2, 0.7], [[1, 2], [3, 4]]; dependencies = deps2, flux_jac = nothing)
        t2 = collect(range(0.0, 0.5; length = 11))
        sol2_an = integrate(PERSOSolver(sys2_an, ones(2), PERSOConfig(variant = :W3, rtol = 1e-6)), t2)
        sol2_cs = integrate(PERSOSolver(sys2_cs, ones(2), PERSOConfig(variant = :W3, rtol = 1e-6)), t2)
        @test maximum(abs.(sol2_an.u .- sol2_cs.u)) < 1e-12

        sys300_an, sys300_cs, _ = _synthetic_300_state_40_pool_network()
        y300_an, _ = step_fixed(PERSOSolver(sys300_an, ones(300), PERSOConfig(variant = :W3)), sys300_an.y0, 1e-4)
        y300_cs, _ = step_fixed(PERSOSolver(sys300_cs, ones(300), PERSOConfig(variant = :W3)), sys300_cs.y0, 1e-4)
        @test maximum(abs.(y300_an .- y300_cs)) < 1e-12

        # 7b. Open-ledger Gauss-Legendre quadrature (ledger_weights)
        S_open = sparse([1.0 -1.0 1.0 0.0; 0.0 1.0 -1.0 -1.0])
        flux_open!(v, y) = (v[1] = 1.0; v[2] = 50.0 * y[1]; v[3] = 30.0 * y[2]; v[4] = 0.7 * y[2]; return v)
        grad_open(_y) = sparse([0.0 0.0; 50.0 0.0; 0.0 30.0; 0.0 0.7])
        sys_open = ReactionSystem(S_open, flux_open!, [0.5, 0.2], [[2, 3], [1, 4]];
            dependencies = sparse(Bool[0 0; 1 0; 0 1; 0 1]), flux_jac = grad_open)
        sol_open = integrate(
            PERSOSolver(sys_open, ones(2), PERSOConfig(variant = :W3, rtol = 1e-6); ledger_weights = [1.0, 1.0]),
            collect(range(0.0, 2.0; length = 21)),
        )
        @test abs(sol_open.stats.ledger_increment) > 0.1
        @test abs(sol_open.stats.ledger_residual) < 1e-4
        @test sol_open.stats.ledger_quadrature_difference < 1e-12

        # 7c. Zero-allocation hot path: PersoODE._step_stage_pullback! allocates 0 bytes after warmup
        b0b_int, _ = _b0b_stiff_system(y0 = [0.2, 1.3, 0.05, 0.1])
        sol_d = PERSOSolver(b0b_int, ones(4), PERSOConfig(variant = :W3))
        y_d = copy(b0b_int.y0)
        _, G_d = PersoODE.evaluate!(sol_d.ws.kap, sol_d.screen, y_d; need_kappa = true)
        PersoODE._select_partition!(sol_d.ws.fg, sol_d, sol_d.ws.kap, 1e-3, Int[])
        part_d, _ = PersoODE._build_partition!(sol_d, sol_d.ws.fg)
        st_d = PERSOStats(:W3, 3, 1e-4, :auto, 3, :dense, 0.0, 0.05)
        PersoODE._eval_flux!(sol_d.ws.w0, sol_d, y_d, st_d)
        G_F_d, J_F_d = PersoODE._eval_active_grad(sol_d, part_d, y_d, G_d)
        fac_d = PersoODE._factor_active(sol_d, J_F_d, G_F_d, part_d, 1e-3)
        alloc_d = _measure_step_stage_pullback_alloc(sol_d, y_d, sol_d.ws.w0, 1e-3, part_d, fac_d, G_F_d, 1e-3, st_d)
        @test alloc_d == 0

        for sm in (:dense, :sparse)
            sol_s = PERSOSolver(sys300_an, ones(300), PERSOConfig(variant = :W3, schur_mode = sm, schur_refine_steps = 0))
            y_s = copy(sys300_an.y0)
            _, G_s = PersoODE.evaluate!(sol_s.ws.kap, sol_s.screen, y_s; need_kappa = true)
            PersoODE._select_partition!(sol_s.ws.fg, sol_s, sol_s.ws.kap, 1e-4, Int[])
            part_s, _ = PersoODE._build_partition!(sol_s, sol_s.ws.fg)
            st_s = PERSOStats(:W3, 3, 1e-4, :auto, 3, sm, 0.0, 0.05)
            PersoODE._eval_flux!(sol_s.ws.w0, sol_s, y_s, st_s)
            G_F_s, J_F_s = PersoODE._eval_active_grad(sol_s, part_s, y_s, G_s)
            fac_s = PersoODE._factor_active(sol_s, J_F_s, G_F_s, part_s, 1e-4)
            alloc_s = _measure_step_stage_pullback_alloc(sol_s, y_s, sol_s.ws.w0, 1e-4, part_s, fac_s, G_F_s, 1e-4, st_s)
            @test alloc_s == 0
        end

        # 7d. Tiny trace scales should still yield a usable automatic initial step.
        S_tiny = sparse([-1.0 1.0; 1.0 -1.0])
        flux_tiny!(v, y) = (v[1] = 1e11 * y[1]; v[2] = 1e-5; return v)
        grad_tiny(_y) = sparse([1e11 0.0; 0.0 0.0])
        sys_tiny = ReactionSystem(S_tiny, flux_tiny!, [0.0, 1.0], [[1], [2]];
            dependencies = sparse(Bool[1 0; 0 0]), flux_jac = grad_tiny)
        scale_tiny = [1e-17, 1.0]
        sol_tiny = solve(
            PERSOSolver(sys_tiny, scale_tiny, PERSOConfig(variant = :W2SA, rtol = 1e-4)),
            [0.0, 1.0],
        )
        @test sol_tiny.stats.status == :success
        @test sol_tiny.stats.accepted_steps > 0
        @test sol_tiny.stats.clipping_count == 0
        @test sol_tiny.stats.projection_count == 0
        @test all(sol_tiny.u .>= 0.0)
    end

    @testset "Adaptive integration at Float64 time boundaries" begin
        # A constant source gives a measurable change even over a femtosecond.
        source!(v, y) = (v[1] = 1e15; return v)
        sys = ReactionSystem(ones(1, 1), source!, [1.0], [[1]])
        solver = PERSOSolver(sys, ones(1))
        times = [0.0, 2.5e-16, 5e-16, 1e-15]
        sol = solve(solver, times)
        @test sol.stats.status == :success
        @test sol.stats.accepted_steps > 0
        @test sol.u[1, :] ≈ 1.0 .+ 1e15 .* times

        # Even one representable interval at a nonzero start must be integrated.
        adjacent = solve(solver, [1.0, nextfloat(1.0)])
        @test adjacent.stats.accepted_steps == 1
        @test adjacent.u[1, end] ≈ 1.0 + 1e15 * eps(1.0)

        # Subtraction followed by addition can lose the endpoint across zero.
        crossing = PERSOConfig(initial_step = 1e-15, max_steps = 1)
        across = solve(PERSOSolver(sys, ones(1), crossing), [-1e-15, 1e-32])
        @test across.stats.accepted_steps == 1
        @test across.u[1, end] ≈ 2.0

        # A step smaller than the local time resolution cannot advance the clock.
        stalled = PERSOConfig(initial_step = eps(1.0) / 4)
        @test_throws PERSOError solve(PERSOSolver(sys, ones(1), stalled), [1.0, 2.0])

        # Exhausting the budget must never pad the remaining columns with stale values.
        limited = PERSOConfig(max_step = 1e-13, max_steps = 1)
        err = try
            solve(PERSOSolver(sys, ones(1), limited), [0.0, 5e-13, 1e-12])
        catch e
            e
        end
        @test err isa PERSOError
        if err isa PERSOError
            @test err.stats.status == :failed
            @test err.stats.accepted_steps == 1
            @test occursin("did not reach t_end", err.stats.failure_reason)
        end
    end

    @testset "8. Large-Scale Sparse Network Verification (600 states, 80 pools)" begin
        sys600, _, pools600 = _synthetic_multi_pool_network(; n_pools = 80)
        @test size(sys600.S, 1) == 600
        @test size(pools600, 1) == 80

        # 8a. Sparse vs dense Schur exactness and hot-path 0 B allocation
        sol_d = PERSOSolver(sys600, ones(600), PERSOConfig(variant = :W3, schur_mode = :dense, schur_refine_steps = 0); pools = pools600)
        sol_s = PERSOSolver(sys600, ones(600), PERSOConfig(variant = :W3, schur_mode = :sparse, schur_refine_steps = 0); pools = pools600)

        y600 = copy(sys600.y0)
        _, G_s = PersoODE.evaluate!(sol_s.ws.kap, sol_s.screen, y600; need_kappa = true)
        part_s, _ = PersoODE._build_partition!(sol_s, [1, 2])
        @test part_s.desc !== nothing
        @test part_s.desc.n_E > 0
        @test part_s.desc.n_M > 0

        G_F_s, J_F_s = PersoODE._eval_active_grad(sol_s, part_s, y600, G_s)
        fac_s = PersoODE._factor_active(sol_s, J_F_s, G_F_s, part_s, 1e-4)
        @test fac_s.W_E === nothing
        @test fac_s.W_E_sparse !== nothing

        _, G_d = PersoODE.evaluate!(sol_d.ws.kap, sol_d.screen, y600; need_kappa = true)
        part_d, _ = PersoODE._build_partition!(sol_d, [1, 2])
        G_F_d, J_F_d = PersoODE._eval_active_grad(sol_d, part_d, y600, G_d)
        fac_d = PersoODE._factor_active(sol_d, J_F_d, G_F_d, part_d, 1e-4)

        rhs_600 = sin.(collect(1.0:length(part_s.f_active)))
        dx_s = PersoODE.solve(fac_s, rhs_600)
        dx_d = PersoODE.solve(fac_d, rhs_600)
        @test maximum(abs.(dx_s .- dx_d)) < 1e-11

        st_d = PERSOStats(:W3, 3, 1e-4, :auto, 3, :dense, 0.0, 0.05)
        st_s = PERSOStats(:W3, 3, 1e-4, :auto, 3, :sparse, 0.0, 0.05)
        PersoODE._eval_flux!(sol_d.ws.w0, sol_d, y600, st_d)
        PersoODE._eval_flux!(sol_s.ws.w0, sol_s, y600, st_s)
        @test _measure_step_stage_pullback_alloc(sol_d, y600, sol_d.ws.w0, 1e-4, part_d, fac_d, G_F_d, 1e-4, st_d) == 0
        @test _measure_step_stage_pullback_alloc(sol_s, y600, sol_s.ws.w0, 1e-4, part_s, fac_s, G_F_s, 1e-4, st_s) == 0

        # 8b. 10% linear-solver noise immunity across all 80 enzyme pools in :sparse mode
        rng600 = MersenneTwister(2026)
        hook600 = (z, _r, _f) -> z .* (1.0 .+ 0.10 .* randn(rng600, length(z)))
        sol_noisy = PERSOSolver(
            sys600, ones(600),
            PERSOConfig(variant = :W3, schur_mode = :sparse, schur_refine_steps = 0);
            pools = pools600, linear_solver_hook = hook600,
        )
        y_n, _ = step_fixed(sol_noisy, sys600.y0, 1e-3)
        pool_denom = maximum(abs, pools600 * sys600.y0)
        @test maximum(abs, pools600 * (y_n .- sys600.y0)) / pool_denom < 1e-13

        # 8c. Full adaptive W2SA and W3 (:sparse) integration positivity and pool conservation
        t_grid = [0.0, 1e-4, 1e-2, 0.1, 0.5]
        sol_w2sa = solve(
            PERSOSolver(sys600, ones(600), PERSOConfig(variant = :W2SA, rtol = 1e-4, schur_mode = :sparse); pools = pools600),
            t_grid,
        )
        sol_w3 = solve(
            PERSOSolver(sys600, ones(600), PERSOConfig(variant = :W3, rtol = 1e-4, schur_mode = :sparse); pools = pools600),
            t_grid,
        )
        for s in (sol_w2sa, sol_w3)
            @test s.stats.status == :success
            @test s.stats.min_output > 0.0
            @test s.stats.clipping_count == 0
            @test s.stats.projection_count == 0
            @test s.stats.max_committed_pool_error < 1e-13
        end
        @test maximum(abs.(sol_w2sa.u .- sol_w3.u)) < 1e-3
    end

    @testset "9. Zero-Init :W3 Single-Step :W2SA Fallback" begin
        rob_scale = [1.0, 1e-4, 1.0]
        rob_times = vcat([0.0], 10.0 .^ range(-5.0, 4.0; length = 25))
        sys0 = _robertson_system([1.0, 0.0, 0.0])

        sol_w3 = solve(
            PERSOSolver(sys0, rob_scale, PERSOConfig(variant = :W3, rtol = 1e-5); pools = [1.0 1.0 1.0]),
            rob_times,
        )
        sol_w2 = solve(
            PERSOSolver(sys0, rob_scale, PERSOConfig(variant = :W2, rtol = 1e-5); pools = [1.0 1.0 1.0]),
            rob_times,
        )

        @test sol_w3.stats.status == :success
        @test sol_w3.stats.fallback_count >= 1
        @test sol_w3.stats.clipping_count == 0 && sol_w3.stats.projection_count == 0
        @test minimum(sol_w3.u) >= 0.0
        @test sol_w3.stats.max_committed_pool_error <= 1e-14
        @test maximum(abs.(sol_w3.u .- sol_w2.u) ./ rob_scale) < 2e-5
        @test isapprox(sol_w3.u, sol_w2.u; rtol = 1e-5, atol = 1e-6)

        # Strictly positive initial state takes no fallback and keeps 0 B hot-path stepping
        sys_pos = _robertson_system([1.0, 1e-18, 1e-18])
        solver_pos = PERSOSolver(sys_pos, rob_scale, PERSOConfig(variant = :W3, rtol = 1e-5); pools = [1.0 1.0 1.0])
        sol_pos = solve(solver_pos, rob_times)
        @test sol_pos.stats.status == :success
        @test sol_pos.stats.fallback_count == 0
        @test sol_pos.stats.clipping_count == 0 && sol_pos.stats.projection_count == 0
        @test minimum(sol_pos.u) >= 0.0
        @test sol_pos.stats.max_committed_pool_error <= 1e-14

        y_alloc = copy(sys_pos.y0)
        _, G_alloc = PersoODE.evaluate!(solver_pos.ws.kap, solver_pos.screen, y_alloc; need_kappa = true)
        PersoODE._select_partition!(solver_pos.ws.fg, solver_pos, solver_pos.ws.kap, 1e-3, Int[])
        part_alloc, _ = PersoODE._build_partition!(solver_pos, solver_pos.ws.fg)
        st_alloc = PERSOStats(:W3, 3, 1e-5, :auto, 3, :dense, 0.0, 1e-18)
        PersoODE._eval_flux!(solver_pos.ws.w0, solver_pos, y_alloc, st_alloc)
        G_F_alloc, J_F_alloc = PersoODE._eval_active_grad(solver_pos, part_alloc, y_alloc, G_alloc)
        fac_alloc = PersoODE._factor_active(solver_pos, J_F_alloc, G_F_alloc, part_alloc, 1e-3)
        @test _measure_step_stage_pullback_alloc(
            solver_pos, y_alloc, solver_pos.ws.w0, 1e-3, part_alloc, fac_alloc, G_F_alloc, 1e-3, st_alloc,
        ) == 0
    end

    @testset "10. Positivity, Config, Validation & Error Edge Cases" begin
        # Positivity kernel edge cases
        @test sigma_rational(0.5, 1) ≈ 1.0 / 1.5
        @test rational_positivity_scale([0.0, 1.0], [-0.5, 0.1], [1, 2], 2) == (0.0, Inf, false)
        @test PersoODE._positivity_inv_denom(1.0, 0) == 1.0
        @test PersoODE._positivity_inv_denom(0.5, 2) ≈ 1.0 / (1.0 + 0.5 + 0.25)
        let d1 = [0.0], d2 = [0.0]
            cancellation_safe_add!(d1, [1.0], [-1.0], 1.0, 1.0, 2)
            @test d1[1] > 0.0
            cancellation_safe_add!(d2, [1.0], [-1.0], [1], 1.0, 1.0, 2)
            @test d2[1] == d1[1]
        end

        # Coupled bipartite stoichiometric components & :sigma3 kernel
        S_coup = sparse([-1.0 0.0 0.0; 1.0 -1.0 0.0; 0.0 1.0 0.0; 0.0 0.0 -1.0; 0.0 0.0 1.0])
        comps = build_stoichiometric_components(S_coup)
        @test comps == [([1, 2, 3], [1, 2]), ([4, 5], [3])]
        sys_coup = ReactionSystem(S_coup, (v, y) -> (v[1] = 50.0 * y[1]; v[2] = 0.5 * y[2]; v[3] = 0.2 * y[4]; v),
            [1.0, 0.5, 0.1, 2.0, 0.5], [[1], [2], [3]])
        y_cb, _ = step_fixed(PERSOSolver(sys_coup, ones(5), PERSOConfig(variant = :W2, positivity_kernel = :block_budget)), sys_coup.y0, 0.1)
        @test all(y_cb .> 0.0)
        y_s3, _ = step_fixed(PERSOSolver(sys_coup, ones(5), PERSOConfig(variant = :W2, positivity_kernel = :sigma3)), sys_coup.y0, 0.1)
        @test all(y_s3 .> 0.0)

        # Types, showerror, variant & config validation
        @test sprint(showerror, PERSOError("bad state")) == "PERSOError: bad state"
        @test make_perso_tableau("W2-Cayley").variant === :W2_Cayley
        @test PERSOConfig(variant = "W2-Cayley").variant === :W2_Cayley
        @test_throws ArgumentError make_perso_tableau(:InvalidVariant)
        @test_throws ArgumentError PERSOConfig(variant = :InvalidVariant)
        @test_throws ArgumentError PERSOConfig(schur_mode = :invalid_mode)
        @test_throws ArgumentError PERSOConfig(leave = 0.5, enter = 0.2)
        @test_throws ArgumentError PERSOConfig(positivity_kernel = :bad)
        @test_throws ArgumentError PERSOConfig(dense_output = :bad)
        @test_throws ArgumentError PERSOConfig(rtol = 0.0)
        @test_throws ArgumentError PERSOConfig(initial_step = -1.0)
        @test_throws ArgumentError PERSOConfig(max_step = Inf)

        b0b_sys, _ = _b0b_stiff_system()
        @test_throws ArgumentError PERSOSolver(b0b_sys, [1.0, 1.0])
        @test_throws ArgumentError PERSOSolver(b0b_sys, [1.0, 0.0, 1.0, 1.0])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); pools = ones(1, 3))
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); pools = [NaN 0.0 0.0 0.0])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); ledger_weights = [1.0, 1.0])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); ledger_weights = [1.0, NaN, 1.0, 1.0])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); fixed_groups = [1 2])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); fixed_groups = [1.5])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); fixed_groups = [99])
        @test_throws ArgumentError PERSOSolver(b0b_sys, ones(4); fixed_groups = [1, 1])
    end

    @testset "11. StructuralBlockSchur Separator Pools, Sorting, Singular & Refinement" begin
        # Separator with pools: species in 0 pools, 2 pools, oversized pool, cross-pool edges in both degree directions
        adj_p = spzeros(Bool, 10, 10)
        # Pool 1: {1, 2} (deg(1)=1, deg(2)=2); Pool 2: {3, 4} (deg(3)=2, deg(4)=1)
        # Pool 3: {5, 6, 7, 8} oversized (> max_blk=3); 9 in 0 pools; 10 in 2 pools
        for (u, v) in ((1, 2), (2, 3), (3, 4), (5, 6), (6, 7), (7, 8), (1, 10))
            adj_p[u, v] = true; adj_p[v, u] = true
        end
        # Also make deg(1) < deg(3) cross edge (1, 3) and deg(2) >= deg(4) cross edge (2, 4)
        adj_p[1, 3] = true; adj_p[3, 1] = true
        adj_p[2, 4] = true; adj_p[4, 2] = true
        pools_dense = zeros(4, 10)
        pools_dense[1, 1] = 1.0; pools_dense[1, 2] = 1.0
        pools_dense[2, 3] = 1.0; pools_dense[2, 4] = 1.0
        pools_dense[3, 5:8] .= 1.0
        pools_dense[4, 10] = 1.0; pools_dense[1, 10] = 1.0

        sep_p = build_structural_separator(adj_p; pools = pools_dense, max_blk = 3, use_pools = true)
        @test sep_p.used_pools
        @test 9 in sep_p.M_global
        @test 10 in sep_p.M_global
        @test all(in(sep_p.M_global), 5:8)
        @test_throws DimensionMismatch build_structural_separator(adj_p; pools = ones(2, 5), use_pools = true)

        # Non-monotonic inv_perm (hub at vertex 3, out-of-order blocks) triggering _sort_me_col! and !has_diag
        adj_s = spzeros(Bool, 8, 8)
        for v in (1, 2, 4, 5, 6, 7, 8)
            adj_s[3, v] = true; adj_s[v, 3] = true
        end
        # Connect {1, 2} (size 2) and {4, 5, 6} (size 3); {7}, {8} size 1
        adj_s[1, 2] = true; adj_s[2, 1] = true
        adj_s[4, 5] = true; adj_s[5, 4] = true; adj_s[5, 6] = true; adj_s[6, 5] = true
        # Also add second hub at vertex 6 by lowering hub_deg? No, connect 6 to 1,2,7,8? Keep 3 as single hub + 6 with zero diag
        # Make vertex 6 also a hub by connecting 6 to 7,8,1,2 and hub_deg=3, so M = [3, 6] with inv_perm[6] < inv_perm[3] if sorted, wait M is in vertex order, so perm=[3,6,...]!
        # Wait: {4,5} size 2, {1,2} size 2 -> block of 8,7 (size 1) has smaller s than {1,2} (size 2), so inv_perm[7] < inv_perm[1]!
        # And in M, if we make 2 hubs (3 and 6) and leave 6 with zero diagonal:
        adj_s[6, 1] = true; adj_s[1, 6] = true
        adj_s[6, 2] = true; adj_s[2, 6] = true
        adj_s[6, 7] = true; adj_s[7, 6] = true
        adj_s[6, 8] = true; adj_s[8, 6] = true

        J_s = spzeros(Float64, 8, 8)
        for i in 1:8
            if i != 6
                J_s[i, i] = -2.0
            end
        end
        # Entries in E and M across non-monotonic row indices
        J_s[1, 3] = 0.2; J_s[7, 3] = 0.1; J_s[3, 7] = 0.15; J_s[6, 7] = 0.12
        J_s[3, 1] = 0.1; J_s[6, 1] = 0.2; J_s[1, 2] = 0.3; J_s[2, 1] = 0.25
        J_s[4, 5] = 0.2; J_s[5, 4] = 0.1; J_s[3, 6] = 0.25; J_s[6, 3] = 0.15
        rhs_s = collect(1.0:8.0)
        ref_s = (I - 0.3 * Matrix(J_s)) \ rhs_s

        for sm in (:dense, :sparse)
            bs = StructuralBlockSchur(Matrix(adj_s); max_blk = 3, schur_mode = sm, hub_deg = 3, refine_tol = 1e-15, max_refine_steps = 3)
            d1 = build_desc(bs, 1:8)
            d2 = build_desc(bs, 1:8)
            @test d1 === d2  # cache hit
            fac_default = factor_schur(bs, J_s, 0.3)
            @test maximum(abs.(solve(fac_default, rhs_s) .- ref_s)) < 1e-12

            # Empty active_states
            fac_empty = factor_schur(bs, spzeros(0, 0), 0.3; active_states = Int[])
            @test solve(fac_empty, Float64[]) == Float64[]
        end

        # Cross-block Jacobian violation (both n_M > 0 and n_M == 0)
        bs_m = StructuralBlockSchur(adj_s; max_blk = 3, hub_deg = 3)
        J_cross = copy(J_s); J_cross[1, 7] = 0.5
        @test_throws PERSOError factor_schur(bs_m, J_cross, 0.3)
        bs_noM = StructuralBlockSchur(spdiagm(0 => fill(true, 4)); max_blk = 2, hub_deg = 10)
        J_cross2 = sparse([-1.0 0.5 0.0 0.0; 0.0 -1.0 0.0 0.0; 0.0 0.0 -1.0 0.0; 0.0 0.0 0.0 -1.0])
        @test_throws PERSOError factor_schur(bs_noM, J_cross2, 0.3)

        # Singular / nonfinite factorization & solve guards
        for sm in (:dense, :sparse)
            bs_bad = StructuralBlockSchur(adj_s; max_blk = 3, schur_mode = sm, hub_deg = 3)
            J_1x1_zero = copy(J_s); J_1x1_zero[7, 7] = 2.0  # 1 - 0.5 * 2 = 0
            @test_throws LinearAlgebra.SingularException factor_schur(bs_bad, J_1x1_zero, 0.5)
            J_2x2_sing = copy(J_s); J_2x2_sing[1, 1] = 2.0; J_2x2_sing[1, 2] = 0.0; J_2x2_sing[2, 1] = 0.0; J_2x2_sing[2, 2] = 2.0
            @test_throws LinearAlgebra.SingularException factor_schur(bs_bad, J_2x2_sing, 0.5)
            J_2x2_nan = copy(J_s); J_2x2_nan[1, 1] = NaN
            @test_throws LinearAlgebra.SingularException factor_schur(bs_bad, J_2x2_nan, 0.5)
            J_mm_sing = copy(J_s); J_mm_sing[3, 3] = 2.0; J_mm_sing[3, 6] = 0.0; J_mm_sing[6, 3] = 0.0; J_mm_sing[6, 6] = 0.0
            J_mm_sing[1, 3] = 0.0; J_mm_sing[7, 3] = 0.0; J_mm_sing[3, 7] = 0.0; J_mm_sing[3, 1] = 0.0
            @test_throws LinearAlgebra.SingularException factor_schur(bs_bad, J_mm_sing, 0.5)
            J_mm_nan = copy(J_s); J_mm_nan[3, 3] = NaN
            @test_throws LinearAlgebra.SingularException factor_schur(bs_bad, J_mm_nan, 0.5)
        end

        # Iterative refinement loop (ill-conditioned E-block so initial residual > refine_tol * rhs_norm)
        bs_ref = StructuralBlockSchur(adj_s; max_blk = 3, schur_mode = :dense, hub_deg = 3, refine_tol = 1e-14, max_refine_steps = 4)
        J_ill = copy(J_s)
        # (I - J_E) on {1, 2} = [1.0 1.0; 1.0 1.0 + 1e-8] -> condition ~ 4e8
        J_ill[1, 1] = 0.0; J_ill[1, 2] = -1.0; J_ill[2, 1] = -1.0; J_ill[2, 2] = -1e-8
        J_ill[3, 1] = 1e3; J_ill[1, 3] = 1e3
        fac_ill = factor_schur(bs_ref, J_ill, 1.0)
        dx_ill = solve(fac_ill, rhs_s)
        @test maximum(abs.((I - Matrix(J_ill)) * dx_ill .- rhs_s)) / maximum(abs, rhs_s) < 1e-9

        # Large (> 64) solve with schur_use_pools=true, schur_refine_steps=2, W2SA default rtol=nothing
        sys_pool_big, _, pools_big = _synthetic_multi_pool_network(; n_pools = 10)
        sol_pb = solve(
            PERSOSolver(sys_pool_big, ones(size(sys_pool_big.S, 1)),
                PERSOConfig(variant = :W2SA, schur_use_pools = true, schur_refine_steps = 2);
                pools = pools_big),
            [0.0, 0.01],
        )
        @test sol_pb.stats.status == :success
        @test sol_pb.stats.max_committed_pool_error < 1e-13
    end

    @testset "12. Solver Fixed, Adaptive, Dense Output & Failure Branches" begin
        b0b_sys, b0b_pools = _b0b_stiff_system(y0 = [0.2, 1.3, 0.05, 0.1])

        # step_fixed with explicit part, nonfinite_initial_flux, and failed stage pullback
        s_b0b = PERSOSolver(b0b_sys, ones(4), PERSOConfig(variant = :W2, dense_output = :linear); fixed_groups = [1])
        part_exp, _ = PersoODE._build_partition!(s_b0b, [1])
        y_p, info_p = step_fixed(s_b0b, b0b_sys.y0, 1e-3; part = part_exp)
        @test all(y_p .> 0.0) && info_p.dy2 === nothing

        s_nonfin = PERSOSolver(ReactionSystem(b0b_sys.S, (v, y) -> (v .= NaN; v), b0b_sys.y0, b0b_sys.groups; flux_jac = b0b_sys.flux_jac), ones(4))
        @test_throws PERSOError step_fixed(s_nonfin, b0b_sys.y0, 1e-3)
        @test_throws PERSOError integrate_fixed(s_nonfin, b0b_sys.y0, 0.0, 1e-2, 2)
        @test_throws PERSOError solve(s_nonfin, [0.0, 1e-2])

        # integrate_fixed non-split full step (fixed_groups = [1, 2]) and failed pullback
        sol_full_fix = integrate_fixed(s_b0b, b0b_sys.y0, 0.0, 1e-3, 2; fixed_groups = [1, 2])
        @test sol_full_fix.stats.full_accepted_steps == 2
        s_zero_fail = PERSOSolver(ReactionSystem(reshape([-1.0], 1, 1), (v, y) -> (v[1] = 1.0; v), [0.0]; flux_jac = _y -> spzeros(1, 1)), ones(1))
        @test_throws PERSOError step_fixed(s_zero_fail, [0.0], 1.0)
        @test_throws PERSOError integrate_fixed(s_zero_fail, [0.0], 0.0, 1.0, 1)

        # Non-PERSOError thrown by flux is wrapped into PERSOError with failed stats in integrate and integrate_fixed
        s_boom = PERSOSolver(ReactionSystem(b0b_sys.S, (v, y) -> error("boom"), b0b_sys.y0, b0b_sys.groups; flux_jac = b0b_sys.flux_jac), ones(4))
        @test_throws PERSOError integrate_fixed(s_boom, b0b_sys.y0, 0.0, 1e-2, 2)
        @test_throws PERSOError solve(s_boom, [0.0, 1e-2])

        # Negative / nonfinite initial state in solve/integrate
        @test_throws PERSOError solve(s_b0b, [0.0, 1.0]; y0 = [-1.0, 1.0, 0.1, 0.1])
        @test_throws PERSOError solve(s_b0b, [0.0, 1.0]; y0 = [NaN, 1.0, 0.1, 0.1])

        # dense_output = :linear and :none dense output, plus _dense_state! !ok_b guard
        sol_lin = solve(PERSOSolver(b0b_sys, ones(4), PERSOConfig(dense_output = :linear)), [0.0, 0.005, 0.01])
        @test sol_lin.stats.status == :success
        sol_none = solve(PERSOSolver(b0b_sys, ones(4), PERSOConfig(positivity_kernel = :none, rtol = 1e-4)), [0.0, 0.005, 0.01])
        @test sol_none.stats.status == :success
        dest_d = zeros(2)
        PersoODE._dense_state!(dest_d, zeros(2), zeros(2), :stage, 2, [0.0, 1.0], [0.0, 1.0], 1.0, [1.0, 0.0], 0.5)
        @test dest_d == [0.0, 1.0]

        # record_attempts=true + negative_endpoint rejection (:none kernel) + recovery
        sol_rec = solve(
            PERSOSolver(_robertson_system([1.0, 1e-6, 1e-6]), [1.0, 1e-4, 1.0],
                PERSOConfig(variant = :W2, positivity_kernel = :none, initial_step = 10.0, rtol = 1e-4, record_attempts = true);
                fixed_groups = [2, 3]),
            [0.0, 1.0],
        )
        @test sol_rec.stats.status == :success
        @test any(a -> a["status"] == "rejected", sol_rec.stats.attempts)
        @test any(a -> a["status"] == "accepted", sol_rec.stats.attempts)

        # DomainError on flux triggers negative_or_nonfinite_endpoint_flux -> halves step and recovers, or hits max_rejections
        dom_calls = Ref(0)
        dom_flux!(v, y) = begin
            dom_calls[] += 1
            dom_calls[] == 3 && throw(DomainError(y[1], "transient"))
            v[1] = 2.0 * y[1]
            return v
        end
        sys_dom = ReactionSystem(reshape([-1.0, 1.0], 2, 1), dom_flux!, [1.0, 0.0]; flux_jac = _y -> sparse([-2.0 0.0]))
        s_dom = PERSOSolver(sys_dom, ones(2), PERSOConfig(initial_step = 0.05, max_rejections = 20, rtol = 1e-3))
        sol_dom = solve(s_dom, [0.0, 0.05])
        @test sol_dom.stats.negative_trial_failures >= 1

        sys_dom_fail = ReactionSystem(reshape([-1.0, 1.0], 2, 1),
            (v, y) -> (y[1] < 0.99 && throw(DomainError(y[1], "too low")); v[1] = 2.0 * y[1]; v),
            [1.0, 0.0]; flux_jac = _y -> sparse([-2.0 0.0]))
        @test_throws PERSOError solve(PERSOSolver(sys_dom_fail, ones(2), PERSOConfig(initial_step = 0.2, max_rejections = 1)), [0.0, 0.2])

        # Timeout check
        @test_throws PERSOError solve(PERSOSolver(b0b_sys, ones(4), PERSOConfig(timeout = 1e-12)), [0.0, 1.0])

        # _select_partition! slow_thresh fallback & adaptive slow_guard full promotion
        fg_out = Int[]
        PersoODE._select_partition!(fg_out, s_b0b, [1.0, 1.0], 0.1, Int[]; fixed_override = nothing)
        @test fg_out == [1]

        S_sg = sparse([-1.0 0.0; 1.0 -1.0; 0.0 1.0])
        sys_sg = ReactionSystem(S_sg, (v, y) -> (v[1] = 1.0 * y[1]; v[2] = 0.8 * y[2]; v), [1.0, 1.0, 0.0], [[1], [2]];
            flux_jac = _y -> sparse([1.0 0.0 0.0; 0.0 0.8 0.0]))
        sol_sg = solve(PERSOSolver(sys_sg, ones(3), PERSOConfig(initial_step = 0.7, enter = 10.0, slow_guard = 0.5, rtol = 1.0)), [0.0, 0.7])
        @test sol_sg.stats.full_accepted_steps >= 1

        # Dense _factor_active SingularException guards & integrate singular_linear_factor
        s_nan_j = PERSOSolver(ReactionSystem(b0b_sys.S, b0b_sys.flux!, b0b_sys.y0, b0b_sys.groups;
            flux_jac = _y -> sparse(fill(NaN, 3, 4))), ones(4); fixed_groups = [1])
        part_nj, _ = PersoODE._build_partition!(s_nan_j, [1])
        G_nj, J_nj = PersoODE._eval_active_grad(s_nan_j, part_nj, b0b_sys.y0)
        @test_throws LinearAlgebra.SingularException PersoODE._factor_active(s_nan_j, J_nj, G_nj, part_nj, 0.1)

        gam2 = 1.0 - sqrt(2.0) / 2.0
        S_sing = sparse([1.0 0.0; 0.0 1.0])
        sys_sing = ReactionSystem(S_sing, (v, y) -> (v[1] = y[1]; v[2] = y[2]; v), [1.0, 1.0], [[1], [2]];
            flux_jac = _y -> sparse([1.0 / gam2 0.0; 0.0 1.0 / gam2]))
        sol_sing_rec = solve(PERSOSolver(sys_sing, ones(2), PERSOConfig(variant = :W2, initial_step = 1.0, max_rejections = 5, rtol = 1.0); fixed_groups = [1, 2]), [0.0, 1.0])
        @test sol_sing_rec.stats.rejected_steps >= 1
        @test_throws PERSOError solve(PERSOSolver(sys_sing, ones(2), PERSOConfig(variant = :W2, initial_step = 1.0, max_rejections = 1); fixed_groups = [1, 2]), [0.0, 1.0])

        # Sparse >64 system with empty fixed_groups = Int[] hitting n_act == 0 branch in _eval_active_grad
        sys_sp_empty, _, _ = _synthetic_multi_pool_network(; n_pools = 10)
        s_sp_e = PERSOSolver(sys_sp_empty, ones(size(sys_sp_empty.S, 1)); fixed_groups = Int[])
        part_se, _ = PersoODE._build_partition!(s_sp_e, Int[])
        G_se, J_se = PersoODE._eval_active_grad(s_sp_e, part_se, sys_sp_empty.y0)
        @test size(G_se) == (0, 0) && size(J_se) == (0, 0)
    end
end
