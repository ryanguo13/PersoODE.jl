using Test, PersoODE, SciMLBase, DiffEqCallbacks
import Plots

@testset "Overlapping SciML RHS calls" begin
    # Pause after writing the first flux. The second call must finish before
    # the first multiplies by S, even with a single Julia thread.
    ready, resume = Base.Event(), Base.Event()
    function interleaved_flux!(v, y)
        v[1] = y[1]
        if y[1] == 1.0
            notify(ready)
            wait(resume)
        elseif y[1] < 0.0
            throw(DomainError(y[1]))
        end
    end
    sys = PersoODE.ReactionSystem(reshape([-1., 1.], 2, 1), interleaved_flux!, [1., 0.])
    prob = ODEProblem(sys, (0., 1.))
    other = SciMLBase.remake(prob; u0 = [3., 0.])
    du, other_du = zeros(2), zeros(2)
    @sync begin
        Threads.@spawn prob.f(du, prob.u0, prob.p, 0.)
        wait(ready)
        try
            other.f(other_du, other.u0, other.p, 0.)
        finally
            notify(resume)
        end
    end
    @test du == [-1., 1.]
    @test other_du == [-3., 3.]

    # An exception must release the reusable buffer for subsequent calls.
    @test_throws DomainError prob.f(du, [-1., 0.], prob.p, 0.)
    rhs_bytes(f, du, u, p) = @allocated f(du, u, p, 0.)
    @test rhs_bytes(prob.f, du, other.u0, prob.p) == 0
    @test du == [-3., 3.]
