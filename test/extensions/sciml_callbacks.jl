using Test, PersoODE, SciMLBase

@testset "CallbackSet initialization and save positions" begin
    sys = PersoODE.ReactionSystem(reshape([-1., 1.], 2, 1), (v, y) -> (v[1] = y[1]), [1., 0.])
    prob = ODEProblem(sys, (0., 1.))
    alg = PERSO()
    never = (u, t, i) -> false
    first_jump = DiscreteCallback(never, identity;
        initialize = (cb, u, t, i) -> (u[1] += 1.), save_positions = (false, false))
    noop = DiscreteCallback(never, identity)
    undo_jump = DiscreteCallback(never, identity;
        initialize = (cb, u, t, i) -> (i.u = [u[1] - 1., u[2]]))

    for dense in (true, false)
        # The default initializer must not save the preceding callback's jump.
        sol = solve(prob, alg; callback = CallbackSet(first_jump, noop), dense, saveat = [0., 1.])
        @test sol.t == [0., 1.]
        @test sol.u[1] == [2., 0.]
        @test sol.stats.event_count == 1
        if dense
            @test sol(0.) == [1., 0.]
            @test sol(0.; continuity = :right) == [2., 0.]
        end

        # Returning to the original state is still a change by the second initializer.
        restored = solve(prob, alg; callback = CallbackSet(first_jump, undo_jump), dense,
                         saveat = [0., 1.])
        @test restored.t == [0., 0., 1.]
        @test restored.u[1:2] == [[1., 0.], [1., 0.]]
        @test restored.stats.event_count == 1
        @test prob.u0 == [1., 0.]
    end
end
