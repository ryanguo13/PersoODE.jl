using PersoODE, Test

@testset "Preset time events" begin
    sys = ReactionSystem(reshape([-1., 1.], 2, 1), (v, y) -> (v[1] = y[1]),
        [1., 0.]; pools = [1. 1.])
    solver = PERSOSolver(sys, ones(2); config = PERSOConfig(rtol = 1e-6),
        ledger_weights = ones(2))
    hits = Float64[]
    dose! = (y, t) -> (push!(hits, t); y[1] += 0.125)
    times = collect(0.:0.05:10.)
    doses = collect(0.1:0.1:10.)
    events = PresetTimeEvents(doses, dose!)
    sol = solve(solver, times; events)
    @test hits == doses
    @test sol.stats.event_count == 100
    @test sol.stats.controller_resets == sol.stats.clipping_count == sol.stats.projection_count == 0
    @test sol.stats.min_accepted_internal >= 0
    @test minimum(sol.u) >= 0
    @test sol.stats.max_committed_pool_error <= 1e-14
    @test vec(sum(sol.u; dims=1)) ≈ [1 + 0.125 * searchsortedlast(doses, t) for t in times] atol=1e-13
    @test sol.stats.ledger_increment ≈ 12.5
    @test abs(sol.stats.ledger_residual) <= 1e-13
    @test sol.u[1, end] ≈ exp(-10) + 0.125 * sum(exp.(doses .- 10)) rtol=2e-5
    @test solve(solver, [0., 10.]; events).u == sol.u[:, [1, end]]

    empty!(hits)
    stops = [2., 1., 0., 0.3, 0.3, -1.]
    edges = integrate(solver, [0., 0.2, 0.4, 1.]; events = PresetTimeEvents(stops, dose!))
    @test hits == [0., 0.3, 1.]
    @test stops[1] == 2.
    @test vec(sum(edges.u; dims=1)) ≈ [1.125, 1.125, 1.25, 1.375]
    @test sys.y0 == [1., 0.]
    @test abs(edges.stats.ledger_residual) < 1e-14
    @test_throws ArgumentError PresetTimeEvents([NaN], dose!)
    for invalid! in ((y,t) -> (y[1] = -1.), (y,t) -> (y[2] = Inf), (y,t) -> pop!(y))
        @test_throws PERSOError solve(solver, [0., 1.]; events = PresetTimeEvents(0.5, invalid!))
    end
    @test solve(solver, [0., 1.]).stats.event_count == 0
    @test solve(solver, [0., 1.]; events = PresetTimeEvents(Float64[], dose!)).stats.event_count == 0
    @test solve(solver, [0., 1.]; events = PresetTimeEvents([-1.0, 2.0], dose!)).stats.event_count == 0
    bad_post_flux! = (v, y) -> (v[1] = y[1] > 1.5 ? NaN : y[1]; v)
    sys_bad_ev = ReactionSystem(reshape([-1., 1.], 2, 1), bad_post_flux!, [1., 0.])
    sol_bad_ev = PERSOSolver(sys_bad_ev, ones(2))
    @test_throws PERSOError solve(sol_bad_ev, [0., 1.]; events = PresetTimeEvents(0.5, (y, t) -> (y[1] = 2.0)))
end
