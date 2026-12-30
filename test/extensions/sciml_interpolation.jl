using Test, PersoODE, SciMLBase

@testset "SciML indexed dense interpolation" begin
    sys = PersoODE.ReactionSystem(reshape([-1., 1.], 2, 1), (v, y) -> (v[1] = y[1]), [1., 0.5])
    prob = ODEProblem(sys, (0., 1.))
    callback = DiscreteCallback((u, t, i) -> t == 0.5, i -> (i.u[1] += 0.25))
    function alloc_selected!(s, out, t, idxs)
        s(out, t; idxs)
        return @allocated s(out, t; idxs)
    end

    for (mode, kernel) in ((:linear, :sigma2), (:stage, :none), (:stage, :sigma3))
        alg = PERSO(dense_output=mode, positivity_kernel=kernel)
        sol = solve(prob, alg; callback, tstops=[0.5], dtmax=0.125)
        knots = sol.interp.t
        mid = (knots[1] + knots[2]) / 2
        @test sol(0.5; continuity=:left) != sol(0.5; continuity=:right)

        # Check both sides of a jump and a point strictly inside a step.
        for (t, continuity) in ((mid, :left), (0.5, :left), (0.5, :right))
            state = sol(t; continuity)
            for idxs in ([2, 1, 2], 2:-1:1, [false, true], trues(2), falses(2))
                expected = state[idxs]
                out = similar(expected)
                @test sol(t; idxs, continuity) == expected
                @test sol(out, t; idxs, continuity) === out
                @test out == expected
            end
            out = zeros(1)
            @test sol(out, t; idxs=1, continuity) == state[1:1]
            @test alloc_selected!(sol, out, t, 1) == 0
            @test alloc_selected!(sol, out, t, [true, false]) == 0
        end

        # Traverse adjacent steps in both directions and jump across multiple steps.
        grid = sort!([knots; (knots[1:end-1] .+ knots[2:end]) ./ 2])
        mixed = [1., mid, 0.5, 0.5, 0., 0., last(grid), mid]
        for ts in (grid, reverse(grid), mixed), continuity in (:left, :right)
            expected = [sol(t; continuity) for t in ts]
            @test sol(ts; continuity).u == expected
            @test sol(ts; idxs=1, continuity).u == first.(expected)
            @test sol(ts; idxs=[2, 1, 2], continuity).u == [u[[2, 1, 2]] for u in expected]
            @test sol(ts; idxs=BitVector([false, true]), continuity).u == [u[2:2] for u in expected]
        end

        for continuity in (:left, :right), idxs in (nothing, 1, [2, 1, 2], [false, true])
            expected = Array(sol(mixed; idxs, continuity))
            out = similar(expected)
            @test sol(out, mixed; idxs, continuity) === out
            @test out == expected
        end
        for (idxs, out) in ((nothing, zeros(2, 0)), (1, Float64[]), ([true, false], zeros(1, 0)))
            @test sol(out, Float64[]; idxs) === out
        end
        for t in (0., mid, 0.5, 1.), n in (1, 3)
            out = fill(-1., n)
            @test_throws DimensionMismatch sol(out, t)
            @test all(==(-1.), out)
        end
        batch = fill(-1., 2, 2)
        @test_throws DomainError sol(batch, [mid, 1.01])
        @test_throws DimensionMismatch sol(batch, [mid])
        @test_throws DimensionMismatch sol(batch, [mid, 1.]; idxs=[true, false])
        @test_throws BoundsError sol(batch, [mid, 1.]; idxs=[1, 3])
        @test all(==(-1.), batch)

        for idxs in (0, 3, [2, 0], [1, 3], [true], falses(3))
            @test_throws BoundsError sol(mid; idxs)
            @test_throws BoundsError sol([0., mid, 1.]; idxs)
            out = fill(-1., 2)
            @test_throws BoundsError sol(out, mid; idxs)
            @test_throws BoundsError sol(out, 0.5; idxs)
            @test out == [-1., -1.]
        end
        @test_throws ArgumentError sol(mid; idxs=true)
        @test_throws DimensionMismatch sol(zeros(2), mid; idxs=[false, true])
        @test_throws DomainError sol([mid, 1.01])
    end
end

@testset "Dense interpolation preserves subnormal positive states" begin
    ext = Base.get_extension(PersoODE, :PersoODESciMLBaseExt)
    # At the midpoint the stage correction is exactly -tau. Naive addition
    # cancels to zero, while the guarded result is still representable.
    for (order, power) in ((2, 530), (3, 354))
        tau = ldexp(1.0, power)
        states = [[1., 2.], [1., 2.]]
        dy2 = [4tau, -4tau]
        d = ext.DenseOutput([0., 1.], states, states, [1.], [dy2], :stage, order)
        expected = PersoODE._dense_state!(zeros(2), zeros(2), zeros(2), :stage, order,
                                          states[1], states[2], 1., dy2, 0.5)
        @test expected[1] == ldexp(1.0, -power * order)
        @test d(0.5, nothing, Val{0}, nothing, :left) == expected
        @test d(0.5, 1, Val{0}, nothing, :left) == expected[1]
        @test d(zeros(2), 0.5, [2, 1], Val{0}, nothing, :left) == reverse(expected)
    end
end
