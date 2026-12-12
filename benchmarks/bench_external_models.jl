#!/usr/bin/env julia
#=
External Stiff Benchmark Suite for PersoODE.jl across 6 published models:
  1. BIOMD0000000061 (Hynne2001 Yeast Glycolysis, n=22)
  2. BIOMD0000000070 (Holzhutter2004 Human Erythrocyte Metabolism, n=40)
  3. BIOMD0000000335 (Hockin2002 Blood Coagulation Cascade, n=34, nM-pM scales)
  4. BIOMD0000000049 (Sasagawa2005 EGF/NGF-MAPK Signaling, n=94, sparse StructuralBlockSchur)
  5. BIOMD0000000667 (Hornberg2005 EGFR-MAPK Signaling, n=103, sparse StructuralBlockSchur)
  6. POLLU (Verwer1994 Atmospheric Photochemistry, n=20)

Run:
    julia benchmarks/bench_external_models.jl
=#

for _k in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS", "NUMEXPR_NUM_THREADS")
    ENV[_k] = "1"
end

const PERSO_ROOT = dirname(@__DIR__)
if !(PERSO_ROOT in LOAD_PATH)
    push!(LOAD_PATH, PERSO_ROOT)
end

using LinearAlgebra
BLAS.set_num_threads(1)

using Dates
using InteractiveUtils
using Printf
using Random
using SparseArrays
using Statistics
using PersoODE
using PersoODE: StructuralBlockSchur
using DifferentialEquations

const _LOADED_MODS = Dict(k.name => v for (k, v) in Base.loaded_modules)
const QNDF = _LOADED_MODS["OrdinaryDiffEqBDF"].QNDF
const ROS34PW2 = _LOADED_MODS["OrdinaryDiffEqRosenbrock"].ROS34PW2
const KLUFactorization = _LOADED_MODS["LinearSolve"].KLUFactorization

const GENERATED_DIR = joinpath(@__DIR__, "models", "generated")
const OUT_JSON = joinpath(@__DIR__, "results_external_models.json")

for _fname in (
    "BIOMD0000000061.jl",
    "BIOMD0000000070.jl",
    "BIOMD0000000335.jl",
    "BIOMD0000000049.jl",
    "BIOMD0000000667.jl",
    "POLLU.jl",
)
    include(joinpath(GENERATED_DIR, _fname))
end

# ---------------------------------------------------------------------------
# Self-contained JSON writer (stdlib Printf only; strict finite-number check)
# ---------------------------------------------------------------------------

function _json_escape(io::IO, s::AbstractString)
    print(io, '"')
    for c in s
        if c == '"'
            print(io, "\\\"")
        elseif c == '\\'
            print(io, "\\\\")
        elseif c == '\b'
            print(io, "\\b")
        elseif c == '\f'
            print(io, "\\f")
        elseif c == '\n'
            print(io, "\\n")
        elseif c == '\r'
            print(io, "\\r")
        elseif c == '\t'
            print(io, "\\t")
        elseif UInt32(c) < 0x20
            @printf(io, "\\u%04x", UInt32(c))
        else
            print(io, c)
        end
    end
    print(io, '"')
end

function _write_json(io::IO, val, indent::Int = 0)
    if val === nothing || val === missing
        print(io, "null")
    elseif val isa Bool
        print(io, val ? "true" : "false")
    elseif val isa Integer
        print(io, val)
    elseif val isa AbstractFloat
        if !isfinite(val)
            throw(ArgumentError("Cannot serialize non-finite float $val to JSON"))
        end
        print(io, repr(Float64(val)))
    elseif val isa Real
        fv = Float64(val)
        isfinite(fv) || throw(ArgumentError("Cannot serialize non-finite real $val to JSON"))
        print(io, repr(fv))
    elseif val isa Symbol
        _json_escape(io, String(val))
    elseif val isa AbstractString
        _json_escape(io, val)
    elseif val isa AbstractVector
        if isempty(val)
            print(io, "[]")
        else
            println(io, "[")
            n = length(val)
            for (i, item) in enumerate(val)
                print(io, " "^(indent + 2))
                _write_json(io, item, indent + 2)
                if i < n
                    println(io, ",")
                else
                    println(io)
                end
            end
            print(io, " "^indent, "]")
        end
    elseif val isa AbstractDict
        if isempty(val)
            print(io, "{}")
        else
            println(io, "{")
            ks = sort!(collect(keys(val)); by = string)
            n = length(ks)
            for (i, k) in enumerate(ks)
                print(io, " "^(indent + 2))
                _json_escape(io, string(k))
                print(io, ": ")
                _write_json(io, val[k], indent + 2)
                if i < n
                    println(io, ",")
                else
                    println(io)
                end
            end
            print(io, " "^indent, "}")
        end
    elseif val isa NamedTuple
        ks = keys(val)
        if isempty(ks)
            print(io, "{}")
        else
            println(io, "{")
            n = length(ks)
            for (i, k) in enumerate(ks)
                print(io, " "^(indent + 2))
                _json_escape(io, String(k))
                print(io, ": ")
                _write_json(io, getfield(val, k), indent + 2)
                if i < n
                    println(io, ",")
                else
                    println(io)
                end
            end
            print(io, " "^indent, "}")
        end
    else
        throw(ArgumentError("Unsupported JSON value type: $(typeof(val))"))
    end
