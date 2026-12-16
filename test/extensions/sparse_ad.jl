using Test, SparseArrays, PersoODE
using ForwardDiff, SparseConnectivityTracer, SparseMatrixColorings

function jacobian_bytes(jac, y)
    jac(y)
    return @allocated jac(y)
end

@testset "Sparse flux AD" begin
    @test Base.get_extension(PersoODE, :PersoODESparseADExt) !== nothing

    @testset "Global sparsity and solver integration" begin
        function transfer!(v, y)
            v[1] = max(y[1], 0.0) * ifelse(y[1] > 0.5, y[3], y[4])
            return nothing
        end
        S = reshape([-1.0, 1.0, 0.0, 0.0], 4, 1)
        y0 = [1.0, 0.0, 0.8, 0.2]
        system = ReactionSystem(S, transfer!, y0)
        solver = PERSOSolver(system, ones(4); pools = [1.0 1.0 0.0 0.0])
        jac = solver.system.flux_jac
        @test jac isa InPlaceFluxJacobian
        @test isnothing(system.flux_jac)
        @test system.dependencies == Bool[1 1 0 0]
        @test solver.system.dependencies == trues(1, 4)
        @test solver.screen.system.flux_jac === jac
        @test jac(y0) == [0.8 0.0 1.0 0.0]
        @test jac([0.2, 0.8, 0.8, 0.2]) == [0.2 0.0 0.0 0.2]
        @test iszero(jac([-0.1, 1.1, 0.8, 0.2]))
        @test nnz(jac.template) == 3
        @test jacobian_bytes(jac, y0) == 0
        @test_throws DimensionMismatch jac(ones(2))
        @test PERSOSolver(system, ones(4)).system.flux_jac.template !== jac.template
        sol = solve(solver, [0.0, 0.1, 0.3])
        @test sol.stats.status == :success
        @test sol.u[1, end] ≈ exp(-0.8 * 0.3) rtol = 1e-3
        @test sol.stats.max_committed_pool_error <= 1e-14
        @test sol.stats.clipping_count == sol.stats.projection_count == 0
        @test minimum(sol.u) >= 0.0
    end

    @testset "Color reuse and chunk boundaries" begin
        calls = Ref(0)
        function rates!(v, y)
            calls[] += 1
            for i in eachindex(v)
                v[i] = 0.0
                for j in (12i-11):12i
                    v[i] += j * y[j]^2
                end
            end
        end
        n = 72
        S = sparse(1:n, cld.(1:n, 12), -ones(n))
        y = collect(1.0:n)
        solver = PERSOSolver(ReactionSystem(S, rates!, zeros(n)), ones(n))
        jac = solver.system.flux_jac
        @test calls[] == 1
        calls[] = 0
        @test jac(y) == sparse(cld.(1:n, 12), 1:n, 2 .* y.^2)
        @test calls[] == 2
        @test jacobian_bytes(jac, y) == 0
        @test iszero(jac(zeros(n)))
        @test nnz(jac.template) == n
    end

    @testset "Repeated rows and columns at the batch limit" begin
        function rates!(v, y)
            v[1] = sum(y)
            v[2] = y[1]^2 + 2y[3]
            v[3] = y[8] * y[4]
        end
        y = collect(1.0:8.0)
        solver = PERSOSolver(ReactionSystem(ones(8, 3), rates!, y), ones(8))
        jac = solver.system.flux_jac
        @test jac(y) == [1 1 1 1 1 1 1 1; 2 0 2 0 0 0 0 0; 0 0 0 8 0 0 0 4]
        @test jacobian_bytes(jac, y) == 0
    end

    @testset "Constant flux, out-of-place flux, and explicit overrides" begin
        S = reshape([-1.0, 1.0], 2, 1)
        y = [0.8, 0.2]
        constant!(v, y) = (v[1] = ifelse(y[1] > 0.5, 0.7, 0.1))
        constant = PERSOSolver(ReactionSystem(S, constant!, y), ones(2))
        @test nnz(constant.system.flux_jac(y)) == 0
        @test nnz(constant.system.flux_jac(reverse(y))) == 0
        out = ReactionSystem(; S, flux = y -> [y[1] * y[2]], y0 = y)
        @test PERSOSolver(out, ones(2)).system.flux_jac(y) == [0.2 0.8]
        typed!(v::Vector{Float64}, y::Vector{Float64}) = (v[1] = y[1])
        for jac in (y -> [1.0 0.0], InPlaceFluxJacobian(sparse([1.0 0.0]), (G, y) -> G))
            system = ReactionSystem(S, typed!, y; flux_jac = jac)
            @test PERSOSolver(system, ones(2)).system.flux_jac === jac
        end
    end
end