end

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
    @test length(curve.interp.alpha) == length(curve.interp.dy2) == length(curve.interp.t) - 1
    @test SciMLBase.interp_summary(curve.interp) == "PERSO stage-consistent dense output"
    withenv("GKSwstype" => "100") do
        plt = Plots.plot(curve)
        @test length(plt.series_list) == 2
        @test length(plt.series_list[1][:x]) > 2
        @test length(repr(MIME"image/png"(), plt)) > 1000
    end

    # Linear dense output, out-of-place callback state replacement (i.u !== y), add_tstop!, remake, and kwargs
    @testset "PERSO variants, linear dense output, remake, and error checks" begin
        alg_lin = PERSO(;
            variant = :W2,
            positivity_kernel = :sigma2,
            schur_mode = :sparse,
            pools = [1.0 1.0],
            dense_output = :linear,
            rtol = 1e-6,
            initial_step = 0.05,
            max_step = 0.25,
            max_steps = 5_000,
        )
        # Callback that replaces i.u with a fresh vector and schedules a dynamic tstop
        scheduled = Ref(false)
        dyn_cb = DiscreteCallback(
            (u, t, i) -> t == 0.25 || t == 0.5,
            i -> begin
                if i.t == 0.25 && !scheduled[]
                    scheduled[] = true
                    SciMLBase.add_tstop!(i, 0.5)
                end
                i.u = [i.u[1] + 0.1, i.u[2]]
            end,
        )
        prob2 = SciMLBase.remake(prob; u0 = [0.8, 0.2])
        sol_lin = solve(prob2, alg_lin; callback = dyn_cb, tstops = [0.25], saveat = [0.0, 1.0],
                        dt = 0.05, dtmax = 0.25, maxiters = 5_000)
        @test SciMLBase.successful_retcode(sol_lin)
        @test SciMLBase.interp_summary(sol_lin.interp) == "PERSO linear"
        @test sol_lin.stats.variant == :W2
        @test sol_lin.stats.positivity_kernel == :sigma2
        @test sol_lin.stats.schur_mode == :dense
        @test sol_lin.stats.event_count == 2
        @test sum(sol_lin(0.25)) ≈ 1.0
        @test sum(sol_lin(0.25; continuity = :right)) ≈ 1.1
        @test sum(sol_lin(0.5)) ≈ 1.1
        @test sum(sol_lin(0.5; continuity = :right)) ≈ 1.2
        @test sol_lin(10.0) == sol_lin.u[end]
        @test sol_lin(1.0; idxs = 1) >= 0.0
        for linear in (sol_lin, solve(prob2, alg_lin; save_everystep = false))
            d = linear.interp
            @test isempty(d.alpha) && isempty(d.dy2)
            midpoint = (d.t[1] + d.t[2]) / 2
            @test linear(midpoint) ≈ (d.right[1] + d.left[2]) / 2
        end

        @test_throws ArgumentError sol_lin(0.3; continuity = :middle)
        @test_throws DomainError sol_lin(10.5)
        @test_throws ArgumentError solve(prob, alg; saveat = 0.0)
        @test_throws ArgumentError solve(prob, alg; saveat = [-0.1])
        @test_throws ArgumentError solve(prob, alg; tstops = [NaN])
        @test_throws ArgumentError solve(ODEProblem(sys, (1.0, 0.0)), alg)
        @test_throws ArgumentError solve(ODEProblem(sys, (0.0, Inf)), alg)
        @test_throws PERSOError solve(prob, alg; callback = DiscreteCallback(
            (u, t, i) -> t == 0.25,
            i -> SciMLBase.add_tstop!(i, Inf),
        ), tstops = [0.25])
    end

    @testset "ReactionRHS, DenseOutput allocations, dense=false, and SciMLEvents concreteness" begin
        ext = Base.get_extension(PersoODE, :PersoODESciMLBaseExt)

        # ReactionRHS: 0-alloc for Vector{Float64}, safe for non-Float64 arrays
        alloc_rhs(f, du, u, p, t) = (f(du, u, p, t); @allocated f(du, u, p, t))
        du64 = zeros(2)
        u64 = copy(prob.u0)
        @test alloc_rhs(prob.f, du64, u64, prob.p, 0.0) == 0
        du32 = zeros(Float32, 2)
        u32 = Float32[1.0, 0.0]
        prob.f(du32, u32, prob.p, 0.0f0)
        @test du32 == Float32[-1.0, 1.0]
        duc = zeros(ComplexF64, 2)
        uc = ComplexF64[1.0 + 0.5im, 0.0]
        prob.f(duc, uc, prob.p, 0.0)
        @test duc == ComplexF64[-1.0 - 0.5im, 1.0 + 0.5im]

        # DenseOutput allocation checks inside helper functions
        alloc_call_inplace(s, out, t) = (s(out, t); @allocated s(out, t))
        alloc_call_scalar(s, t, idx) = (s(t; idxs = idx); @allocated s(t; idxs = idx))
        alloc_call_sub(s, out, t, idxs) = (s(out, t; idxs = idxs); @allocated s(out, t; idxs = idxs))

        du_d = zeros(2)
        @test alloc_call_inplace(sol, du_d, 0.062) == 0
        @test du_d == sol(0.062)
        @test alloc_call_inplace(sol, du_d, 0.1) == 0
        @test du_d == sol(0.1)
        @test alloc_call_scalar(sol, 0.062, 1) == 0
        out_sub = zeros(2)
        sub_idxs = [2, 1]
        @test alloc_call_sub(sol, out_sub, 0.062, sub_idxs) == 0
        @test out_sub == reverse(sol(0.062))

        # Empty vector query
        empty_res = sol(Float64[])
        @test isempty(empty_res.t)
        @test isempty(empty_res.u)

        # dense = false without callbacks
        sol_d_nc = solve(prob, alg; reltol = 1e-6, saveat = 0.5, save_everystep = false, dense = true)
        sol_nd_nc = solve(prob, alg; reltol = 1e-6, saveat = 0.5, save_everystep = false, dense = false)
        @test !sol_nd_nc.dense
        @test sol_nd_nc.t == sol_d_nc.t
        @test sol_nd_nc.u == sol_d_nc.u
        @test sol_nd_nc(0.25) ≈ 0.5 * (sol_nd_nc.u[1] + sol_nd_nc.u[2])

        # dense = false with all four save_positions combinations
        cb_all = CallbackSet(
            PresetTimeCallback([0.2, 0.4, 0.6, 0.8], i -> (i.u[1] += 0.1)),
            DiscreteCallback((u, t, i) -> t == 0.25, i -> (i.u[1] += 0.05); save_positions = (false, false)),
            DiscreteCallback((u, t, i) -> t == 0.35, i -> (i.u[1] += 0.05); save_positions = (true, false)),
            DiscreteCallback((u, t, i) -> t == 0.45, i -> (i.u[1] += 0.05); save_positions = (false, true)),
            DiscreteCallback((u, t, i) -> t == 0.55, i -> (i.u[1] += 0.05); save_positions = (true, true)),
        )
        stops_all = [0.25, 0.35, 0.45, 0.55]
        prob_short = ODEProblem(sys, (0.0, 2.0))
        sol_d_cb = solve(prob_short, alg; callback = cb_all, tstops = stops_all, reltol = 1e-6, saveat = 0.5, dense = true)
        sol_nd_cb = solve(prob_short, alg; callback = cb_all, tstops = stops_all, reltol = 1e-6, saveat = 0.5, dense = false)
        @test !sol_nd_cb.dense
        @test sol_nd_cb.t == sol_d_cb.t
        @test sol_nd_cb.u == sol_d_cb.u
        @test sol_nd_cb.stats.event_count == sol_d_cb.stats.event_count
        # Trailing result.t entries after the last event (0.8) must be emitted
        @test 1.0 in sol_nd_cb.t
        @test 1.5 in sol_nd_cb.t
        @test 2.0 in sol_nd_cb.t

        # dense = false with save_everystep = true
        sol_d_es = solve(prob_short, alg; callback = cb_all, tstops = stops_all, reltol = 1e-6, save_everystep = true, dense = true)
        sol_nd_es = solve(prob_short, alg; callback = cb_all, tstops = stops_all, reltol = 1e-6, save_everystep = true, dense = false)
        @test !sol_nd_es.dense
        @test sol_nd_es.t == sol_d_es.t
        @test sol_nd_es.u == sol_d_es.u

        # SciMLEvents field type concreteness (dense & non-dense, with & without callbacks)
        ci = ext.CallbackIntegrator(alg, prob.p, (; prob), copy(prob.u0), 0.0, 0.0, 0.0, 1, Float64[], false)
        store_d = ext.DenseOutput(Float64[], Vector{Float64}[], Vector{Float64}[], Float64[], Vector{Float64}[], :stage, 3)
        store_nd = ext.EventSaveLog(Float64[], Vector{Float64}[], Vector{Float64}[])
        for st in (store_d, store_nd), cbs in ((), cb_all.discrete_callbacks)
            ev = ext.SciMLEvents(Float64[], ci, cbs, st, false, Tuple{Bool,Bool}[], Vector{Float64}(undef, 2))
            @test all(isconcretetype, fieldtypes(typeof(ev)))
        end
    end
end
