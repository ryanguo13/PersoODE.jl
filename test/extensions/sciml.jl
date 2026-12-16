using Test, PersoODE, SciMLBase, DiffEqCallbacks
import Plots

@testset "SciML discrete callbacks and stage interpolation" begin
    sys = PersoODE.ReactionSystem(reshape([-1., 1.], 2, 1), (v, y) -> (v[1] = y[1]),
        [1., 0.]; pools = [1. 1.])
    alg = PERSO(variant=:W3, scale=ones(2))
    @test alg isa SciMLBase.AbstractODEAlgorithm
    prob = ODEProblem(sys, (0., 10.))
    du = zeros(2)
    prob.f(du, prob.u0, prob.p, 0.)
    @test du == [-1., 1.]
    doses = collect(0.1:0.1:10.)
    hits = Float64[]
    dose! = i -> (push!(hits, i.t); i.u[1] += 0.125)
    callback = PresetTimeCallback(doses, dose!)
    sol = solve(prob, alg; callback, reltol=1e-6, saveat=0.5)
    @test sol isa SciMLBase.ODESolution
    @test SciMLBase.successful_retcode(sol)
    @test sol.dense
    @test sol.stats.event_count == 100
    @test hits == doses
    @test sol.stats.max_committed_pool_error <= 1e-14
    @test sol.stats.controller_resets == sol.stats.clipping_count == sol.stats.projection_count == 0
    @test sol.stats.min_accepted_internal >= 0
    @test count(==(0.1), sol.t) == 2
    @test sol(0.1; continuity=:right) - sol(0.1) ≈ [0.125, 0.]
    @test sol(10.; continuity=:right) == sol.u[end]
    @test sol(0.062; idxs=1) ≈ exp(-0.062) rtol=2e-5
    @test sol(0.062; idxs=[2,1]) == reverse(sol(0.062))
    @test_throws DomainError sol(-0.1)
    sol(du, 0.062)
    @test du == sol(0.062)
    grid = collect(0.:0.025:10.)
    refsolver = PERSOSolver(sys, ones(2); config=PERSOConfig(rtol=1e-6))
    ref = solve(refsolver, grid; events=PresetTimeEvents(doses, (y,t) -> (y[1] += 0.125)))
    sampled = Array(sol(grid; continuity=:right))
    @test minimum(sampled) >= 0
    @test sampled == ref.u
    @test Array(sol(grid; idxs=1, continuity=:right)) == sampled[1,:]

    empty!(hits)
    edge = PresetTimeCallback([0., 10.], dose!)
    discrete = DiscreteCallback((u, t, i) -> t == 0.375, dose!; save_positions=(false, false))
    sol2 = solve(prob, alg; callback=CallbackSet(edge, discrete), tstops=[0.375],
        saveat=[0., 0.5, 10.])
    @test hits == [0., 0.375, 10.]
    @test 0.375 ∉ sol2.t
    @test sol2(0.) == [1., 0.]
    @test sol2(0.; continuity=:right) == [1.125, 0.]
    @test sum(sol2(0.37)) ≈ 1.125
    @test sum(sol2(0.38)) ≈ 1.25
    @test prob.u0 == [1., 0.]
    @test_throws ArgumentError solve(prob, alg; callback=ContinuousCallback((u,t,i)->u[1], dose!))
    @test_throws ArgumentError solve(ODEProblem((u,p,t)->-u, 1., (0.,1.)), alg)

    # Only two saves, so a curve with interior points exercises the dense recipe.
    curve = solve(prob, alg; save_everystep=false)
    @test curve.t == [0., 10.]
    withenv("GKSwstype" => "100") do
        plt = Plots.plot(curve)
        @test length(plt.series_list) == 2
        @test length(plt.series_list[1][:x]) > 2
        @test length(repr(MIME"image/png"(), plt)) > 1000
    end
end