end

function write_json_file(path::AbstractString, data)
    open(path, "w") do io
        _write_json(io, data, 0)
        println(io)
    end
end

# ---------------------------------------------------------------------------
# Metrics & statistics helpers (matching bench_perso.jl & MetabolismNetworkComputing)
# ---------------------------------------------------------------------------

function normalized_error(
    y::AbstractMatrix{Float64},
    ref::AbstractMatrix{Float64},
    scale::AbstractVector{Float64},
    target::Float64 = 1.0,
)::Float64
    n_rows, n_cols = size(y)
    @assert size(ref) == (n_rows, n_cols)
    @assert length(scale) == n_rows
    mx = 0.0
    @inbounds for j in 1:n_cols
        for i in 1:n_rows
            sc = scale[i]
            denom = target * (0.01 * sc + max(abs(ref[i, j]), sc))
            e = abs(y[i, j] - ref[i, j]) / denom
            if e > mx
                mx = e
            end
        end
    end
    return mx
end

function max_relative_error(
    y::AbstractMatrix{Float64},
    ref::AbstractMatrix{Float64},
    scale::AbstractVector{Float64},
)::Float64
    n_rows, n_cols = size(y)
    @assert size(ref) == (n_rows, n_cols)
    @assert length(scale) == n_rows
    mx = 0.0
    @inbounds for j in 1:n_cols
        for i in 1:n_rows
            e = abs(y[i, j] - ref[i, j]) / scale[i]
            if e > mx
                mx = e
            end
        end
    end
    return mx
end

function count_significant_negatives(y::AbstractMatrix{Float64}, scale::AbstractVector{Float64})::Int
    n_rows, n_cols = size(y)
    cnt = 0
    @inbounds for j in 1:n_cols
        for i in 1:n_rows
            if y[i, j] < -1e-12 * scale[i]
                cnt += 1
            end
        end
    end
    return cnt
end

function summarize_repeats(runs::Vector{Dict{String, Any}})
    secs = Float64[r["seconds"] for r in runs]
    perm = sortperm(secs)
    med_idx = perm[cld(length(perm), 2)]
    rep = copy(runs[med_idx])
    rep["all_seconds"] = secs
    rep["median_seconds"] = median(secs)
    q25, q75 = quantile(secs, [0.25, 0.75])
    rep["iqr_seconds"] = q75 - q25
    rep["repeats"] = length(runs)
    return rep
end

# ---------------------------------------------------------------------------
# Zero-allocation ODE RHS and Jacobian contraction wrappers
# ---------------------------------------------------------------------------

struct ModelODERHS!{F}
    S::SparseMatrixCSC{Float64, Int}
    flux!::F
    v_buf::Vector{Float64}
end

function (rf::ModelODERHS!)(du::AbstractVector, u::AbstractVector, p, t)
    rf.flux!(rf.v_buf, u)
    mul!(du, rf.S, rf.v_buf)
    return nothing
end

struct ModelODEJac!{U}
    S_nzval::Vector{Float64}
    G_buf::SparseMatrixCSC{Float64, Int}
    update!::U
    j_offsets::Vector{Int}
    pair_s::Vector{Int}
    pair_g::Vector{Int}
end

function (jf::ModelODEJac!)(J::SparseMatrixCSC{Float64, Int}, u::AbstractVector, p, t)
    jf.update!(jf.G_buf, u)
    gnz = jf.G_buf.nzval
    snz = jf.S_nzval
    jnz = J.nzval
    offs = jf.j_offsets
    ps = jf.pair_s
    pg = jf.pair_g
    @inbounds for pj in 1:nnz(J)
        acc = 0.0
        for q in offs[pj]:(offs[pj + 1] - 1)
            acc += snz[ps[q]] * gnz[pg[q]]
        end
        jnz[pj] = acc
    end
    return nothing
end

