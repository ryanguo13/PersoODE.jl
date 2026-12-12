using LinearAlgebra
using Random
using SparseArrays
using Test
using PersoODE
using PersoODE: FastGroupScreen

include(joinpath(@__DIR__, "..", "generated", "POLLU.jl"))

# Parse verbatim constants, f, and fjac from Pollution.jmd into an isolated module for testing
module VerbatimPollu
    const _jmd_text = read(joinpath(@__DIR__, "Pollution.jmd"), String)
    const _lines = split(_jmd_text, '\n')
    const _code = join(_lines[14:195], '\n')
    include_string(@__MODULE__, _code)
end

function complex_step_flux_jac(flux!, y::Vector{Float64}, n_rxns::Int)
    n_states = length(y)
    G = zeros(Float64, n_rxns, n_states)
    zc = Vector{ComplexF64}(undef, n_states)
    vc = Vector{ComplexF64}(undef, n_rxns)
    for j in 1:n_states
        @inbounds for i in 1:n_states
            zc[i] = ComplexF64(y[i], 0.0)
        end
        zc[j] += 1e-24im
        flux!(vc, zc)
        @inbounds for r in 1:n_rxns
            G[r, j] = imag(vc[r]) * 1e24
        end
    end
    return G
end

function run_verification()
    m = load_POLLU()
    println("id = ", m.id, ", name = ", m.name)
    println("size(S) = ", size(m.S), ", nnz(S) = ", nnz(m.S))
    println("size(dependencies) = ", size(m.dependencies), ", nnz(dependencies) = ", nnz(m.dependencies))
    println("n_groups = ", length(m.groups), ", groups = ", m.groups)
    println("n_pools = ", size(m.pools, 1))
    println("default_tspan = ", m.default_tspan)

    @assert m.id == "POLLU"
    @assert m.name == "Verwer1994_Atmospheric_Pollution"
    @assert size(m.S) == (20, 25)
    @assert size(m.dependencies) == (25, 20)
    @assert length(m.y0) == 20
    @assert m.default_tspan == (0.0, 60.0)
    @assert length(m.species_names) == 20

    # Verify groups partition 1:25 cleanly
    flat_groups = sort(reduce(vcat, m.groups))
    @assert flat_groups == collect(1:25)

    # Pool check
    n_pools = size(m.pools, 1)
    @assert n_pools == 3
    max_pool_err = maximum(abs, m.pools * m.S)
    println("max|pools * S| = ", max_pool_err)
    @assert max_pool_err < 1e-13
    row_norms = [norm(m.pools[i, :]) for i in 1:n_pools]
    println("pool row norms = ", row_norms)
    @assert all(x -> abs(x - 1.0) < 1e-14, row_norms)

    # ReactionSystem & FastGroupScreen compatibility check
    sys = ReactionSystem(
        S = m.S,
        flux! = m.flux!,
        y0 = m.y0,
        groups = m.groups,
        dependencies = m.dependencies,
        flux_jac = m.flux_jac,
    )
    screen = FastGroupScreen(sys, max.(m.y0, 1e-6))

    # 1. Verify S * flux(y) vs verbatim Pollution.jmd f on y0 and random positive vectors
    v = zeros(Float64, 25)
    du_verb = zeros(Float64, 20)

    m.flux!(v, m.y0)
    du_S_y0 = m.S * v
    VerbatimPollu.f(du_verb, m.y0, nothing, 0.0)
    err_y0 = maximum(abs.(du_S_y0 .- du_verb))
    println("max|S*flux(y0) - verbatim_du(y0)| = ", err_y0)
    @assert err_y0 < 1e-14

    rng = MersenneTwister(20261209)
    y_rand = 0.01 .+ 0.99 .* rand(rng, 20)
    y_rand_scaled = 1e-13 .* (0.01 .+ 0.99 .* rand(rng, 20))

    m.flux!(v, y_rand)
    du_S_unit = m.S * v
    VerbatimPollu.f(du_verb, y_rand, nothing, 0.0)
    abs_err_unit = maximum(abs.(du_S_unit .- du_verb))
    rel_err_unit = maximum(abs.(du_S_unit .- du_verb) ./ max.(1.0, abs.(du_verb)))
    println("y_rand_unit: max_abs = $abs_err_unit, max_rel = $rel_err_unit")
    @assert rel_err_unit < 1e-14

    m.flux!(v, y_rand_scaled)
    du_S_sc = m.S * v
    VerbatimPollu.f(du_verb, y_rand_scaled, nothing, 0.0)
    abs_err_sc = maximum(abs.(du_S_sc .- du_verb))
    rel_err_sc = maximum(abs.(du_S_sc .- du_verb) ./ max.(1.0, abs.(du_verb)))
    println("y_rand_scaled: max_abs = $abs_err_sc, max_rel = $rel_err_sc")
    @assert abs_err_sc < 1e-14

    # Exact BigFloat check on y_rand
    v_big = zeros(BigFloat, 25)
    du_big = zeros(BigFloat, 20)
    y_big = BigFloat.(y_rand)
    S_big = BigFloat.(Matrix(m.S))
    m.flux!(v_big, y_big)
    VerbatimPollu.f(du_big, y_big, nothing, 0.0)
    big_err = maximum(abs.(S_big * v_big .- du_big))
    println("y_rand_unit (BigFloat): max|S*flux - verbatim_du| = ", Float64(big_err))
    @assert big_err < 1e-50

    # 2. Verify flux_jac(y_rand) vs complex-step (1e-24im) Jacobian and verbatim fjac
    G_cs = complex_step_flux_jac(m.flux!, y_rand, 25)
    G_ana = Matrix(m.flux_jac(y_rand))
    jac_abs_err = maximum(abs.(G_ana .- G_cs))
    jac_rel_err = maximum(abs.(G_ana .- G_cs) ./ max.(1.0, abs.(G_cs)))
    println("flux_jac(y_rand) vs complex-step(1e-24im): max_abs = $jac_abs_err, max_rel = $jac_rel_err")
    @assert jac_rel_err < 1e-12

    # Check non-k19 entries abs error too
    mask_other = trues(25, 20)
    mask_other[19, 16] = false
    println("flux_jac(y_rand) vs complex-step excluding (19,16) max_abs = ", maximum(abs.(G_ana[mask_other] .- G_cs[mask_other])))

    J_verb = zeros(Float64, 20, 20)
    VerbatimPollu.fjac(J_verb, y_rand, nothing, 0.0)
    J_S = Matrix(m.S) * G_ana
    ode_jac_abs = maximum(abs.(J_S .- J_verb))
    ode_jac_rel = maximum(abs.(J_S .- J_verb) ./ max.(1.0, abs.(J_verb)))
    println("S*flux_jac(y_rand) vs verbatim fjac: max_abs = $ode_jac_abs, max_rel = $ode_jac_rel")
    @assert ode_jac_abs < 1e-12

    # 3. Zero-allocation checks after warmup
    m.flux!(v, m.y0)
    m.flux_jac(y_rand)
    alloc_flux = @allocated m.flux!(v, m.y0)
    alloc_jac = @allocated m.flux_jac(y_rand)
    println("@allocated flux!(v, y0) = ", alloc_flux)
    println("@allocated flux_jac(y_rand) = ", alloc_jac)
    @assert alloc_flux == 0
    @assert alloc_jac == 0

    # Verify screen evaluate! and PersoODE.solve end-to-end
    kap = zeros(Float64, length(m.groups))
    PersoODE.evaluate!(kap, screen, m.y0)
    println("FastGroupScreen max kappa(y0) = ", maximum(kap))

    solver = PERSOSolver(
        sys,
        max.(m.y0, 1e-4);
        config = PERSOConfig(rtol = 1e-4),
        pools = m.pools,
    )
    y_pos = max.(m.y0, 1e-12)
    y_next, step_info = step_fixed(solver, y_pos, 1e-12)
    pool_step_err = maximum(abs, m.pools * (y_next .- y_pos))
    println("step_fixed(y_pos, h=1e-12): min(y_next) = ", minimum(y_next),
            ", alpha = ", step_info.alpha,
            ", max|pools*(y_next - y_pos)| = ", pool_step_err)
    @assert all(isfinite, y_next)
    @assert minimum(y_next) >= 0.0
    @assert pool_step_err < 1e-13
end

run_verification()
