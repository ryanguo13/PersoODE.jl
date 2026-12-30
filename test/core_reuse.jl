function _screen_bytes(kap, screen, y)
    PersoODE.evaluate!(kap, screen, y; need_kappa = true)
    return @allocated PersoODE.evaluate!(kap, screen, y; need_kappa = true)
end

@testset "Automatic reaction groups and invariant defaults" begin
    S = [-1 1 -1 0 0 2; 1 -1 1 0 0 -2]
    y = [0.7, 0.3]
    groups = [[1, 2, 3], [4], [5], [6]]
    @test auto_groups(S) == groups
    @test auto_groups(sparse(S); merge_reversible=false) == [[1, 3], [2], [4], [5], [6]]
    @test ReactionSystem(S, copyto!, y).groups == [[i] for i in 1:6]
    sys = ReactionSystem(S, copyto!, y; groups=:auto, pools=ones(1, 2))
    @test sys.groups == groups
    @test ReactionSystem(; S, flux! = copyto!, y0=y, groups=:auto).groups == groups
    @test PERSOSolver(sys, ones(2)).pools == ones(1, 2)
    @test PERSOSolver(sys, ones(2), PERSOConfig(); pools=nothing).pools === nothing
    @test_throws ArgumentError ReactionSystem(S, copyto!, y; groups=:other)
    @test_throws ArgumentError ReactionSystem(S, copyto!, y; pools=ones(1, 3))
    @test_throws ArgumentError ReactionSystem(; S, y0=y)
    @test_throws ArgumentError ReactionSystem(; S, flux=y -> y, flux! = copyto!, y0=y)

    sys_oop = ReactionSystem(; S = reshape([-1., 1.], 2, 1), flux = y -> [2.0 * y[1]], y0 = [1.0, 0.5])
    sol_oop = solve(PERSOSolver(sys_oop, ones(2), PERSOConfig(rtol = 1e-6)), [0.0, 0.5])
    @test sol_oop.u[1, end] ≈ exp(-1.0) atol = 1e-5

    sys_td = ReactionSystem(S, copyto!, y; time_dependent=true)
    @test_throws ArgumentError PERSOSolver(sys_td, ones(2))
end

@testset "CSC screening preserves cancellation and avoids allocations" begin
    S = sparse([-1. 1. 0. 1. 0.; 1. -1. 1. -1. 1.; 0. 0. -1. 0. -1.])
    G = sparse([1. 2. 3.; 1. 2. 1.; 1. 0. 2.; 1. 1. 2.; 0. 2. 3.])
    jac = InPlaceFluxJacobian(G, (G, y) -> G)
    scale = [2., 3., 4.]
    for groups in ([[1, 2], [3, 4], [5]], [[5, 4], [2, 3, 1]], auto_groups(S))
        sys = ReactionSystem(S, copyto!, ones(3), groups; flux_jac=jac)
        screen = FastGroupScreen(sys, scale)
        kap = zeros(length(groups))
        @test _screen_bytes(kap, screen, sys.y0) == 0
        expected = [maximum((abs.(S[:, g] * G[g, :]) * scale) ./ scale) for g in groups]
        @test kap ≈ expected
        @test first(PersoODE.evaluate!(kap, screen, sys.y0; need_kappa=false)) === nothing
        @test kap ≈ expected
    end

    # Same-sparsity columns that are neither equal nor negated must take the non-collinear slot path.
    S_nc = sparse([-1.0 -2.0; 1.0 3.0])
    G_nc = sparse([1.0 0.0; 0.0 2.0])
    sys_nc = ReactionSystem(S_nc, (v, y) -> (v[1] = y[1]; v[2] = 2.0 * y[2]; v), ones(2), [[1, 2]];
        flux_jac = InPlaceFluxJacobian(G_nc, (G, y) -> G))
    scr_nc = FastGroupScreen(sys_nc, ones(2))
    kap_nc = zeros(1)
    PersoODE.evaluate!(kap_nc, scr_nc, ones(2); need_kappa=true)
    @test kap_nc[1] ≈ maximum(sum(abs.(S_nc * G_nc); dims=2))

    # Nonfinite Jacobian triggers PERSOError in screening.
    sys_nan = ReactionSystem(S_nc, copyto!, ones(2), [[1, 2]]; flux_jac = y -> sparse([NaN 0.0; 0.0 1.0]))
    @test_throws PERSOError PersoODE.evaluate!(zeros(1), FastGroupScreen(sys_nan, ones(2)), ones(2))
    @test_throws DimensionMismatch FastGroupScreen(sys_nc, ones(3))
    @test_throws ArgumentError FastGroupScreen(sys_nc, [1.0, 0.0])
