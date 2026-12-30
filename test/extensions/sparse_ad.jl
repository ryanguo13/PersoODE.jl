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
        function make_group_rates!(group_size, calls)
            return function (v, y)
                calls[] += 1
                for i in eachindex(v)
                    v[i] = 0.0
                    for j in (group_size * (i - 1) + 1):(group_size * i)
                        v[i] += j * y[j]^2
                    end
                end
            end
        end

        # 12 colors fit in a single pass (SINGLE_BATCH_MAX_WIDTH = 12)
        calls12 = Ref(0)
        n12 = 72
        S12 = sparse(1:n12, cld.(1:n12, 12), -ones(n12))
        y12 = collect(1.0:n12)
        solver12 = PERSOSolver(ReactionSystem(S12, make_group_rates!(12, calls12), zeros(n12)), ones(n12))
        jac12 = solver12.system.flux_jac
        @test calls12[] == 1
        calls12[] = 0
        @test jac12(y12) == sparse(cld.(1:n12, 12), 1:n12, 2 .* y12.^2)
        @test calls12[] == 1
        @test jacobian_bytes(jac12, y12) == 0
        @test iszero(jac12(zeros(n12)))
        @test nnz(jac12.template) == n12

        # 20 colors exceed SINGLE_BATCH_MAX_WIDTH and chunk into batches of 8 (cld(20, 8) == 3)
        calls20 = Ref(0)
        n20 = 80
        S20 = sparse(1:n20, cld.(1:n20, 20), -ones(n20))
        y20 = collect(1.0:n20)
        solver20 = PERSOSolver(ReactionSystem(S20, make_group_rates!(20, calls20), zeros(n20)), ones(n20))
        jac20 = solver20.system.flux_jac
        @test calls20[] == 1
        calls20[] = 0
        @test jac20(y20) == sparse(cld.(1:n20, 20), 1:n20, 2 .* y20.^2)
        @test calls20[] == 3
        @test jacobian_bytes(jac20, y20) == 0
        @test jac20(2 .* y20) == sparse(cld.(1:n20, 20), 1:n20, 4 .* y20.^2)
        @test iszero(jac20(zeros(n20)))
        @test nnz(jac20.template) == n20

        # Single-color fast path (N == 1)
        single_color!(v, y) = (@inbounds for i in eachindex(v); v[i] = y[i]^2; end)
        S1 = sparse(1:16, 1:16, -ones(16))
        y1 = collect(1.0:16.0)
        jac1 = PERSOSolver(ReactionSystem(S1, single_color!, y1), ones(16)).system.flux_jac
        @test jac1(y1) == sparse(1:16, 1:16, 2 .* y1)
        @test jacobian_bytes(jac1, y1) == 0

        # Intermediate single-batch width (1 < ncolors <= SINGLE_BATCH_MAX_WIDTH)
        calls5 = Ref(0)
        n5 = 15
        S5 = sparse(1:n5, cld.(1:n5, 5), -ones(n5))
        y5 = collect(1.0:n5)
        jac5 = PERSOSolver(ReactionSystem(S5, make_group_rates!(5, calls5), zeros(n5)), ones(n5)).system.flux_jac
        calls5[] = 0
        @test jac5(y5) == sparse(cld.(1:n5, 5), 1:n5, 2 .* y5.^2)
        @test calls5[] == 1
        @test jacobian_bytes(jac5, y5) == 0

        # Just above SINGLE_BATCH_MAX_WIDTH (13 colors -> 2 batches of <= 8)
        calls13 = Ref(0)
        n13 = 26
        S13 = sparse(1:n13, cld.(1:n13, 13), -ones(n13))
        y13 = collect(1.0:n13)
        jac13 = PERSOSolver(ReactionSystem(S13, make_group_rates!(13, calls13), zeros(n13)), ones(n13)).system.flux_jac
        calls13[] = 0
        @test jac13(y13) == sparse(cld.(1:n13, 13), 1:n13, 2 .* y13.^2)
        @test calls13[] == 2
        @test jacobian_bytes(jac13, y13) == 0
    end

    @testset "Multi-batch exception recovery" begin
        fail = Ref(false)
        function flaky!(v, y)
            if fail[] && y[1] isa ForwardDiff.Dual
                error("boom")
            end
            for i in eachindex(v)
                v[i] = sum(j -> y[j]^2, (16 * (i - 1) + 1):(16 * i))
            end
        end
        n = 32
        S = sparse(1:n, cld.(1:n, 16), -ones(n))
        y = collect(1.0:n)
        prepared = PERSOSolver(ReactionSystem(S, flaky!, y), ones(n)).system
        jac = prepared.flux_jac
        expected = sparse(cld.(1:n, 16), 1:n, 2 .* y)
        @test jac(y) == expected
        fail[] = true
        @test_throws ErrorException jac(y)
        fail[] = false
        # A second solver using the prepared system needs independent duals,
        # including when an interrupted batch left active seeds behind.
        other = PERSOSolver(prepared, ones(n)).system.flux_jac
        @test other.update!.states !== jac.update!.states
        @test other.update!.rates !== jac.update!.rates
        @test other.update!.dirty !== jac.update!.dirty
        @test other.update!.batches === jac.update!.batches
        G = other(2 .* y)
        @test jac(y) == expected
        @test G == 2 .* expected
        @test jacobian_bytes(other, y) == 0
        @test jacobian_bytes(jac, y) == 0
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
        @test_throws DimensionMismatch constant.system.flux_jac(ones(1))
        out = ReactionSystem(; S, flux = y -> [y[1] * y[2]], y0 = y)
        @test PERSOSolver(out, ones(2)).system.flux_jac(y) == [0.2 0.8]
        typed!(v::Vector{Float64}, y::Vector{Float64}) = (v[1] = y[1])
        jac = y -> [1.0 0.0]
        system = ReactionSystem(S, typed!, y; flux_jac = jac)
        @test PERSOSolver(system, ones(2)).system.flux_jac === jac
        inplace = InPlaceFluxJacobian(sparse([1.0 0.0]), (G, y) -> G)
        system = ReactionSystem(S, typed!, y; flux_jac = inplace)
        prepared = PERSOSolver(system, ones(2)).system.flux_jac
        @test prepared.update! === inplace.update!
        @test prepared.template !== inplace.template
        @test prepared(y) == [1.0 0.0]
    end
end