function build_zero_alloc_ode(m)
    S = copy(m.S)
    dropzeros!(S)
    n_states, n_rxns = size(S)
    G_tpl = m.flux_jac.template
    G_pat = SparseMatrixCSC{Float64, Int}(
        n_rxns, n_states, copy(G_tpl.colptr), copy(G_tpl.rowval), ones(nnz(G_tpl))
    )
    J_proto = abs.(S) * G_pat
    dropzeros!(J_proto)

    j_offsets = Vector{Int}(undef, nnz(J_proto) + 1)
    pair_s = Int[]
    pair_g = Int[]
    p_acc = 1
    for c in 1:n_states
        row_pairs = Dict{Int, Vector{Tuple{Int, Int}}}()
        for pg in G_tpl.colptr[c]:(G_tpl.colptr[c + 1] - 1)
            rxn = G_tpl.rowval[pg]
            for ps in S.colptr[rxn]:(S.colptr[rxn + 1] - 1)
                sp = S.rowval[ps]
                push!(get!(Vector{Tuple{Int, Int}}, row_pairs, sp), (ps, pg))
            end
        end
        for pj in J_proto.colptr[c]:(J_proto.colptr[c + 1] - 1)
            j_offsets[pj] = p_acc
            sp = J_proto.rowval[pj]
            for (ps, pg) in row_pairs[sp]
                push!(pair_s, ps)
                push!(pair_g, pg)
                p_acc += 1
            end
        end
    end
    j_offsets[nnz(J_proto) + 1] = p_acc

    ode_rhs! = ModelODERHS!(S, m.flux!, zeros(n_rxns))
    ode_jac! = ModelODEJac!(S.nzval, copy(G_tpl), m.flux_jac.update!, j_offsets, pair_s, pair_g)
    return S, J_proto, ode_rhs!, ode_jac!
end

function verify_zero_alloc_wrappers(m, S, J_proto, ode_rhs!, ode_jac!)
    n_states, n_rxns = size(S)
    y_test = max.(m.y0, 1e-12)
    v = zeros(n_rxns)
    m.flux!(v, y_test)
    alloc_flux = @allocated m.flux!(v, y_test)

    m.flux_jac(y_test)
    alloc_fj = @allocated m.flux_jac(y_test)

    du = zeros(n_states)
    ode_rhs!(du, y_test, nothing, 0.0)
    alloc_rhs = @allocated ode_rhs!(du, y_test, nothing, 0.0)

    J_buf = copy(J_proto)
    ode_jac!(J_buf, y_test, nothing, 0.0)
    alloc_jac = @allocated ode_jac!(J_buf, y_test, nothing, 0.0)

    G_exact = copy(m.flux_jac(y_test))
    ode_jac!(J_buf, y_test, nothing, 0.0)
    SG = S * G_exact
    jac_err = maximum(abs, J_buf - SG)
    @assert alloc_flux == 0 "flux! allocated $alloc_flux bytes for $(m.id)"
    @assert alloc_fj == 0 "flux_jac allocated $alloc_fj bytes for $(m.id)"
    @assert alloc_rhs == 0 "ode_rhs! allocated $alloc_rhs bytes for $(m.id)"
    @assert alloc_jac == 0 "ode_jac! allocated $alloc_jac bytes for $(m.id)"
    @assert jac_err <= 1e-10 * max(1.0, maximum(abs, SG)) "ODE Jacobian contraction error $jac_err for $(m.id)"

    return Dict{String, Any}(
        "flux_alloc_bytes" => alloc_flux,
        "flux_jac_alloc_bytes" => alloc_fj,
        "ode_rhs_alloc_bytes" => alloc_rhs,
        "ode_jac_alloc_bytes" => alloc_jac,
        "ode_jac_vs_SG_max_abs_err" => jac_err,
        "G_nnz" => nnz(G_exact),
        "J_nnz" => nnz(J_proto),
    )
end

# ---------------------------------------------------------------------------
# Time grid, reference trajectory, and per-species scaling
# ---------------------------------------------------------------------------

function build_time_grid(t_end::Float64)::Vector{Float64}
    t_lo = max(1e-9 * t_end, 1e-9)
    t_hi = 0.05 * t_end
    early = exp.(range(log(t_lo), log(t_hi); length = 30))
    late = collect(range(t_hi, t_end; length = 70))[2:end]
    times = Float64[0.0; early; late]
    @assert length(times) == 100
    @assert times[1] == 0.0
    @assert times[end] == t_end
    @assert all(diff(times) .> 0.0)
    return times
end