end

@testset "Each solver owns its in-place Jacobian" begin
    S = reshape([-1.0, 1.0], 2, 1)
    flux!(v, y) = (v[1] = y[1]^2 + 3y[2])
    jac = InPlaceFluxJacobian(sparse([1.0 3.0]), (G, y) -> (G[1, 1] = 2y[1]; G))
    sys = ReactionSystem(S, flux!, ones(2); flux_jac = jac)
    a, b = PERSOSolver(sys, ones(2)), PERSOSolver(sys, ones(2))
    Ga = PersoODE.eval_full_gradient(a.screen, [1.0, 0.0])
    Gb = PersoODE.eval_full_gradient(b.screen, [3.0, 0.0])
    @test Ga == [2.0 3.0]
    @test Gb == [6.0 3.0]
    @test jac.template == [1.0 3.0]
    @test _screen_bytes(zeros(1), a.screen, sys.y0) == 0
end

@testset "InPlaceFluxJacobian and complex-step refresh in adaptive solve" begin
    # Small (<= 64, dense) system with group_every > jac_refresh so G_full_cached === nothing branch runs
    S_s = sparse([-1.0 1.0; 1.0 -1.0])
    G_s = sparse([10.0 0.0; 0.0 0.5])
    jac_s = InPlaceFluxJacobian(copy(G_s), (G, y) -> (G[1, 1] = 10.0; G[2, 2] = 0.5; G))
    sys_s = ReactionSystem(S_s, (v, y) -> (v[1] = 10.0 * y[1]; v[2] = 0.5 * y[2]; v), [1.0, 0.5], [[1], [2]]; flux_jac = jac_s)
    sol_s = solve(PERSOSolver(sys_s, ones(2), PERSOConfig(rtol=1e-6, group_every=25, jac_refresh=2)), collect(0.0:0.1:1.0))
    @test sol_s.stats.status == :success
    @test sol_s.stats.njev > sol_s.stats.gradient_evaluations

    # Large (> 64, sparse) system with InPlaceFluxJacobian and complex-step flux_jac=nothing over >10 steps
    n_big = 70
    S_big = spdiagm(0 => -ones(n_big), -1 => ones(n_big - 1))
    S_big[1, n_big] = 1.0
    G_big_t = spdiagm(0 => ones(n_big))
    jac_big = InPlaceFluxJacobian(G_big_t, (G, y) -> (copyto!(G.nzval, 1.0); G))
    flux_big!(v, y) = (copyto!(v, y); v)
    y0_big = ones(n_big); y0_big[1] = 2.0
    cfg_ref = PERSOConfig(variant=:W2SA, group_every=50, jac_refresh=2, rtol=1e-4)
    sol_ip = solve(PERSOSolver(ReactionSystem(S_big, flux_big!, y0_big; groups=:auto, flux_jac=jac_big), ones(n_big), cfg_ref), collect(0.0:0.1:2.0))
    sol_cs = solve(PERSOSolver(ReactionSystem(S_big, flux_big!, y0_big; groups=:auto, flux_jac=nothing), ones(n_big), cfg_ref), collect(0.0:0.1:2.0))
    @test sol_ip.stats.status == :success
    @test sol_cs.stats.status == :success
    @test sol_ip.stats.njev > sol_ip.stats.gradient_evaluations
    @test sol_cs.stats.njev > sol_cs.stats.gradient_evaluations
    @test maximum(abs.(sol_ip.u .- sol_cs.u)) < 1e-10
end

@testset "Partition reuse over initial states" begin
    sys, pools = _b0b_stiff_system()
    a = PERSOSolver(sys, ones(4); fixed_groups=[1], pools)
    b = PERSOSolver(sys, ones(4); fixed_groups=[1], pools)
    times = [0.0, 1e-4, 0.01]
    for i in 1:100
        y0 = [0.2 + i/1000, 1.3, 0.01, 0.1]
        warm = solve(a, times; y0)
        cold = solve(b, times; y0, reset_cache=true)
        @test warm.stats.partition_builds == (i == 1)
        @test warm.stats.partition_cache_hits == (i > 1)
        @test cold.stats.partition_builds == 1
        @test reinterpret(UInt64, warm.u) == reinterpret(UInt64, cold.u)
    end
    fixed = integrate_fixed(a, sys.y0, 0., 1e-4, 4)
    @test fixed.stats.partition_builds == 0
    @test fixed.stats.partition_cache_hits == 4
    @test integrate_fixed(a, sys.y0, 0., 1e-4, 4; reset_cache=true).u == fixed.u
end
