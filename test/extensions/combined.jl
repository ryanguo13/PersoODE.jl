using Test, PersoODE, SciMLBase, DiffEqCallbacks
import Catalyst, SBMLToolkit, SparseConnectivityTracer, SparseMatrixColorings, ForwardDiff

@testset "SBML rates with colored AD and a SciML callback" begin
    rn = SBMLToolkit.readSBML(joinpath(@__DIR__, "transfer.xml"), SBMLToolkit.ReactionSystemImporter())
    system = PersoODE.ReactionSystem(rn; jac=false)
    solver = PERSOSolver(system, ones(2))
    @test solver.system.flux_jac isa InPlaceFluxJacobian
    @test solver.system.flux_jac(system.y0) == PersoODE.ReactionSystem(rn).flux_jac(system.y0)
    src = argmax(system.y0)
    dose = PresetTimeCallback([0.5], i -> (i.u[src] += 0.25))
    sol = solve(ODEProblem(system, (0., 1.)), PERSO(); callback=dose, reltol=1e-8)
    @test sol.stats.event_count == 1
    @test sol.stats.max_committed_pool_error <= 1e-14
    @test sum(sol(0.5)) ≈ 1.0
    @test sum(sol(0.5; continuity=:right)) ≈ 1.25
    @test sol(1.)[src] ≈ exp(-2) + 0.25 * exp(-1) rtol=1e-5
end

@testset "Catalyst algebraic network with colored AD and SciML PERSO" begin
    rn = Catalyst.@reaction_network begin
        @parameters k=2.0
        @species X(t)=1.0 Y(t)=0.0
        @variables eff(t)
        @equations eff ~ k * X
        eff, X --> Y
    end
    sys = PersoODE.ReactionSystem(rn; jac=false)
    src = argmax(sys.y0)
    prob = ODEProblem(sys, (0.0, 1.0))
    cb = PresetTimeCallback([0.5], i -> (i.u[src] += 0.25))
    sol = solve(prob, PERSO(variant=:W2_Cayley, dense_output=:linear); callback=cb, reltol=1e-6, saveat=0.25)
    @test SciMLBase.successful_retcode(sol)
    @test sol.stats.variant == :W2_Cayley
    @test sol.stats.event_count == 1
    @test sum(sol(0.5)) ≈ 1.0
    @test sum(sol(0.5; continuity=:right)) ≈ 1.25
    @test sol(1.0)[src] ≈ 3 / 7 rtol=1e-4
end
