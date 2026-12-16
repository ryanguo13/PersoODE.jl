using Test, SparseArrays, PersoODE
import Catalyst, SBMLToolkit

function catalyst_bytes(sys, v, y)
    sys.flux!(v, y)
    sys.flux_jac(y)
    return (@allocated sys.flux!(v, y)), (@allocated sys.flux_jac(y))
end

@testset "Catalyst and SBML" begin
    @test Base.get_extension(PersoODE, :PersoODECatalystExt) !== nothing
    @testset "Reversible dimerization" begin
        rn = Catalyst.@reaction_network begin
            @parameters k=3 b=1
            @species X(t)=1.0 Y(t)=0.0
            (k, b), 2X <--> Y
        end
        sys = PersoODE.ReactionSystem(rn)
        @test sys.y0 == [1, 0]
        @test sys.S == [-2 2; 1 -1]
        @test sys.groups == [[1, 2]]
        @test sys.pools == [1 2]
        @test sys.flux_jac isa InPlaceFluxJacobian
        @test sys.flux!(zeros(2), [2.0, 1.0]) == [6, 1]
        @test sys.flux_jac([2.0, 1.0]) == [6 0; 0 1]
        @test sys.flux_jac(sys.y0) == [3 0; 0 1]
        @test nnz(sys.flux_jac.template) == 2
        @test catalyst_bytes(sys, zeros(2), sys.y0) == (0, 0)
        mapped = PersoODE.ReactionSystem(rn, [:Y => 0.2], Dict(:k => 4.0))
        @test mapped.y0 == [1.0, 0.2]
        @test mapped.flux!(zeros(2), mapped.y0) == [2.0, 0.2]
        manual = PersoODE.ReactionSystem(rn, [2.0, 1.0], [4, 2];
            groups = nothing, jac = false, pools = nothing)
        @test manual.groups == [[1], [2]]
        @test isnothing(manual.flux_jac) && isnothing(manual.pools)
        @test manual.flux!(zeros(2), manual.y0) == [8, 2]
        @test_throws DimensionMismatch PersoODE.ReactionSystem(rn, [1.0])
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, Dict(:Z => 1))
    end

    @testset "Catalytic dependency outside the stoichiometry" begin
        rn = Catalyst.@reaction_network begin
            @species X(t) Y(t) Z(t)
            2.0, X + Z --> Y + Z
        end
        sys = PersoODE.ReactionSystem(rn, [1.0, 0.0, 0.5])
        @test iszero(sys.S[3, 1])
        @test sys.dependencies == Bool[1 0 1]
        @test sys.flux_jac(sys.y0) == [1.0 0.0 2.0]
        @test_throws ArgumentError PersoODE.ReactionSystem(rn)
        timed = Catalyst.@reaction_network begin
            t, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(timed, [1.0, 0.0])
    end

    @testset "Parameter bindings and a constant source" begin
        rn = Catalyst.@reaction_network begin
            @parameters a=1.0 k=3.0*a
            k, 0 --> X
        end
        sys = PersoODE.ReactionSystem(rn, [rn.X => 1.0], [rn.a => 2.0])
        @test isnothing(sys.pools)
        @test sys.flux!(zeros(1), sys.y0) == [6.0]
        @test nnz(sys.flux_jac(sys.y0)) == 0
    end

    @testset "SBML Level 3 file to trajectory" begin
        file = joinpath(@__DIR__, "transfer.xml")
        rn = SBMLToolkit.readSBML(file, SBMLToolkit.ReactionSystemImporter())
        sys = PersoODE.ReactionSystem(rn)
        solver = PERSOSolver(sys, ones(2); config = PERSOConfig(rtol = 1e-6))
        times = 0.0:0.1:1.0
        sol = PersoODE.solve(solver, times)
        @test solver.pools == [1 1]
        @test sol.stats.status == :success
        @test sol.u[argmax(sys.y0), :] ≈ exp.(-2 .* times) rtol = 1e-5
        @test maximum(abs, sys.pools * sol.u .- 1) <= 1e-14
        @test sol.stats.max_committed_pool_error <= 1e-14
        @test sol.stats.clipping_count == sol.stats.projection_count == 0
        @test minimum(sol.u) >= 0.0
    end
end