function compute_reference_and_scale(m, ode_fn, times::Vector{Float64})
    n_states = size(m.S, 1)
    t_span = (times[1], times[end])
    use_klu = n_states > 64
    alg_rodas = use_klu ? Rodas5P(linsolve = KLUFactorization()) : Rodas5P()
    alg_fbdf = use_klu ? FBDF(linsolve = KLUFactorization()) : FBDF()

    # Pass 1 (coarse): abstol = 1e-18 prevents under-resolving picomolar trace species
    prob1 = ODEProblem(ode_fn, copy(m.y0), t_span)
    sol1 = DifferentialEquations.solve(
        prob1, alg_rodas;
        reltol = 1e-8, abstol = 1e-18, saveat = times, maxiters = 500_000,
    )
    @assert SciMLBase.successful_retcode(sol1) "Pass 1 reference failed for $(m.id): $(sol1.retcode)"
    u_coarse = reduce(hcat, sol1.u)
    scale = Float64[max(maximum(abs, view(u_coarse, i, :)), 1e-20) for i in 1:n_states]

    # Pass 2 (tight reference)
    prob2 = ODEProblem(ode_fn, copy(m.y0), t_span)
    sol2 = DifferentialEquations.solve(
        prob2, alg_rodas;
        reltol = 1e-11, abstol = 1e-14 .* scale, saveat = times, maxiters = 500_000,
    )
    @assert SciMLBase.successful_retcode(sol2) "Pass 2 reference failed for $(m.id): $(sol2.retcode)"
    ref = reduce(hcat, sol2.u)

    # Cross-check against FBDF
    prob_fbdf = ODEProblem(ode_fn, copy(m.y0), t_span)
    sol_fbdf = DifferentialEquations.solve(
        prob_fbdf, alg_fbdf;
        reltol = 1e-10, abstol = 1e-13 .* scale, saveat = times, maxiters = 500_000,
    )
    cross_err = if SciMLBase.successful_retcode(sol_fbdf) && length(sol_fbdf.u) == length(times)
        ref_fbdf = reduce(hcat, sol_fbdf.u)
        maximum(abs.(ref .- ref_fbdf) ./ scale)
    else
        nothing
    end

    return scale, ref, cross_err, string(sol2.retcode), string(sol_fbdf.retcode)
end

# ---------------------------------------------------------------------------
# 10% Linear-Solver Noise Immunity Test
# ---------------------------------------------------------------------------

function run_noise_immunity(m, scale::Vector{Float64})
    n_states, n_rxns = size(m.S)
    t_end = Float64(m.default_tspan[2])
    h_test = 1e-4 * t_end
    y_int = max.(m.y0, 1e-6 .* scale)

    rng_noise = MersenneTwister(777)
    hook = (z, _r, _f) -> z .* (1.0 .+ 0.10 .* randn(rng_noise, length(z)))

    sys_int = ReactionSystem(
        m.S, m.flux!, y_int, m.groups;
        dependencies = m.dependencies, flux_jac = m.flux_jac,
    )
    cfg = PERSOConfig(variant = :W3, schur_mode = :dense, schur_refine_steps = 0)
    solver = PERSOSolver(sys_int, scale; config = cfg, pools = m.pools, linear_solver_hook = hook)

    y_p1, step_info = step_fixed(solver, y_int, h_test)
    pool_denom = max(1e-20, maximum(abs, m.pools * y_int))
    E_pool_perso = maximum(abs, m.pools * (y_p1 .- y_int)) / pool_denom

    # Direct species-space contrast: dy_ss[f_active] = z_noisy
    ws = solver.ws
    _, G_full = PersoODE.evaluate!(ws.kap, solver.screen, y_int; need_kappa = true)
    PersoODE._select_partition!(ws.fg, solver, ws.kap, h_test, Int[])
    part, _ = PersoODE._build_partition!(solver, ws.fg)
    n_fast_active = length(part.f_active)

    E_pool_ss = 0.0
    if n_fast_active > 0
        G_act, J_act = PersoODE._eval_active_grad(solver, part, y_int, G_full)
        fac = PersoODE._factor_active(solver, J_act, G_act, part, h_test)
        v0 = zeros(n_rxns)
        m.flux!(v0, y_int)
        r_act = part.S_act_all * (h_test .* v0)
        z_exact = similar(r_act)
        if solver.dense_linalg
            ldiv!(z_exact, fac, r_act)
        else
            PersoODE.solve!(z_exact, fac, r_act)
        end
        z_noisy = hook(z_exact, r_act, part.f_active)
        dy_ss = zeros(n_states)
        dy_ss[part.f_active] .= z_noisy
        E_pool_ss = maximum(abs, m.pools * dy_ss) / pool_denom
    end

    immunity_factor = if n_fast_active == 0
        nothing
    elseif E_pool_perso == 0.0
        E_pool_ss / 1e-300
    else
        E_pool_ss / E_pool_perso
    end

    return Dict{String, Any}(
        "h_test" => h_test,
        "n_pools" => size(m.pools, 1),
        "n_fast_active" => n_fast_active,
        "alpha" => step_info.alpha,
        "tau" => step_info.tau,
        "E_pool_perso" => E_pool_perso,
        "E_pool_species_space" => E_pool_ss,
        "immunity_factor" => immunity_factor,
    )
