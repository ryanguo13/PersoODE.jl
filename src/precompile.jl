using PrecompileTools: @setup_workload, @compile_workload

# First-order transfer around a ring. The 65-state case exercises the sparse
# separator path immediately above the dense linear algebra threshold.
@setup_workload begin
    @compile_workload begin
        for n in (3, 65)
            S = spdiagm(0 => -ones(n), -1 => ones(n - 1))
            S[1, n] = 1.0
            y0 = ones(n)
            y0[1] = 2.0
            sys = ReactionSystem(S, copyto!, y0)
            for variant in (:W2, :W3)
                solver = PERSOSolver(sys, ones(n); config = PERSOConfig(; variant))
                solve(solver, [0.0, 0.01])
            end
        end
    end
end
