#!/usr/bin/env julia
#=
Comprehensive verification and benchmark suite for PersoODE.jl.

Run from the default Julia environment (which has DifferentialEquations installed):
    julia benchmarks/bench_perso.jl
=#

for _k in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS", "NUMEXPR_NUM_THREADS")
    ENV[_k] = "1"
end

const PERSO_ROOT = normpath(joinpath(@__DIR__, ".."))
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
using DifferentialEquations

const _LOADED_MODS = Dict(k.name => v for (k, v) in Base.loaded_modules)
const QNDF = _LOADED_MODS["OrdinaryDiffEqBDF"].QNDF
const ROS34PW2 = _LOADED_MODS["OrdinaryDiffEqRosenbrock"].ROS34PW2
const KLUFactorization = _LOADED_MODS["LinearSolve"].KLUFactorization

const DATA_DIR = joinpath(@__DIR__, "data", "kecoli457")
const OUT_JSON = joinpath(@__DIR__, "results_julia.json")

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
            ks = collect(keys(val))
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
# Metrics & statistics helpers (matching MetabolismNetworkComputing)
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
# 1. Zero-allocation k-ecoli457 loader, flux!, InPlaceFluxJacobian & ODE Jac
# ---------------------------------------------------------------------------

@inline function _fast_pow(y::T, o::Float64) where {T<:Number}
    if o == 1.0
        return y
    elseif o == 0.0
        return one(T)
    elseif o == 2.0
        return y * y
    else
        if T <: Real && y < zero(T) && !isinteger(o)
            throw(DomainError(y, "Negative concentration raised to fractional order $o"))
        end
        return y^o
    end
end

@inline function _fast_dpow(y::Float64, o::Float64)::Float64
    if o == 1.0
        return 1.0
    elseif o == 0.0
        return 0.0
    elseif o == 2.0
        return 2.0 * y
    else
        if y < 0.0 && !isinteger(o - 1.0)
            throw(DomainError(y, "Negative concentration in derivative of fractional order $o"))
        end
        return o * (y^(o - 1.0))
    end
end

struct KEcoliFlux
    k::Vector{Float64}
    idx1::Vector{Int}
    idx2::Vector{Int}
    ord1::Vector{Float64}
    ord2::Vector{Float64}
end

function (f::KEcoliFlux)(v::AbstractVector, y::AbstractVector)
    k = f.k
    idx1 = f.idx1
    idx2 = f.idx2
    ord1 = f.ord1
    ord2 = f.ord2
    @inbounds for r in eachindex(k)
        v[r] = k[r] * _fast_pow(y[idx1[r]], ord1[r]) * _fast_pow(y[idx2[r]], ord2[r])
    end
    return v
end

struct KEcoliFluxJacUpdater
    k::Vector{Float64}
    idx1::Vector{Int}
    idx2::Vector{Int}
    ord1::Vector{Float64}
    ord2::Vector{Float64}
    slot1_nzidx::Vector{Int}
    slot2_nzidx::Vector{Int}
end

