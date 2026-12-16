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