end

# ---------------------------------------------------------------------------
# Per-model benchmark runner
# ---------------------------------------------------------------------------

function make_failed_record(spec, sec::Float64, reason::String; extra::Dict{String, Any} = Dict{String, Any}())
    rec = Dict{String, Any}(
        "id" => spec["id"],
        "kind" => spec["kind"],
        "y0_mode" => get(spec, "y0_mode", "raw"),
        "status" => "failed",
        "failure_reason" => reason,
        "seconds" => sec,
        "max_rel_err" => nothing,
        "C_1e-3" => nothing,
        "C_1e-5" => nothing,
        "E_pool" => nothing,
        "min_raw_output" => nothing,
        "significant_negative_count" => nothing,
    )
    merge!(rec, extra)
    return rec
end

function eval_trajectory_metrics(
    spec,
    y_mat::Matrix{Float64},
    y_init::Vector{Float64},
    ref::Matrix{Float64},
    scale::Vector{Float64},
    pools::AbstractMatrix{Float64},
    pool_buf::Matrix{Float64},
    y_diff::Matrix{Float64},
    sec::Float64,
    extra::Dict{String, Any},
)
    n_states, n_times = size(ref)
    pool_denom = max(1e-20, maximum(abs, pools * y_init))
    @inbounds for j in 1:n_times, i in 1:n_states
        y_diff[i, j] = y_mat[i, j] - y_init[i]
    end
    mul!(pool_buf, pools, y_diff)
    pool_err = maximum(abs, pool_buf) / pool_denom

    max_re = max_relative_error(y_mat, ref, scale)
    c1e3 = normalized_error(y_mat, ref, scale, 1e-3)
    c1e5 = normalized_error(y_mat, ref, scale, 1e-5)

    rec = Dict{String, Any}(
        "id" => spec["id"],
        "kind" => spec["kind"],
        "y0_mode" => get(spec, "y0_mode", "raw"),
        "status" => "ok",
        "failure_reason" => "",
        "seconds" => sec,
        "max_rel_err" => max_re,
        "C_1e-3" => c1e3,
        "C_1e-5" => c1e5,
        "E_pool" => pool_err,
        "min_raw_output" => minimum(y_mat),
        "significant_negative_count" => count_significant_negatives(y_mat, scale),
    )
    merge!(rec, extra)
    return rec
end