function (u::KEcoliFluxJacUpdater)(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nz = G.nzval
    k = u.k
    idx1 = u.idx1
    idx2 = u.idx2
    ord1 = u.ord1
    ord2 = u.ord2
    s1 = u.slot1_nzidx
    s2 = u.slot2_nzidx
    @inbounds for r in eachindex(k)
        y1 = y[idx1[r]]
        y2 = y[idx2[r]]
        o1 = ord1[r]
        o2 = ord2[r]
        kr = k[r]
        p1 = _fast_pow(y1, o1)
        p2 = _fast_pow(y2, o2)
        j1 = s1[r]
        if j1 != 0
            nz[j1] = kr * _fast_dpow(y1, o1) * p2
        end
        j2 = s2[r]
        if j2 != 0
            nz[j2] = kr * p1 * _fast_dpow(y2, o2)
        end
    end
    return G
end

struct KEcoliODEJac!
    S_nzval::Vector{Float64}
    G_buf::SparseMatrixCSC{Float64, Int}
    updater::KEcoliFluxJacUpdater
    j_offsets::Vector{Int}
    pair_s::Vector{Int}
    pair_g::Vector{Int}
end

function (jf::KEcoliODEJac!)(J::SparseMatrixCSC{Float64, Int}, u::AbstractVector, p, t)
    jf.updater(jf.G_buf, u)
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

struct KEcoliODERHS!
    S::SparseMatrixCSC{Float64, Int}
    flux!::KEcoliFlux
    v_buf::Vector{Float64}
end

function (rf::KEcoliODERHS!)(du::AbstractVector, u::AbstractVector, p, t)
    rf.flux!(rf.v_buf, u)
    mul!(du, rf.S, rf.v_buf)
    return nothing
end

function _read_bin_vec(path::AbstractString, ::Type{T}, n::Int) where {T}
    vec = Vector{T}(undef, n)
    open(path, "r") do io
        read!(io, vec)
    end
    return vec
end

function _read_bin_mat(path::AbstractString, ::Type{T}, nrows::Int, ncols::Int) where {T}
    mat = Matrix{T}(undef, nrows, ncols)
    open(path, "r") do io
        read!(io, mat)
    end
    return mat
end

function _find_csc_slot(G::SparseMatrixCSC{Float64, Int}, r::Int, c::Int)::Int
    s = G.colptr[c]
    e = G.colptr[c + 1] - 1
    pos = searchsortedfirst(view(G.rowval, s:e), r)
    idx = s + pos - 1
    (idx <= e && G.rowval[idx] == r) || error("Missing entry ($r, $c) in G_template")
    return idx
end

function load_kecoli457(data_dir::AbstractString = DATA_DIR)
    manifest = Dict{String, Int}()
    for line in eachline(joinpath(data_dir, "manifest.txt"))
        s = strip(line)
        isempty(s) && continue
        k, v = split(s, '=', limit = 2)
        manifest[strip(k)] = parse(Int, strip(v))
    end

    n_states = manifest["n_states"]
    n_rxns = manifest["n_rxns"]
    n_groups = manifest["n_groups"]
    n_pools = manifest["n_pools"]
    n_net = manifest["n_net"]
    n_times = manifest["n_times"]
    S_nnz = manifest["S_nnz"]
    pools_nnz = manifest["pools_nnz"]
    net_map_nnz = manifest["net_map_nnz"]
    deps_nnz = manifest["dependencies_nnz"]

    S = SparseMatrixCSC{Float64, Int}(
        n_states,
        n_rxns,
        Int.(_read_bin_vec(joinpath(data_dir, "S_colptr.bin"), Int64, n_rxns + 1)),
        Int.(_read_bin_vec(joinpath(data_dir, "S_rowval.bin"), Int64, S_nnz)),
        _read_bin_vec(joinpath(data_dir, "S_nzval.bin"), Float64, S_nnz),
    )
    pools = SparseMatrixCSC{Float64, Int}(
        n_pools,
        n_states,
        Int.(_read_bin_vec(joinpath(data_dir, "pools_colptr.bin"), Int64, n_states + 1)),
        Int.(_read_bin_vec(joinpath(data_dir, "pools_rowval.bin"), Int64, pools_nnz)),
        _read_bin_vec(joinpath(data_dir, "pools_nzval.bin"), Float64, pools_nnz),
    )
    net_map = SparseMatrixCSC{Float64, Int}(
        n_net,
        n_rxns,
        Int.(_read_bin_vec(joinpath(data_dir, "net_map_colptr.bin"), Int64, n_rxns + 1)),
        Int.(_read_bin_vec(joinpath(data_dir, "net_map_rowval.bin"), Int64, net_map_nnz)),
        _read_bin_vec(joinpath(data_dir, "net_map_nzval.bin"), Float64, net_map_nnz),
    )
    deps_nz = _read_bin_vec(joinpath(data_dir, "dependencies_nzval.bin"), Float64, deps_nnz)
    dependencies = SparseMatrixCSC{Bool, Int}(
        n_rxns,
        n_states,
        Int.(_read_bin_vec(joinpath(data_dir, "dependencies_colptr.bin"), Int64, n_states + 1)),
        Int.(_read_bin_vec(joinpath(data_dir, "dependencies_rowval.bin"), Int64, deps_nnz)),
        Vector{Bool}(deps_nz .!= 0.0),
    )

    offsets = Int.(_read_bin_vec(joinpath(data_dir, "groups_offsets.bin"), Int64, n_groups + 1))
    grxns = Int.(_read_bin_vec(joinpath(data_dir, "groups_rxns.bin"), Int64, n_rxns))
    groups = [grxns[offsets[g]:(offsets[g + 1] - 1)] for g in 1:n_groups]

    k = _read_bin_vec(joinpath(data_dir, "k.bin"), Float64, n_rxns)
    y0 = _read_bin_vec(joinpath(data_dir, "y0.bin"), Float64, n_states)
    times = _read_bin_vec(joinpath(data_dir, "times.bin"), Float64, n_times)
    scale = _read_bin_vec(joinpath(data_dir, "scale.bin"), Float64, n_states)
    flux_scale = _read_bin_vec(joinpath(data_dir, "flux_scale.bin"), Float64, n_rxns)
    net_flux_scale = _read_bin_vec(joinpath(data_dir, "net_flux_scale.bin"), Float64, n_net)
    idx1 = Int.(_read_bin_vec(joinpath(data_dir, "indices_slot1.bin"), Int64, n_rxns))
    idx2 = Int.(_read_bin_vec(joinpath(data_dir, "indices_slot2.bin"), Int64, n_rxns))
    ord1 = _read_bin_vec(joinpath(data_dir, "orders_slot1.bin"), Float64, n_rxns)
    ord2 = _read_bin_vec(joinpath(data_dir, "orders_slot2.bin"), Float64, n_rxns)

    ref = _read_bin_mat(joinpath(data_dir, "ref.bin"), Float64, n_states, n_times)
    flux_ref = _read_bin_mat(joinpath(data_dir, "flux_ref.bin"), Float64, n_rxns, n_times)
    net_ref = _read_bin_mat(joinpath(data_dir, "net_ref.bin"), Float64, n_net, n_times)

    # Canonical 5239 x 3003 flux Jacobian template and flat nzval offsets
    g_rows = Int[]
    g_cols = Int[]
    sizehint!(g_rows, 2 * n_rxns)
    sizehint!(g_cols, 2 * n_rxns)
    for r in 1:n_rxns
        if ord1[r] > 0.0
            push!(g_rows, r)
            push!(g_cols, idx1[r])
        end
        if ord2[r] > 0.0
            push!(g_rows, r)
            push!(g_cols, idx2[r])
        end
    end
    G_template = sparse(g_rows, g_cols, ones(length(g_rows)), n_rxns, n_states)
    nnz(G_template) == length(g_rows) || error("Duplicate reactant slot entries in G_template")

    slot1_nzidx = Int[ord1[r] > 0.0 ? _find_csc_slot(G_template, r, idx1[r]) : 0 for r in 1:n_rxns]
    slot2_nzidx = Int[ord2[r] > 0.0 ? _find_csc_slot(G_template, r, idx2[r]) : 0 for r in 1:n_rxns]

    flux! = KEcoliFlux(k, idx1, idx2, ord1, ord2)
    jac_updater = KEcoliFluxJacUpdater(k, idx1, idx2, ord1, ord2, slot1_nzidx, slot2_nzidx)
    flux_jac = InPlaceFluxJacobian(G_template, jac_updater)
    sys = ReactionSystem(S, flux!, y0, groups; dependencies = dependencies, flux_jac = flux_jac)

    # Zero-allocation J = S * G sparsity pattern & flat contraction schedule for DifferentialEquations
    G_pat = SparseMatrixCSC{Float64, Int}(
        n_rxns, n_states, copy(G_template.colptr), copy(G_template.rowval), ones(nnz(G_template))
    )
    J_proto = abs.(S) * G_pat
    dropzeros!(J_proto)
    j_offsets = Vector{Int}(undef, nnz(J_proto) + 1)
    pair_s = Int[]
    pair_g = Int[]
    p_acc = 1
    for c in 1:n_states
        row_pairs = Dict{Int, Vector{Tuple{Int, Int}}}()
        for pg in G_template.colptr[c]:(G_template.colptr[c + 1] - 1)
            rxn = G_template.rowval[pg]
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

    ode_rhs! = KEcoliODERHS!(S, flux!, zeros(n_rxns))
    ode_jac! = KEcoliODEJac!(S.nzval, copy(G_template), jac_updater, j_offsets, pair_s, pair_g)

    return (
        n_states = n_states,
        n_rxns = n_rxns,
        n_groups = n_groups,
        n_pools = n_pools,
        n_net = n_net,
        n_times = n_times,
        S = S,
        pools = pools,
        net_map = net_map,
        dependencies = dependencies,
        groups = groups,
        k = k,
        y0 = y0,
        times = times,
        scale = scale,
        flux_scale = flux_scale,
        net_flux_scale = net_flux_scale,
        ref = ref,
        flux_ref = flux_ref,
        net_ref = net_ref,
        flux! = flux!,
        flux_jac = flux_jac,
        sys = sys,
        J_proto = J_proto,
        ode_rhs! = ode_rhs!,
        ode_jac! = ode_jac!,
    )
end

function verify_kecoli_loader(m)
    v = zeros(m.n_rxns)
    m.flux!(v, m.y0)
    alloc_flux = @allocated m.flux!(v, m.y0)

    m.flux_jac(m.y0)
    alloc_fj = @allocated m.flux_jac(m.y0)

    du = zeros(m.n_states)
    m.ode_rhs!(du, m.y0, nothing, 0.0)
    alloc_ode_rhs = @allocated m.ode_rhs!(du, m.y0, nothing, 0.0)

    J_buf = copy(m.J_proto)
    m.ode_jac!(J_buf, m.y0, nothing, 0.0)
    alloc_ode_jac = @allocated m.ode_jac!(J_buf, m.y0, nothing, 0.0)

    @assert alloc_flux == 0 "flux! allocated $alloc_flux bytes"
    @assert alloc_fj == 0 "flux_jac allocated $alloc_fj bytes"
    @assert alloc_ode_rhs == 0 "ode_rhs! allocated $alloc_ode_rhs bytes"
    @assert alloc_ode_jac == 0 "ode_jac! allocated $alloc_ode_jac bytes"

    rhs_y0 = m.S * v
    rhs_inf = norm(rhs_y0, Inf)
    flux_inf = norm(v, Inf)

    # Check flux Jacobian against central finite differences and complex-step on perturbed state
    y_test = m.y0 .+ 1e-3 .* collect(1:m.n_states) ./ m.n_states
    G_exact = copy(m.flux_jac(y_test))
    v_plus = zeros(m.n_rxns)
    v_minus = zeros(m.n_rxns)
    y_p = copy(y_test)
    eps_fd = 1e-6
    max_fd_abs = 0.0
    max_fd_rel = 0.0
    for j in 1:m.n_states
        s_p = G_exact.colptr[j]
        e_p = G_exact.colptr[j + 1] - 1
        s_p > e_p && continue
        h_fd = eps_fd * max(1.0, abs(y_test[j]))
        y_p[j] = y_test[j] + h_fd
        m.flux!(v_plus, y_p)
        y_p[j] = y_test[j] - h_fd
        m.flux!(v_minus, y_p)
        y_p[j] = y_test[j]
        for p in s_p:e_p
            r = G_exact.rowval[p]
            fd = (v_plus[r] - v_minus[r]) / (2.0 * h_fd)
            gval = G_exact.nzval[p]
            err = abs(gval - fd)
            rel = err / max(1.0, abs(gval))
            err > max_fd_abs && (max_fd_abs = err)
            rel > max_fd_rel && (max_fd_rel = rel)
        end
    end

    # Complex-step exact derivative verification (no subtractive cancellation)
    z_c = ComplexF64.(y_test)
    v_c = zeros(ComplexF64, m.n_rxns)
    max_cs_abs = 0.0
    max_cs_rel = 0.0
    for j in 1:m.n_states
        s_p = G_exact.colptr[j]
        e_p = G_exact.colptr[j + 1] - 1
        s_p > e_p && continue
        z_c[j] = ComplexF64(y_test[j], 1e-24)
        m.flux!(v_c, z_c)
        z_c[j] = ComplexF64(y_test[j], 0.0)
        for p in s_p:e_p
            r = G_exact.rowval[p]
            cs = imag(v_c[r]) * 1e24
            gval = G_exact.nzval[p]
            err = abs(gval - cs)
            rel = err / max(1.0, abs(gval))
            err > max_cs_abs && (max_cs_abs = err)
            rel > max_cs_rel && (max_cs_rel = rel)
        end
    end

    # Relative finite-diff check at small baseline (1e-6 eps_fd on O(1e8) entries gives ~8e-4 abs, ~7e-10 rel)
    @assert max_fd_rel < 1e-8 "Relative finite-diff error too large: $max_fd_rel"
    @assert max_cs_abs < 1e-6 "Complex-step Jacobian error too large: $max_cs_abs"

    # Also verify J_buf == S * G_exact
    m.ode_jac!(J_buf, y_test, nothing, 0.0)
    ode_jac_err = maximum(abs, J_buf - m.S * G_exact)
    @assert ode_jac_err < 1e-6 "ODE Jacobian contraction error: $ode_jac_err"

    # Verify DomainError guard on negative concentration with fractional power
    r_frac = findfirst(!isinteger, m.flux!.ord1)
    y_neg = copy(m.y0)
    y_neg[m.flux!.idx1[r_frac]] = -1e-6
    got_domain_error = false
    try
        m.flux!(v, y_neg)
    catch err
        got_domain_error = err isa DomainError
    end
    @assert got_domain_error "Expected DomainError on negative fractional-order reactant"

    return Dict{String, Any}(
        "flux_alloc_bytes" => alloc_flux,
        "flux_jac_alloc_bytes" => alloc_fj,
        "ode_rhs_alloc_bytes" => alloc_ode_rhs,
        "ode_jac_alloc_bytes" => alloc_ode_jac,
        "rhs_y0_inf_norm" => rhs_inf,
        "flux_y0_inf_norm" => flux_inf,
        "G_nnz" => nnz(G_exact),
        "J_nnz" => nnz(m.J_proto),
        "max_fd_abs_err" => max_fd_abs,
        "max_fd_rel_err" => max_fd_rel,
        "max_complex_step_abs_err" => max_cs_abs,
        "max_complex_step_rel_err" => max_cs_rel,
        "ode_jac_vs_SG_max_abs_err" => ode_jac_err,
        "negative_fractional_domain_error_guarded" => got_domain_error,
    )
end

# ---------------------------------------------------------------------------
# 2. Smooth Order Verification & 10% Linear-Solver Noise Immunity
# ---------------------------------------------------------------------------

function run_order_and_noise_immunity(m)
    # 2a. Smooth coupled nonlinear fast-slow order verification
    S_nl = sparse([-1.0 1.0 0.0 0.0; 1.0 -1.0 -1.0 1.0])
    flux_nl!(v, y) = begin
        x = y[1]; z = y[2]
        v[1] = 2.0 * x * (1.0 + 0.5 * z)
        v[2] = 1.3 * z * z
        v[3] = 0.8 * z / (0.3 + z)
        v[4] = 0.2 * (1.0 + 0.3 * x)
        v
    end
    G_nl_tpl = sparse([1, 4, 1, 2, 3], [1, 1, 2, 2, 2], ones(5), 4, 2)
    fj_nl = InPlaceFluxJacobian(G_nl_tpl, (G, y) -> begin
        x = y[1]; z = y[2]
        G[1, 1] = 2.0 * (1.0 + 0.5 * z)
        G[4, 1] = 0.06
        G[1, 2] = 1.0 * x
        G[2, 2] = 2.6 * z
        G[3, 2] = 0.24 / ((0.3 + z)^2)
        G
    end)
    y0_nl = [1.2, 0.7]
    deps_nl = sparse(Bool[true true; false true; false true; true false])
    sys_nl = ReactionSystem(S_nl, flux_nl!, y0_nl, [[1, 2], [3, 4]]; dependencies = deps_nl, flux_jac = fj_nl)

    v_tmp = zeros(4)
    prob_nl = ODEProblem((du, u, p, t) -> mul!(du, S_nl, flux_nl!(v_tmp, u)), y0_nl, (0.0, 0.5))
    ref_nl = DifferentialEquations.solve(prob_nl, Vern9(); reltol = 1e-13, abstol = 1e-15).u[end]

    order_rows = Dict{String, Any}[]
    step_counts = [16, 32, 64, 128]
    for (variant, kernel) in (
        (:W2, :auto), (:W2_Cayley, :auto), (:W2SA, :auto),
        (:W3, :auto), (:W3, :sigma2), (:W3, :none), (:W2, :none),
    )
        errs = Float64[]
        for n_st in step_counts
            sol = PERSOSolver(sys_nl, ones(2), PERSOConfig(variant = variant, positivity_kernel = kernel); fixed_groups = [1])
            res = integrate_fixed(sol, y0_nl, 0.0, 0.5, n_st; fixed_groups = [1])
            push!(errs, norm(res.u[:, end] - ref_nl))
        end
        slopes = [log2(errs[i] / errs[i + 1]) for i in 1:(length(errs) - 1)]
        push!(order_rows, Dict{String, Any}(
            "variant" => String(variant),
            "positivity_kernel" => String(kernel),
            "steps" => step_counts,
            "errors" => errs,
            "slopes" => slopes,
            "final_slope" => slopes[end],
        ))
    end

    # 2b. 10% linear-solver Gaussian noise immunity on k-ecoli457 (456 enzyme pools)
    rng_k = MersenneTwister(777)
    hook_k = (z, _r, _f) -> z .* (1.0 .+ 0.10 .* randn(rng_k, length(z)))
    cfg_k = PERSOConfig(variant = :W3, schur_mode = :dense, schur_refine_steps = 0)
    sol_k = PERSOSolver(m.sys, m.scale; config = cfg_k, pools = m.pools, linear_solver_hook = hook_k)
    y_k1, _ = step_fixed(sol_k, m.y0, 1e-4)
    pool_denom_k = max(1e-12, maximum(abs, m.pools * m.y0))
    perso_k_rel_drift = maximum(abs, m.pools * (y_k1 .- m.y0)) / pool_denom_k

    # Direct species-space update contrast: dy_ss[f_active] = z_noisy
    ws = sol_k.ws
    _, G_full = PersoODE.evaluate!(ws.kap, sol_k.screen, m.y0; need_kappa = true)
    PersoODE._select_partition!(ws.fg, sol_k, ws.kap, 1e-4, Int[])
    k_part, _ = PersoODE._build_partition!(sol_k, ws.fg)
    G_k_act, J_k_act = PersoODE._eval_active_grad(sol_k, k_part, m.y0, G_full)
    k_fac = PersoODE._factor_active(sol_k, J_k_act, G_k_act, k_part, 1e-4)
    v0 = zeros(m.n_rxns)
    m.flux!(v0, m.y0)
    r_k_act = k_part.S_act_all * (1e-4 .* v0)
    z_k_exact = similar(r_k_act)
    PersoODE.solve!(z_k_exact, k_fac, r_k_act)
    z_k_noisy = hook_k(z_k_exact, r_k_act, k_part.f_active)
    dy_k_ss = zeros(m.n_states)
    dy_k_ss[k_part.f_active] .= z_k_noisy
    ss_k_rel_drift = maximum(abs, m.pools * dy_k_ss) / pool_denom_k

    return Dict{String, Any}(
        "order_verification" => order_rows,
        "kecoli457_10pct_noise_immunity" => Dict{String, Any}(
            "h" => 1e-4,
            "n_pools" => m.n_pools,
            "n_fast_active" => length(k_part.f_active),
            "PERSO_W3_schur_refine_0_rel_drift" => perso_k_rel_drift,
            "species_space_state_update_rel_drift" => ss_k_rel_drift,
            "immunity_ratio" => ss_k_rel_drift / max(perso_k_rel_drift, 1e-300),
        ),
    )
end

# ---------------------------------------------------------------------------
# 3. Canonical Stiff & Positivity Suite (B0a ratio 1e6, B0b, Robertson [0, 1e4])
# ---------------------------------------------------------------------------

function _bench_interleaved(specs, run_fn, rng::AbstractRNG; repeats::Int = 5, label::String = "")
    grouped = Dict{String, Vector{Dict{String, Any}}}(s["id"] => Dict{String, Any}[] for s in specs)
    for rep in 0:repeats
        for idx in randperm(rng, length(specs))
            spec = specs[idx]
            rec = run_fn(spec)
            if rep >= 1
                push!(grouped[spec["id"]], rec)
            end
            @printf("[%s rep=%2d] %-24s %7.3f ms acc=%4d err=%.3e min=%.3e pool=%.2e\n",
                    label, rep, spec["id"], rec["seconds"] * 1000.0,
                    rec["accepted_steps"], rec["max_err"], rec["min_y"], rec["pool_err"])
            flush(stdout)
        end
    end
    return [summarize_repeats(grouped[s["id"]]) for s in specs]
end

function run_canonical_stiff(; repeats::Int = 5)
    rng = MersenneTwister(20261209)

    # --- 3a. B0a reversible linear chain at ratio = 1e6, t in [0, 1] ---
    ratio = 1e6
    S_b0a = sparse([-1.0 1.0 0.0 0.0; 1.0 -1.0 -1.0 1.0; 0.0 0.0 1.0 -1.0])
    G_b0a = sparse([3.0 * ratio 0.0 0.0; 0.0 2.0 * ratio 0.0; 0.0 0.4 0.0; 0.0 0.0 0.2])
    flux_b0a!(v, y) = mul!(v, G_b0a, y)
    fj_b0a = InPlaceFluxJacobian(copy(G_b0a), (G, y) -> G)
    deps_b0a = sparse(G_b0a .!= 0.0)
    mat_b0a = Matrix(S_b0a * G_b0a)
    E_b0a = exp(mat_b0a * 1.0)
    pools_b0a = ones(1, 3)

    b0a_cases = Dict{String, Any}()
    for (init_name, y0) in (("fast_equilibrium", [0.36, 0.54, 0.1]), ("far_positive", [1.0, 1e-18, 1e-18]))
        sys_b0a = ReactionSystem(S_b0a, flux_b0a!, y0, [[1, 2], [3, 4]]; dependencies = deps_b0a, flux_jac = fj_b0a)
        ref_end = E_b0a * y0
        ref_net = 3.0 * ratio * ref_end[1] - 2.0 * ratio * ref_end[2]
        v_buf = zeros(4)
        rhs_b0a! = (du, u, p, t) -> (flux_b0a!(v_buf, u); mul!(du, S_b0a, v_buf); nothing)
        jac_b0a! = (J, u, p, t) -> (copyto!(J, mat_b0a); nothing)
        ode_fn_b0a = ODEFunction(rhs_b0a!; jac = jac_b0a!, jac_prototype = copy(mat_b0a))

        specs = [
            Dict{String, Any}("id" => "PERSO-W2", "kind" => "perso", "variant" => :W2, "rtol" => 1e-4),
            Dict{String, Any}("id" => "PERSO-W2SA", "kind" => "perso", "variant" => :W2SA, "rtol" => 1e-4),
            Dict{String, Any}("id" => "PERSO-W3", "kind" => "perso", "variant" => :W3, "rtol" => 1e-4),
            Dict{String, Any}("id" => "ROS34PW2", "kind" => "ode", "alg" => ROS34PW2(), "rtol" => 1e-4),
            Dict{String, Any}("id" => "Rodas5P", "kind" => "ode", "alg" => Rodas5P(), "rtol" => 1e-4),
            Dict{String, Any}("id" => "FBDF", "kind" => "ode", "alg" => FBDF(), "rtol" => 1e-4),
            Dict{String, Any}("id" => "QNDF", "kind" => "ode", "alg" => QNDF(), "rtol" => 1e-4),
        ]

        res = _bench_interleaved(specs, spec -> begin
            if spec["kind"] == "perso"
                t0 = time_ns()
                sol = PERSOSolver(sys_b0a, ones(3), PERSOConfig(variant = spec["variant"], rtol = spec["rtol"]); fixed_groups = [1], pools = pools_b0a)
                out = PersoODE.solve(sol, [0.0, 1.0])
                sec = (time_ns() - t0) * 1e-9
                y_end = out.u[:, end]
                net_end = 3.0 * ratio * y_end[1] - 2.0 * ratio * y_end[2]
                return Dict{String, Any}(
                    "id" => spec["id"],
                    "seconds" => sec,
                    "accepted_steps" => out.stats.accepted_steps,
                    "rejected_steps" => out.stats.rejected_steps,
                    "nfev" => out.stats.nfev,
                    "max_err" => maximum(abs, y_end .- ref_end),
                    "fast_net_flux_err" => abs(net_end - ref_net),
                    "min_y" => minimum(out.u),
                    "pool_err" => out.stats.max_committed_pool_error,
                    "clipping_count" => out.stats.clipping_count,
                    "projection_count" => out.stats.projection_count,
                )
            else
                rtol_v = spec["rtol"]
                t0 = time_ns()
                prob = ODEProblem(ode_fn_b0a, copy(y0), (0.0, 1.0))
                ode_sol = DifferentialEquations.solve(prob, spec["alg"]; reltol = rtol_v, abstol = 0.01 * rtol_v)
                sec = (time_ns() - t0) * 1e-9
                y_mat = reduce(hcat, ode_sol.u)
                y_end = y_mat[:, end]
                net_end = 3.0 * ratio * y_end[1] - 2.0 * ratio * y_end[2]
                return Dict{String, Any}(
                    "id" => spec["id"],
                    "seconds" => sec,
                    "accepted_steps" => ode_sol.stats.naccept,
                    "rejected_steps" => ode_sol.stats.nreject,
                    "nfev" => ode_sol.stats.nf,
                    "max_err" => maximum(abs, y_end .- ref_end),
                    "fast_net_flux_err" => abs(net_end - ref_net),
                    "min_y" => minimum(y_mat),
                    "pool_err" => maximum(abs, pools_b0a * (y_mat .- y0)),
                    "retcode" => string(ode_sol.retcode),
                )
            end
        end, rng; repeats = repeats, label = "B0a-$init_name")
        b0a_cases[init_name] = res
    end

    # Fixed 64-step B0a reference check (fast_equilibrium & far_positive)
    b0a_fixed64 = Dict{String, Any}[]
    for (init_name, y0) in (("fast_equilibrium", [0.36, 0.54, 0.1]), ("far_positive", [1.0, 1e-18, 1e-18]))
        sys_b0a = ReactionSystem(S_b0a, flux_b0a!, y0, [[1, 2], [3, 4]]; dependencies = deps_b0a, flux_jac = fj_b0a)
        ref_end = E_b0a * y0
        ref_net = 3.0 * ratio * ref_end[1] - 2.0 * ratio * ref_end[2]
        for variant in (:W2, :W2SA, :W3)
            sol = PERSOSolver(sys_b0a, ones(3), PERSOConfig(variant = variant); fixed_groups = [1])
            try
                res = integrate_fixed(sol, y0, 0.0, 1.0, 64; fixed_groups = [1])
                y_end = res.u[:, end]
                push!(b0a_fixed64, Dict{String, Any}(
                    "initial" => init_name,
                    "variant" => String(variant),
                    "status" => "ok",
                    "endpoint_error" => maximum(abs, y_end .- ref_end),
                    "fast_net_flux_error" => abs((3.0 * ratio * y_end[1] - 2.0 * ratio * y_end[2]) - ref_net),
                    "min_y" => minimum(res.u),
                ))
            catch err
                push!(b0a_fixed64, Dict{String, Any}(
                    "initial" => init_name,
                    "variant" => String(variant),
                    "status" => "failed",
                    "reason" => sprint(showerror, err),
                ))
            end
        end
    end

    # --- 3b. B0b dual-pool enzyme kinetics, t in [0, 1.0] ---
    S_b0b = sparse([-1.0 1.0 1.0; -1.0 1.0 0.0; 1.0 -1.0 -1.0; 0.0 0.0 1.0])
    y0_b0b = [0.2, 1.3, 1e-18, 0.1]
    flux_b0b!(v, y) = begin
        v[1] = 4e4 * y[1] * y[2]
        v[2] = 2e4 * y[3]
        v[3] = 0.7 * y[3]
        v
    end
    G_b0b_tpl = sparse([1, 1, 2, 3], [1, 2, 3, 3], ones(4), 3, 4)
    fj_b0b = InPlaceFluxJacobian(G_b0b_tpl, (G, y) -> begin
        G[1, 1] = 4e4 * y[2]
        G[1, 2] = 4e4 * y[1]
        G[2, 3] = 2e4
        G[3, 3] = 0.7
        G
    end)
    deps_b0b = sparse(Bool[true true false false; false false true false; false false true false])
    pools_b0b = [1.0 0.0 1.0 0.0; 0.0 1.0 1.0 1.0]
    sys_b0b = ReactionSystem(S_b0b, flux_b0b!, y0_b0b, [[1, 2], [3]]; dependencies = deps_b0b, flux_jac = fj_b0b)

    v_b0b = zeros(3)
    rhs_b0b! = (du, u, p, t) -> (flux_b0b!(v_b0b, u); mul!(du, S_b0b, v_b0b); nothing)
    J_b0b_tpl = zeros(4, 4)
    jac_b0b! = (J, u, p, t) -> begin
        G = fj_b0b(u)
        mul!(J, S_b0b, G)
        nothing
    end
    ode_fn_b0b = ODEFunction(rhs_b0b!; jac = jac_b0b!, jac_prototype = copy(J_b0b_tpl))
    b0b_times = [0.0; 10.0 .^ range(-6, 0; length = 24)]
    ref_b0b_sol = DifferentialEquations.solve(
        ODEProblem(ode_fn_b0b, copy(y0_b0b), (0.0, 1.0)),
        Rodas5P();
        reltol = 1e-12,
        abstol = 1e-14,
        saveat = b0b_times,
    )
    ref_b0b = reduce(hcat, ref_b0b_sol.u)

    specs_b0b = [
        Dict{String, Any}("id" => "PERSO-W2", "kind" => "perso", "variant" => :W2, "rtol" => 1e-4),
        Dict{String, Any}("id" => "PERSO-W2SA", "kind" => "perso", "variant" => :W2SA, "rtol" => 1e-4),
        Dict{String, Any}("id" => "PERSO-W3", "kind" => "perso", "variant" => :W3, "rtol" => 1e-4),
        Dict{String, Any}("id" => "ROS34PW2", "kind" => "ode", "alg" => ROS34PW2(), "rtol" => 1e-4),
        Dict{String, Any}("id" => "Rodas5P", "kind" => "ode", "alg" => Rodas5P(), "rtol" => 1e-4),
        Dict{String, Any}("id" => "FBDF", "kind" => "ode", "alg" => FBDF(), "rtol" => 1e-4),
        Dict{String, Any}("id" => "QNDF", "kind" => "ode", "alg" => QNDF(), "rtol" => 1e-4),
    ]
    b0b_adaptive = _bench_interleaved(specs_b0b, spec -> begin
        if spec["kind"] == "perso"
            t0 = time_ns()
            sol = PERSOSolver(sys_b0b, ones(4), PERSOConfig(variant = spec["variant"], rtol = spec["rtol"]); fixed_groups = [1], pools = pools_b0b)
            out = PersoODE.solve(sol, b0b_times)
            sec = (time_ns() - t0) * 1e-9
            return Dict{String, Any}(
                "id" => spec["id"],
                "seconds" => sec,
                "accepted_steps" => out.stats.accepted_steps,
                "rejected_steps" => out.stats.rejected_steps,
                "nfev" => out.stats.nfev,
                "max_err" => maximum(abs, out.u .- ref_b0b),
                "min_y" => out.stats.min_output,
                "pool_err" => maximum(abs, pools_b0b * (out.u .- y0_b0b)),
                "clipping_count" => out.stats.clipping_count,
                "projection_count" => out.stats.projection_count,
            )
        else
            rtol_v = spec["rtol"]
            t0 = time_ns()
            prob = ODEProblem(ode_fn_b0b, copy(y0_b0b), (0.0, 1.0))
            ode_sol = DifferentialEquations.solve(prob, spec["alg"]; reltol = rtol_v, abstol = 0.01 * rtol_v, saveat = b0b_times)
            sec = (time_ns() - t0) * 1e-9
            y_mat = reduce(hcat, ode_sol.u)
            return Dict{String, Any}(
                "id" => spec["id"],
                "seconds" => sec,
                "accepted_steps" => ode_sol.stats.naccept,
                "rejected_steps" => ode_sol.stats.nreject,
                "nfev" => ode_sol.stats.nf,
                "max_err" => maximum(abs, y_mat .- ref_b0b),
                "min_y" => minimum(y_mat),
                "pool_err" => maximum(abs, pools_b0b * (y_mat .- y0_b0b)),
                "retcode" => string(ode_sol.retcode),
            )
        end
    end, rng; repeats = repeats, label = "B0b")

    # B0b extreme macro-step positivity stress test
    b0b_macro = Dict{String, Any}[]
    for h in (0.1, 1.0, 10.0, 100.0)
        y_unth, _ = step_fixed(
            PERSOSolver(sys_b0b, ones(4), PERSOConfig(variant = :W2, positivity_kernel = :none); fixed_groups = [1], pools = pools_b0b),
            y0_b0b, h,
        )
        row = Dict{String, Any}(
            "h" => h,
            "W2_unthrottled" => Dict{String, Any}(
                "min_y" => minimum(y_unth),
                "pool_err" => maximum(abs, pools_b0b * (y_unth .- y0_b0b)),
            ),
        )
        for variant in (:W2, :W2SA, :W3)
            y_p, res_p = step_fixed(
                PERSOSolver(sys_b0b, ones(4), PERSOConfig(variant = variant); fixed_groups = [1], pools = pools_b0b),
                y0_b0b, h,
            )
            row["PERSO-$variant"] = Dict{String, Any}(
                "min_y" => minimum(y_p),
                "pool_err" => maximum(abs, pools_b0b * (y_p .- y0_b0b)),
                "alpha" => res_p.alpha,
                "tau" => res_p.tau,
            )
        end
        push!(b0b_macro, row)
    end

    # --- 3c. Robertson [0, 1e4] ---
    S_rob = sparse([-1.0 1.0 0.0; 1.0 -1.0 -1.0; 0.0 0.0 1.0])
    y0_rob_pos = [1.0, 1e-18, 1e-18]
    y0_rob_zero = [1.0, 0.0, 0.0]
    rob_scale = [1.0, 1e-4, 1.0]
    flux_rob!(v, y) = begin
        v[1] = 0.04 * y[1]
        v[2] = 1e4 * y[2] * y[3]
        v[3] = 3e7 * (y[2] * y[2])
        v
    end
    G_rob_tpl = sparse([1, 2, 3, 2], [1, 2, 2, 3], ones(4), 3, 3)
    fj_rob = InPlaceFluxJacobian(G_rob_tpl, (G, y) -> begin
        G[1, 1] = 0.04
        G[2, 2] = 1e4 * y[3]
        G[3, 2] = 6e7 * y[2]
        G[2, 3] = 1e4 * y[2]
        G
    end)
    deps_rob = sparse(Bool[true false false; false true true; false true false])
    pools_rob = ones(1, 3)
    sys_rob_pos = ReactionSystem(S_rob, flux_rob!, y0_rob_pos, [[1], [2], [3]]; dependencies = deps_rob, flux_jac = fj_rob)
    sys_rob_zero = ReactionSystem(S_rob, flux_rob!, y0_rob_zero, [[1], [2], [3]]; dependencies = deps_rob, flux_jac = fj_rob)

    rob_times = [0.0; 10.0 .^ range(-5, 4; length = 25)]
    v_rob = zeros(3)
    rhs_rob! = (du, u, p, t) -> (flux_rob!(v_rob, u); mul!(du, S_rob, v_rob); nothing)
    J_rob_tpl = zeros(3, 3)
    jac_rob! = (J, u, p, t) -> (mul!(J, S_rob, fj_rob(u)); nothing)
    ode_fn_rob = ODEFunction(rhs_rob!; jac = jac_rob!, jac_prototype = copy(J_rob_tpl))

    ref_rob_pos = reduce(hcat, DifferentialEquations.solve(
        ODEProblem(ode_fn_rob, copy(y0_rob_pos), (0.0, 1e4)), Rodas5P();
        reltol = 1e-12, abstol = 1e-15 .* rob_scale, saveat = rob_times,
    ).u)
    ref_rob_zero = reduce(hcat, DifferentialEquations.solve(
        ODEProblem(ode_fn_rob, copy(y0_rob_zero), (0.0, 1e4)), Rodas5P();
        reltol = 1e-12, abstol = 1e-15 .* rob_scale, saveat = rob_times,
    ).u)

    specs_rob = [
        Dict{String, Any}("id" => "PERSO-W2(y0=[1,0,0])", "kind" => "perso", "variant" => :W2, "rtol" => 1e-4, "sys" => sys_rob_zero, "ref" => ref_rob_zero, "y0" => y0_rob_zero),
        Dict{String, Any}("id" => "PERSO-W2SA(y0=[1,0,0])", "kind" => "perso", "variant" => :W2SA, "rtol" => 1e-4, "sys" => sys_rob_zero, "ref" => ref_rob_zero, "y0" => y0_rob_zero),
        Dict{String, Any}("id" => "PERSO-W3(y0=pos)", "kind" => "perso", "variant" => :W3, "rtol" => 1e-5, "sys" => sys_rob_pos, "ref" => ref_rob_pos, "y0" => y0_rob_pos),
        Dict{String, Any}("id" => "ROS34PW2-1e-5", "kind" => "ode", "alg" => ROS34PW2(), "rtol" => 1e-5, "ref" => ref_rob_pos, "y0" => y0_rob_pos),
        Dict{String, Any}("id" => "Rodas5P-1e-5", "kind" => "ode", "alg" => Rodas5P(), "rtol" => 1e-5, "ref" => ref_rob_pos, "y0" => y0_rob_pos),
        Dict{String, Any}("id" => "FBDF-1e-5", "kind" => "ode", "alg" => FBDF(), "rtol" => 1e-5, "ref" => ref_rob_pos, "y0" => y0_rob_pos),
        Dict{String, Any}("id" => "QNDF-1e-5", "kind" => "ode", "alg" => QNDF(), "rtol" => 1e-5, "ref" => ref_rob_pos, "y0" => y0_rob_pos),
    ]
    rob_adaptive = _bench_interleaved(specs_rob, spec -> begin
        if spec["kind"] == "perso"
            t0 = time_ns()
            sol = PERSOSolver(spec["sys"], rob_scale, PERSOConfig(variant = spec["variant"], rtol = spec["rtol"]); pools = pools_rob)
            out = PersoODE.solve(sol, rob_times)
            sec = (time_ns() - t0) * 1e-9
            return Dict{String, Any}(
                "id" => spec["id"],
                "seconds" => sec,
                "accepted_steps" => out.stats.accepted_steps,
                "rejected_steps" => out.stats.rejected_steps,
                "nfev" => out.stats.nfev,
                "max_err" => maximum(abs.(out.u .- spec["ref"]) ./ rob_scale),
                "min_y" => out.stats.min_output,
                "pool_err" => out.stats.max_committed_pool_error,
                "clipping_count" => out.stats.clipping_count,
                "projection_count" => out.stats.projection_count,
            )
        else
            rtol_v = spec["rtol"]
            y0_v = spec["y0"]
            t0 = time_ns()
            prob = ODEProblem(ode_fn_rob, copy(y0_v), (0.0, 1e4))
            ode_sol = DifferentialEquations.solve(prob, spec["alg"]; reltol = rtol_v, abstol = 0.01 * rtol_v .* rob_scale, saveat = rob_times)
            sec = (time_ns() - t0) * 1e-9
            y_mat = reduce(hcat, ode_sol.u)
            return Dict{String, Any}(
                "id" => spec["id"],
                "seconds" => sec,
                "accepted_steps" => ode_sol.stats.naccept,
                "rejected_steps" => ode_sol.stats.nreject,
                "nfev" => ode_sol.stats.nf,
                "max_err" => maximum(abs.(y_mat .- spec["ref"]) ./ rob_scale),
                "min_y" => minimum(y_mat),
                "pool_err" => maximum(abs, sum(y_mat; dims = 1) .- sum(y0_v)),
                "retcode" => string(ode_sol.retcode),
            )
        end
    end, rng; repeats = repeats, label = "Robertson")

    # Robertson macro-step positivity stress test
    rob_macro = Dict{String, Any}[]
    for h in (0.1, 1.0, 100.0)
        y_unth, _ = step_fixed(
            PERSOSolver(sys_rob_pos, rob_scale, PERSOConfig(variant = :W2, positivity_kernel = :none); fixed_groups = [2, 3]),
            y0_rob_pos, h,
        )
        row = Dict{String, Any}(
            "h" => h,
            "W2_unthrottled_min_y" => minimum(y_unth),
        )
        for variant in (:W2, :W2SA, :W3)
            y_r, _ = step_fixed(
                PERSOSolver(sys_rob_pos, rob_scale, PERSOConfig(variant = variant); fixed_groups = [2, 3]),
                y0_rob_pos, h,
            )
            row["PERSO-$variant"] = Dict{String, Any}(
                "min_y" => minimum(y_r),
                "mass_err" => abs(sum(y_r) - sum(y0_rob_pos)),
            )
        end
        push!(rob_macro, row)
    end

    return Dict{String, Any}(
        "B0a_ratio_1e6_adaptive" => b0a_cases,
        "B0a_ratio_1e6_fixed64" => b0a_fixed64,
        "B0b_adaptive" => b0b_adaptive,
        "B0b_macro_steps" => b0b_macro,
        "Robertson_adaptive" => rob_adaptive,
        "Robertson_macro_steps" => rob_macro,
    )
end

# ---------------------------------------------------------------------------
# 4. Full 3003-state k-ecoli457 Benchmark (1 warmup + 5 interleaved repeats)
# ---------------------------------------------------------------------------

function benchmark_kecoli457(m; repeats::Int = 5)
    pool_denom = max(1e-12, maximum(abs, m.pools * m.y0))
    all_groups = collect(1:m.n_groups)
    ode_fn = ODEFunction(m.ode_rhs!; jac = m.ode_jac!, jac_prototype = copy(m.J_proto))

    specs = Dict{String, Any}[
        Dict{String, Any}(
            "id" => "PERSO-W3-Dense-1e-03",
            "kind" => "perso",
            "cfg" => PERSOConfig(variant = :W3, target = 1e-3, rtol = 2.5e-7, schur_mode = :dense, schur_refine_steps = 0),
            "fixed_groups" => nothing,
        ),
        Dict{String, Any}(
            "id" => "PERSO-W3-Sparse-1e-03",
            "kind" => "perso",
            "cfg" => PERSOConfig(variant = :W3, target = 1e-3, rtol = 2.5e-7, schur_mode = :sparse, schur_refine_steps = 0),
            "fixed_groups" => nothing,
        ),
        Dict{String, Any}(
            "id" => "PERSO-W3-Dense-1e-05",
            "kind" => "perso",
            "cfg" => PERSOConfig(variant = :W3, target = 1e-5, rtol = 1.5e-7, schur_mode = :dense, schur_refine_steps = 0),
            "fixed_groups" => nothing,
        ),
        Dict{String, Any}(
            "id" => "PERSO-W3-Unsplit-1e-03",
            "kind" => "perso",
            "cfg" => PERSOConfig(variant = :W3, target = 1e-3, rtol = 2.5e-7, schur_mode = :dense, schur_refine_steps = 0),
            "fixed_groups" => all_groups,
        ),
        Dict{String, Any}(
            "id" => "PERSO-W2-Dense-1e-04rtol",
            "kind" => "perso",
            "cfg" => PERSOConfig(variant = :W2, target = 1e-3, rtol = 1e-4, schur_mode = :dense, schur_refine_steps = 0),
            "fixed_groups" => nothing,
        ),
        Dict{String, Any}(
            "id" => "FBDF-KLU-1e-07",
            "kind" => "ode",
            "alg" => FBDF(linsolve = KLUFactorization()),
            "rtol" => 1e-7,
        ),
        Dict{String, Any}(
            "id" => "FBDF-KLU-1e-08",
            "kind" => "ode",
            "alg" => FBDF(linsolve = KLUFactorization()),
            "rtol" => 1e-8,
        ),
        Dict{String, Any}(
            "id" => "QNDF-KLU-1e-07",
            "kind" => "ode",
            "alg" => QNDF(linsolve = KLUFactorization()),
            "rtol" => 1e-7,
        ),
        Dict{String, Any}(
            "id" => "QNDF-KLU-1e-08",
            "kind" => "ode",
            "alg" => QNDF(linsolve = KLUFactorization()),
            "rtol" => 1e-8,
        ),
        Dict{String, Any}(
            "id" => "Rodas5P-KLU-1e-07",
            "kind" => "ode",
            "alg" => Rodas5P(linsolve = KLUFactorization()),
            "rtol" => 1e-7,
        ),
        Dict{String, Any}(
            "id" => "ROS34PW2-KLU-1e-07",
            "kind" => "ode",
            "alg" => ROS34PW2(linsolve = KLUFactorization()),
            "rtol" => 1e-7,
        ),
    ]

    fl_buf = Matrix{Float64}(undef, m.n_rxns, m.n_times)
    nf_buf = Matrix{Float64}(undef, m.n_net, m.n_times)
    pool_buf = Matrix{Float64}(undef, m.n_pools, m.n_times)
    y_diff = Matrix{Float64}(undef, m.n_states, m.n_times)

    function eval_metrics(spec, y_mat::Matrix{Float64}, sec::Float64, extra::Dict{String, Any})
        for j in 1:m.n_times
            m.flux!(view(fl_buf, :, j), view(y_mat, :, j))
        end
        mul!(nf_buf, m.net_map, fl_buf)
        @inbounds for j in 1:m.n_times, i in 1:m.n_states
            y_diff[i, j] = y_mat[i, j] - m.y0[i]
        end
        mul!(pool_buf, m.pools, y_diff)
        pool_err = maximum(abs, pool_buf) / pool_denom

        rec = Dict{String, Any}(
            "id" => spec["id"],
            "seconds" => sec,
            "C_1e-3" => normalized_error(y_mat, m.ref, m.scale, 1e-3),
            "C_1e-5" => normalized_error(y_mat, m.ref, m.scale, 1e-5),
            "F_1e-3" => normalized_error(fl_buf, m.flux_ref, m.flux_scale, 1e-3),
            "F_1e-5" => normalized_error(fl_buf, m.flux_ref, m.flux_scale, 1e-5),
            "Net_1e-2" => normalized_error(nf_buf, m.net_ref, m.net_flux_scale, 1e-2),
            "Net_1e-3" => normalized_error(nf_buf, m.net_ref, m.net_flux_scale, 1e-3),
            "E_pool" => pool_err,
            "min_raw_output" => minimum(y_mat),
            "significant_negative_count" => count_significant_negatives(y_mat, m.scale),
        )
        merge!(rec, extra)
        return rec
    end

    function run_one(spec)
        if spec["kind"] == "perso"
            t0 = time_ns()
            sol = PERSOSolver(m.sys, m.scale; config = spec["cfg"], fixed_groups = spec["fixed_groups"], pools = m.pools)
            res = PersoODE.solve(sol, m.times)
            sec = (time_ns() - t0) * 1e-9
            st = res.stats
            extra = Dict{String, Any}(
                "schur_setup_seconds" => st.schur_setup_seconds,
                "solve_only_seconds" => st.total_seconds,
                "classification_seconds" => st.classification_seconds,
                "partition_seconds" => st.partition_seconds,
                "jacobian_seconds" => st.jacobian_seconds,
                "lu_seconds" => st.lu_seconds,
                "solve_seconds" => st.solve_seconds,
                "flux_seconds" => st.flux_seconds,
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
            )
            return eval_metrics(spec, res.u, sec, extra)
        else
            rtol_v = spec["rtol"]
            atol_v = (0.01 * rtol_v) .* m.scale
            t0 = time_ns()
            prob = ODEProblem(ode_fn, copy(m.y0), (m.times[1], m.times[end]))
            ode_sol = DifferentialEquations.solve(prob, spec["alg"]; reltol = rtol_v, abstol = atol_v, saveat = m.times)
            sec = (time_ns() - t0) * 1e-9
            y_mat = reduce(hcat, ode_sol.u)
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
            return eval_metrics(spec, y_mat, sec, extra)
        end
    end

    # Warmup + adaptive repeat cap if any ODE baseline exceeds 15s on warmup
    rng = MersenneTwister(20261210)
    grouped = Dict{String, Vector{Dict{String, Any}}}(s["id"] => Dict{String, Any}[] for s in specs)
    slow_cap = Dict{String, Int}()

    for rep in 0:repeats
        for idx in randperm(rng, length(specs))
            spec = specs[idx]
            sid = spec["id"]
            if rep >= 1 && haskey(slow_cap, sid) && rep > slow_cap[sid]
                continue
            end
            rec = run_one(spec)
            if rep == 0 && spec["kind"] == "ode" && rec["seconds"] > 15.0
                slow_cap[sid] = 1
            end
            if rep >= 1
                push!(grouped[sid], rec)
            end
            @printf("[k-ecoli rep=%2d] %-26s %7.4fs acc=%4d(%2d) C=(%.4f,%.4f) Net_1e-3=%.4f E_pool=%.2e min=%.2e\n",
                    rep, sid, rec["seconds"], rec["accepted_steps"], rec["rejected_steps"],
                    rec["C_1e-3"], rec["C_1e-5"], rec["Net_1e-3"], rec["E_pool"], rec["min_raw_output"])
            flush(stdout)
        end
    end

    return Dict{String, Any}(
        "model" => "k-ecoli457",
        "dimensions" => Dict{String, Any}(
            "n_states" => m.n_states,
            "n_rxns" => m.n_rxns,
            "n_groups" => m.n_groups,
            "n_pools" => m.n_pools,
            "n_net" => m.n_net,
            "n_times" => m.n_times,
        ),
        "results" => [summarize_repeats(grouped[s["id"]]) for s in specs],
    )
end

function main()
    t_start = time_ns()
    println("=== 1. Loading & Verifying Zero-Allocation k-ecoli457 Model ===")
    flush(stdout)
    t_load0 = time_ns()
    m = load_kecoli457()
    load_sec = (time_ns() - t_load0) * 1e-9
    loader_verif = verify_kecoli_loader(m)
    loader_verif["load_seconds"] = load_sec
    println("Loader verification passed: flux_alloc=$(loader_verif["flux_alloc_bytes"])B, fj_alloc=$(loader_verif["flux_jac_alloc_bytes"])B, rhs_alloc=$(loader_verif["ode_rhs_alloc_bytes"])B, jac_alloc=$(loader_verif["ode_jac_alloc_bytes"])B, max_cs_abs=$(loader_verif["max_complex_step_abs_err"])")
    flush(stdout)

    println("=== 2. Order Verification & 10% Linear-Solver Noise Immunity on k-ecoli457 ===")
    flush(stdout)
    verif = run_order_and_noise_immunity(m)
    ni = verif["kecoli457_10pct_noise_immunity"]
    println("10% noise on k-ecoli457: PERSO-W3 rel drift = $(ni["PERSO_W3_schur_refine_0_rel_drift"]) vs species-space = $(ni["species_space_state_update_rel_drift"])")
    flush(stdout)

    println("=== 3. Canonical Stiff & Positivity Suite (B0a ratio 1e6, B0b, Robertson [0, 1e4]) ===")
    flush(stdout)
    canonical = run_canonical_stiff(repeats = 5)

    println("=== 4. Full 3003-state k-ecoli457 Benchmark (1 warmup + 5 interleaved repeats) ===")
    flush(stdout)
    kecoli = benchmark_kecoli457(m; repeats = 5)

    total_sec = (time_ns() - t_start) * 1e-9
    results = Dict{String, Any}(
        "metadata" => Dict{String, Any}(
            "julia_version" => string(VERSION),
            "os" => string(Sys.KERNEL, "-", Sys.MACHINE),
            "cpu_threads" => Sys.CPU_THREADS,
            "blas_num_threads" => BLAS.get_num_threads(),
            "differential_equations_version" => string(pkgversion(DifferentialEquations)),
            "timestamp_utc" => Dates.format(now(UTC), dateformat"yyyy-mm-ddTHH:MM:SSZ"),
            "total_benchmark_seconds" => total_sec,
        ),
        "kecoli_loader_verification" => loader_verif,
        "verification" => verif,
        "canonical_stiff" => canonical,
        "kecoli457" => kecoli,
    )
    write_json_file(OUT_JSON, results)
    @printf("Saved Julia benchmark results to %s in %.2f s\n", OUT_JSON, total_sec)
end

main()