function benchmark_model(model_loader; repeats::Int = 5)
    t_load0 = time_ns()
    m = model_loader()
    load_sec = (time_ns() - t_load0) * 1e-9

    n_states, n_rxns = size(m.S)
    n_groups = length(m.groups)
    n_pools = size(m.pools, 1)
    t_end = Float64(m.default_tspan[2])

    S, J_proto, ode_rhs!, ode_jac! = build_zero_alloc_ode(m)
    wrapper_verif = verify_zero_alloc_wrappers(m, S, J_proto, ode_rhs!, ode_jac!)
    ode_fn = ODEFunction(ode_rhs!; jac = ode_jac!, jac_prototype = copy(J_proto))

    times = build_time_grid(t_end)
    scale, ref, cross_err, ref_rc, fbdf_rc = compute_reference_and_scale(m, ode_fn, times)

    n_zeros = count(==(0.0), m.y0)
    has_zeros = n_zeros > 0
    y0_raw = copy(m.y0)
    y0_trace = max.(m.y0, 1e-18 .* scale)

    @printf("\n=== Model %s (%s): n=%d, m=%d, groups=%d, pools=%d, t_end=%.1f, y0_zeros=%d ===\n",
            m.id, m.name, n_states, n_rxns, n_groups, n_pools, t_end, n_zeros)
    @printf("Zero-alloc verified (bytes: flux=%d, fj=%d, rhs=%d, jac=%d), ref cross-check max_rel_err=%s\n",
            wrapper_verif["flux_alloc_bytes"], wrapper_verif["flux_jac_alloc_bytes"],
            wrapper_verif["ode_rhs_alloc_bytes"], wrapper_verif["ode_jac_alloc_bytes"],
            cross_err === nothing ? "failed($fbdf_rc)" : @sprintf("%.3e", cross_err))
    flush(stdout)

    # 10% linear-solver noise immunity test
    noise_res = run_noise_immunity(m, scale)
    @printf("Noise immunity (10%%): n_fast_active=%d, E_pool_perso=%.3e, E_pool_ss=%.3e, factor=%s\n",
            noise_res["n_fast_active"], noise_res["E_pool_perso"], noise_res["E_pool_species_space"],
            noise_res["immunity_factor"] === nothing ? "n/a" : @sprintf("%.2e", noise_res["immunity_factor"]))
    flush(stdout)

    sys_raw = ReactionSystem(
        m.S, m.flux!, y0_raw, m.groups;
        dependencies = m.dependencies, flux_jac = m.flux_jac,
    )
    sys_trace = ReactionSystem(
        m.S, m.flux!, y0_trace, m.groups;
        dependencies = m.dependencies, flux_jac = m.flux_jac,
    )

    # Probe raw y0 for PERSO-W3 failure when y0 has zeros
    raw_w3_failed = false
    if has_zeros
        for rt in (1e-4, 1e-5)
            try
                s_probe = PERSOSolver(sys_raw, scale; config = PERSOConfig(variant = :W3, rtol = rt), pools = m.pools)
                PersoODE.solve(s_probe, times)
            catch err
                if err isa PERSOError
                    raw_w3_failed = true
                    break
                else
                    rethrow()
                end
            end
        end
    end

    # Build benchmark specs
    all_groups = collect(1:n_groups)
    use_klu = n_states > 64

    specs = Dict{String, Any}[
        Dict{String, Any}(
            "id" => "PERSO-W3-1e-04",
            "kind" => "perso",
            "y0_mode" => "raw",
            "sys" => sys_raw,
            "y0" => y0_raw,
            "cfg" => PERSOConfig(variant = :W3, rtol = 1e-4),
            "fixed_groups" => nothing,
        ),
        Dict{String, Any}(
            "id" => "PERSO-W3-1e-05",
            "kind" => "perso",
            "y0_mode" => "raw",
            "sys" => sys_raw,
            "y0" => y0_raw,
            "cfg" => PERSOConfig(variant = :W3, rtol = 1e-5),
            "fixed_groups" => nothing,
        ),
    ]

    if has_zeros && raw_w3_failed
        push!(specs,
            Dict{String, Any}(
                "id" => "PERSO-W3-trace-1e-04",
                "kind" => "perso",
                "y0_mode" => "trace",
                "sys" => sys_trace,
                "y0" => y0_trace,
                "cfg" => PERSOConfig(variant = :W3, rtol = 1e-4),
                "fixed_groups" => nothing,
            ),
            Dict{String, Any}(
                "id" => "PERSO-W3-trace-1e-05",
                "kind" => "perso",
                "y0_mode" => "trace",
                "sys" => sys_trace,
                "y0" => y0_trace,
                "cfg" => PERSOConfig(variant = :W3, rtol = 1e-5),
                "fixed_groups" => nothing,
            ),
        )
    end

    if n_states > 64
        sys_split = (has_zeros && raw_w3_failed) ? sys_trace : sys_raw
        y0_split = (has_zeros && raw_w3_failed) ? y0_trace : y0_raw
        split_mode = (has_zeros && raw_w3_failed) ? "trace" : "raw"
        push!(specs,
            Dict{String, Any}(
                "id" => "PERSO-W3-Sparse-1e-04",
                "kind" => "perso",
                "y0_mode" => split_mode,
                "sys" => sys_split,
                "y0" => y0_split,
                "cfg" => PERSOConfig(variant = :W3, rtol = 1e-4, schur_mode = :sparse),
                "fixed_groups" => nothing,
            ),
            Dict{String, Any}(
                "id" => "PERSO-W3-Unsplit-1e-04",
                "kind" => "perso",
                "y0_mode" => split_mode,
                "sys" => sys_split,
                "y0" => y0_split,
                "cfg" => PERSOConfig(variant = :W3, rtol = 1e-4),
                "fixed_groups" => all_groups,
            ),
        )
    end

    push!(specs,
        Dict{String, Any}(
            "id" => "PERSO-W2SA-1e-04",
            "kind" => "perso",
            "y0_mode" => "raw",
            "sys" => sys_raw,
            "y0" => y0_raw,
            "cfg" => PERSOConfig(variant = :W2SA, rtol = 1e-4),
            "fixed_groups" => nothing,
        ),
        Dict{String, Any}(
            "id" => "PERSO-W2-1e-04",
            "kind" => "perso",
            "y0_mode" => "raw",
            "sys" => sys_raw,
            "y0" => y0_raw,
            "cfg" => PERSOConfig(variant = :W2, rtol = 1e-4),
            "fixed_groups" => nothing,
        ),
    )

    for (alg_name, alg_ctor) in (
        ("FBDF", () -> use_klu ? FBDF(linsolve = KLUFactorization()) : FBDF()),
        ("QNDF", () -> use_klu ? QNDF(linsolve = KLUFactorization()) : QNDF()),
        ("Rodas5P", () -> use_klu ? Rodas5P(linsolve = KLUFactorization()) : Rodas5P()),
        ("ROS34PW2", () -> use_klu ? ROS34PW2(linsolve = KLUFactorization()) : ROS34PW2()),
    )
        for (rt_str, rt_val) in (("1e-05", 1e-5), ("1e-06", 1e-6))
            push!(specs, Dict{String, Any}(
                "id" => "$(alg_name)-$(rt_str)",
                "kind" => "ode",
                "y0_mode" => "raw",
                "y0" => y0_raw,
                "alg" => alg_ctor(),
                "rtol" => rt_val,
            ))
        end
    end

    pool_buf = Matrix{Float64}(undef, n_pools, length(times))
    y_diff = Matrix{Float64}(undef, n_states, length(times))

    function run_one(spec)
        if spec["kind"] == "perso"
            t0 = time_ns()
            try
                sol = PERSOSolver(
                    spec["sys"], scale;
                    config = spec["cfg"],
                    fixed_groups = spec["fixed_groups"],
                    pools = m.pools,
                )
                res = PersoODE.solve(sol, times)
                sec = (time_ns() - t0) * 1e-9
                st = res.stats
                extra = Dict{String, Any}(
                    "schur_setup_seconds" => st.schur_setup_seconds,
                    "solve_only_seconds" => st.total_seconds,
                    "accepted_steps" => st.accepted_steps,
                    "rejected_steps" => st.rejected_steps,
                    "clipping_count" => st.clipping_count,
                    "projection_count" => st.projection_count,
                    "split_coverage" => st.split_coverage,
                    "partition_switches" => st.partition_switches,
                    "controller_resets" => st.controller_resets,
                    "nfev" => st.nfev,
                    "njev" => st.njev,
                    "nlu" => st.nlu,
                    "negative_trial_failures" => st.negative_trial_failures,
                    "guarded_steps" => st.guarded_steps,
                )
                return eval_trajectory_metrics(
                    spec, res.u, spec["y0"], ref, scale, m.pools, pool_buf, y_diff, sec, extra
                )
            catch err
                sec = (time_ns() - t0) * 1e-9
                reason = err isa PERSOError ? err.msg : sprint(showerror, err)
                extra = if err isa PERSOError && err.stats !== nothing
                    st = err.stats
                    Dict{String, Any}(
                        "accepted_steps" => st.accepted_steps,
                        "rejected_steps" => st.rejected_steps,
                        "clipping_count" => st.clipping_count,
                        "projection_count" => st.projection_count,
                        "split_coverage" => st.split_coverage,
                        "partition_switches" => st.partition_switches,
                        "controller_resets" => st.controller_resets,
                        "nfev" => st.nfev,
                        "njev" => st.njev,
                        "nlu" => st.nlu,
                        "negative_trial_failures" => st.negative_trial_failures,
                        "guarded_steps" => st.guarded_steps,
                    )
                else
                    Dict{String, Any}()
                end
                return make_failed_record(spec, sec, reason; extra = extra)
            end
        else
            rtol_v = spec["rtol"]
            atol_v = (0.01 * rtol_v) .* scale
            t0 = time_ns()
            try
                prob = ODEProblem(ode_fn, copy(spec["y0"]), (times[1], times[end]))
                ode_sol = DifferentialEquations.solve(
                    prob, spec["alg"];
                    reltol = rtol_v, abstol = atol_v, saveat = times, maxiters = 200_000,
                )
                sec = (time_ns() - t0) * 1e-9
                extra = Dict{String, Any}(
                    "accepted_steps" => ode_sol.stats.naccept,
                    "rejected_steps" => ode_sol.stats.nreject,
                    "clipping_count" => 0,
                    "projection_count" => 0,
                    "split_coverage" => 0.0,
                    "partition_switches" => 0,
                    "controller_resets" => 0,
                    "nfev" => ode_sol.stats.nf,
                    "njev" => ode_sol.stats.njacs,
                    "nlu" => ode_sol.stats.nw,
                    "retcode" => string(ode_sol.retcode),
                )
                if !SciMLBase.successful_retcode(ode_sol) || length(ode_sol.u) != length(times)
                    return make_failed_record(
                        spec, sec, "retcode=$(ode_sol.retcode), saved=$(length(ode_sol.u))/$(length(times))";
                        extra = extra,
                    )
                end
                y_mat = reduce(hcat, ode_sol.u)
                return eval_trajectory_metrics(
                    spec, y_mat, spec["y0"], ref, scale, m.pools, pool_buf, y_diff, sec, extra
                )
            catch err
                sec = (time_ns() - t0) * 1e-9
                return make_failed_record(spec, sec, sprint(showerror, err))
            end
        end
    end

    rng = MersenneTwister(20261209 + hash(m.id))
    grouped = Dict{String, Vector{Dict{String, Any}}}(s["id"] => Dict{String, Any}[] for s in specs)
    repeat_cap = Dict{String, Int}()

    for rep in 0:repeats
        for idx in randperm(rng, length(specs))
            spec = specs[idx]
            sid = spec["id"]
            if rep >= 1 && haskey(repeat_cap, sid) && rep > repeat_cap[sid]
                continue
            end
            rec = run_one(spec)
            if rep == 0 && rec["seconds"] > 3.0
                repeat_cap[sid] = 2
            end
            if rep >= 1
                push!(grouped[sid], rec)
            end
            if rec["status"] == "ok"
                @printf("[%s rep=%d] %-24s %7.4fs acc=%4d(%2d) max_re=%.3e C3=%.3e E_pool=%.2e min=%.2e neg=%d\n",
                        m.id, rep, sid, rec["seconds"], rec["accepted_steps"], rec["rejected_steps"],
                        rec["max_rel_err"], rec["C_1e-3"], rec["E_pool"], rec["min_raw_output"],
                        rec["significant_negative_count"])
            else
                @printf("[%s rep=%d] %-24s %7.4fs FAILED: %s\n",
                        m.id, rep, sid, rec["seconds"], rec["failure_reason"])
            end
            flush(stdout)
        end
    end

    summary_rows = [summarize_repeats(grouped[s["id"]]) for s in specs]

    # Compute splitting speedup if n_states > 64
    splitting_summary = nothing
    if n_states > 64
        base_id = (has_zeros && raw_w3_failed) ? "PERSO-W3-trace-1e-04" : "PERSO-W3-1e-04"
        r_split = first(filter(r -> r["id"] == base_id, summary_rows))
        r_sparse = first(filter(r -> r["id"] == "PERSO-W3-Sparse-1e-04", summary_rows))
        r_unsplit = first(filter(r -> r["id"] == "PERSO-W3-Unsplit-1e-04", summary_rows))
        if r_split["status"] == "ok" && r_unsplit["status"] == "ok"
            splitting_summary = Dict{String, Any}(
                "split_id" => base_id,
                "split_median_seconds" => r_split["median_seconds"],
                "sparse_median_seconds" => r_sparse["status"] == "ok" ? r_sparse["median_seconds"] : nothing,
                "unsplit_median_seconds" => r_unsplit["median_seconds"],
                "dense_schur_speedup_vs_unsplit" => r_unsplit["median_seconds"] / r_split["median_seconds"],
                "sparse_schur_speedup_vs_unsplit" => r_sparse["status"] == "ok" ? (r_unsplit["median_seconds"] / r_sparse["median_seconds"]) : nothing,
            )
        end
    end

    return Dict{String, Any}(
        "id" => m.id,
        "name" => m.name,
        "dimensions" => Dict{String, Any}(
            "n_states" => n_states,
            "n_rxns" => n_rxns,
            "n_groups" => n_groups,
            "n_pools" => n_pools,
            "n_times" => length(times),
            "t_end" => t_end,
            "y0_zero_count" => n_zeros,
            "y0_min_positive" => minimum(filter(>(0.0), m.y0)),
            "y0_max" => maximum(m.y0),
            "scale_min" => minimum(scale),
            "scale_max" => maximum(scale),
        ),
        "load_seconds" => load_sec,
        "wrapper_verification" => wrapper_verif,
        "reference_verification" => Dict{String, Any}(
            "rodas5p_retcode" => ref_rc,
            "fbdf_retcode" => fbdf_rc,
            "ref_cross_check_max_rel_err" => cross_err,
        ),
        "noise_immunity_10pct" => noise_res,
        "splitting_summary" => splitting_summary,
        "results" => summary_rows,
    )
end

function main()
    t_start = time_ns()
    loaders = (
        load_BIOMD0000000061,
        load_BIOMD0000000070,
        load_BIOMD0000000335,
        load_BIOMD0000000049,
        load_BIOMD0000000667,
        load_POLLU,
    )

    model_results = Dict{String, Any}[]
    for loader in loaders
        push!(model_results, benchmark_model(loader; repeats = 5))
    end

    total_sec = (time_ns() - t_start) * 1e-9
    payload = Dict{String, Any}(
        "metadata" => Dict{String, Any}(
            "julia_version" => string(VERSION),
            "os" => string(Sys.KERNEL, "-", Sys.MACHINE),
            "cpu_threads" => Sys.CPU_THREADS,
            "blas_num_threads" => BLAS.get_num_threads(),
            "differential_equations_version" => string(pkgversion(DifferentialEquations)),
            "timestamp_utc" => Dates.format(now(UTC), dateformat"yyyy-mm-ddTHH:MM:SSZ"),
            "total_benchmark_seconds" => total_sec,
        ),
        "models" => model_results,
    )
    write_json_file(OUT_JSON, payload)
    @printf("\nSaved external models benchmark results to %s in %.2f s\n", OUT_JSON, total_sec)
end

main()
