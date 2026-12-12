# Zero-allocation pure-Julia loader for BioNetGen (.net) reaction-network models.

module _BNGLoader

using LinearAlgebra
using SparseArrays
using PersoODE: InPlaceFluxJacobian

const BNG_DIR = joinpath(@__DIR__, "models", "bng")

function _eval_bng_ast(node, params::Dict{String, Float64})::Float64
    if node isa Real
        return Float64(node)
    elseif node isa Symbol
        key = String(node)
        haskey(params, key) || error("Unknown BioNetGen parameter symbol: $key")
        return params[key]
    elseif node isa Expr && node.head === :call
        op = node.args[1]
        nargs = length(node.args) - 1
        if op === :+
            if nargs == 1
                return _eval_bng_ast(node.args[2], params)
            else
                acc = _eval_bng_ast(node.args[2], params)
                for k in 3:length(node.args)
                    acc += _eval_bng_ast(node.args[k], params)
                end
                return acc
            end
        elseif op === :-
            if nargs == 1
                return -_eval_bng_ast(node.args[2], params)
            elseif nargs == 2
                return _eval_bng_ast(node.args[2], params) - _eval_bng_ast(node.args[3], params)
            end
        elseif op === :*
            acc = _eval_bng_ast(node.args[2], params)
            for k in 3:length(node.args)
                acc *= _eval_bng_ast(node.args[k], params)
            end
            return acc
        elseif op === :/ && nargs == 2
            return _eval_bng_ast(node.args[2], params) / _eval_bng_ast(node.args[3], params)
        elseif op === :^ && nargs == 2
            return _eval_bng_ast(node.args[2], params) ^ _eval_bng_ast(node.args[3], params)
        end
    end
    error("Unsupported BioNetGen expression AST: $node")
end

function _eval_bng_expr(expr_str::AbstractString, params::Dict{String, Float64})::Float64
    ast = Meta.parse(strip(expr_str))
    return _eval_bng_ast(ast, params)
end

struct BNGFlux!
    k::Vector{Float64}
    r1::Vector{Int}
    r2::Vector{Int}
end

function (f!::BNGFlux!)(v::AbstractVector, y::AbstractVector)
    k = f!.k
    r1 = f!.r1
    r2 = f!.r2
    @inbounds for j in eachindex(k)
        i1 = r1[j]
        i2 = r2[j]
        if i1 == 0
            v[j] = k[j]
        elseif i2 == 0
            v[j] = k[j] * y[i1]
        else
            v[j] = k[j] * y[i1] * y[i2]
        end
    end
    return v
end

struct BNGJacUpdate!
    k::Vector{Float64}
    r1::Vector{Int}
    r2::Vector{Int}
    slot1::Vector{Int}
    slot2::Vector{Int}
end

function (u!::BNGJacUpdate!)(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nz = G.nzval
    k = u!.k
    r1 = u!.r1
    r2 = u!.r2
    s1 = u!.slot1
    s2 = u!.slot2
    @inbounds for j in eachindex(k)
        i1 = r1[j]
        i2 = r2[j]
        if i1 == 0
            continue
        elseif i2 == 0
            nz[s1[j]] = k[j]
        elseif i1 == i2
            nz[s1[j]] = 2.0 * k[j] * y[i1]
        else
            kj = k[j]
            nz[s1[j]] = kj * y[i2]
            nz[s2[j]] = kj * y[i1]
        end
    end
    return G
end

function _build_reversible_groups(S::SparseMatrixCSC{Float64, Int})::Vector{Vector{Int}}
    n_rxns = size(S, 2)
    colptr = S.colptr
    rowval = S.rowval
    nzval = S.nzval
    SigType = Vector{Tuple{Int, Float64}}
    waiting = Dict{SigType, Vector{Int}}()
    groups = Vector{Int}[]
    for j in 1:n_rxns
        p0 = colptr[j]
        p1 = colptr[j + 1] - 1
        sig = SigType(undef, p1 - p0 + 1)
        neg_sig = SigType(undef, p1 - p0 + 1)
        for (idx, p) in enumerate(p0:p1)
            r = rowval[p]
            v = nzval[p]
            sig[idx] = (r, v)
            neg_sig[idx] = (r, -v)
        end
        stack = get(waiting, neg_sig, nothing)
        if stack !== nothing && !isempty(stack)
            partner = pop!(stack)
            push!(groups, partner < j ? Int[partner, j] : Int[j, partner])
        else
            push!(get!(Vector{Int}, waiting, sig), j)
        end
    end
    for stack in values(waiting)
        for j in stack
            push!(groups, Int[j])
        end
    end
    sort!(groups; by = first)
    return groups
end

function _extract_moiety_pools(species_names::Vector{String}, S::SparseMatrixCSC{Float64, Int})
    n_states = length(species_names)
    mol_counts = Dict{String, Vector{Float64}}()
    for (i, sp) in enumerate(species_names)
        sp_clean = replace(sp, r"^@[^:]+::" => "")
        for m in eachmatch(r"(?:^|\.)([A-Za-z_][A-Za-z0-9_]*)\(", sp_clean)
            mol = String(m.captures[1])
            vec = get!(mol_counts, mol) do
                zeros(Float64, n_states)
            end
            vec[i] += 1.0
        end
    end
    pool_rows = Vector{Float64}[]
    pool_names = String[]
    for mol in sort!(collect(keys(mol_counts)))
        vec = mol_counts[mol]
        any(>(0.0), vec) || continue
        res = transpose(S) * vec
        if isempty(res) || maximum(abs, res) == 0.0
            push!(pool_rows, vec)
            push!(pool_names, mol)
        end
    end
    pools = if isempty(pool_rows)
        zeros(Float64, 0, n_states)
    else
        permutedims(reduce(hcat, pool_rows))
    end
    return pools, pool_names
end

function load_bng_model(
    net_path::AbstractString,
    id::String,
    name::String,
    default_tspan::Tuple{Float64, Float64},
)
    params = Dict{String, Float64}()
    species_names = String[]
    y0_vals = Float64[]
    r1 = Int[]
    r2 = Int[]
    k_vals = Float64[]
    s_rows = Int[]
    s_cols = Int[]
    s_vals = Float64[]
    obs_groups = NamedTuple{(:name, :terms), Tuple{String, Vector{Tuple{Float64, Int}}}}[]

    in_blk = ""
    rxn_idx = 0
    for raw_line in eachline(net_path)
        s = strip(first(split(raw_line, '#'; limit = 2)))
        isempty(s) && continue
        if startswith(s, "begin ")
            in_blk = s
            continue
        elseif startswith(s, "end ")
            in_blk = ""
            continue
        end

        if in_blk == "begin parameters"
            toks = split(s)
            pname = String(toks[2])
            pexpr = join(@view(toks[3:end]), " ")
            params[pname] = _eval_bng_expr(pexpr, params)
        elseif in_blk == "begin species"
            toks = split(s)
            sidx = parse(Int, toks[1])
            sp_name = String(toks[2])
            !startswith(sp_name, "\$") || error("Fixed BioNetGen species unsupported: $sp_name")
            sidx == length(species_names) + 1 || error("Non-contiguous species index $sidx")
            y0_expr = join(@view(toks[3:end]), " ")
            push!(species_names, sp_name)
            push!(y0_vals, _eval_bng_expr(y0_expr, params))
        elseif in_blk == "begin reactions"
            toks = split(s)
            rxn_idx += 1
            rids = [parse(Int, x) for x in split(toks[2], ',') if parse(Int, x) > 0]
            pids = [parse(Int, x) for x in split(toks[3], ',') if parse(Int, x) > 0]
            length(rids) <= 2 || error("Reaction $rxn_idx has $(length(rids)) > 2 reactants (unsupported)")
            !(toks[4] in ("Ele", "Sat", "MM", "Hill")) || error("Typed rate keyword $(toks[4]) unsupported")
            rate_expr = join(@view(toks[4:end]), " ")
            push!(k_vals, _eval_bng_expr(rate_expr, params))
            push!(r1, length(rids) >= 1 ? rids[1] : 0)
            push!(r2, length(rids) >= 2 ? rids[2] : 0)

            net = Dict{Int, Float64}()
            for r in rids
                net[r] = get(net, r, 0.0) - 1.0
            end
            for p in pids
                net[p] = get(net, p, 0.0) + 1.0
            end
            for sp in sort!(collect(keys(net)))
                v = net[sp]
                if v != 0.0
                    push!(s_rows, sp)
                    push!(s_cols, rxn_idx)
                    push!(s_vals, v)
                end
            end
        elseif in_blk == "begin groups"
            toks = split(s)
            obs_name = String(toks[2])
            terms = Tuple{Float64, Int}[]
            for term in split(toks[3], ',')
                parts = split(term, '*')
                if length(parts) == 1
                    push!(terms, (1.0, parse(Int, parts[1])))
                elseif length(parts) == 2
                    push!(terms, (parse(Float64, parts[1]), parse(Int, parts[2])))
                else
                    error("Unsupported BioNetGen group term: $term")
                end
            end
            push!(obs_groups, (name = obs_name, terms = terms))
        end
    end

    n_states = length(species_names)
    n_rxns = rxn_idx
    S = sparse(s_rows, s_cols, s_vals, n_states, n_rxns)
    dropzeros!(S)

    dep_rows = Int[]
    dep_cols = Int[]
    sizehint!(dep_rows, 2 * n_rxns)
    sizehint!(dep_cols, 2 * n_rxns)
    for j in 1:n_rxns
        i1 = r1[j]
        i2 = r2[j]
        if i1 > 0
            push!(dep_rows, j)
            push!(dep_cols, i1)
            if i2 > 0 && i2 != i1
                push!(dep_rows, j)
                push!(dep_cols, i2)
            end
        end
    end
    dependencies = sparse(dep_rows, dep_cols, fill(true, length(dep_rows)), n_rxns, n_states)
    G_template = sparse(dep_rows, dep_cols, zeros(Float64, length(dep_rows)), n_rxns, n_states)

    # Precompute exact CSC nzval slot indices for zero-allocation Jacobian updates
    g_colptr = G_template.colptr
    g_rowval = G_template.rowval
    slot1 = zeros(Int, n_rxns)
    slot2 = zeros(Int, n_rxns)
    for j in 1:n_rxns
        i1 = r1[j]
        i2 = r2[j]
        if i1 > 0
            p0 = g_colptr[i1]
            p1 = g_colptr[i1 + 1] - 1
            off = searchsortedfirst(@view(g_rowval[p0:p1]), j)
            slot1[j] = p0 + off - 1
            @assert g_rowval[slot1[j]] == j
            if i2 > 0 && i2 != i1
                q0 = g_colptr[i2]
                q1 = g_colptr[i2 + 1] - 1
                off2 = searchsortedfirst(@view(g_rowval[q0:q1]), j)
                slot2[j] = q0 + off2 - 1
                @assert g_rowval[slot2[j]] == j
            end
        end
    end

    groups = _build_reversible_groups(S)
    pools, pool_names = _extract_moiety_pools(species_names, S)

    flux! = BNGFlux!(k_vals, r1, r2)
    jac_update! = BNGJacUpdate!(k_vals, r1, r2, slot1, slot2)
    flux_jac = InPlaceFluxJacobian(G_template, jac_update!)

    return (
        id = id,
        name = name,
        S = S,
        y0 = y0_vals,
        groups = groups,
        dependencies = dependencies,
        pools = pools,
        pool_names = pool_names,
        flux! = flux!,
        flux_jac = flux_jac,
        default_tspan = default_tspan,
        species_names = species_names,
        observables = obs_groups,
    )
end

function parse_bng_gdat(path::AbstractString)
    lines = readlines(path)
    header = split(strip(lines[1]))
    times = Float64[]
    cols = Vector{Float64}[]
    for _ in 1:(length(header) - 1)
        push!(cols, Float64[])
    end
    for line in @view(lines[2:end])
        s = strip(line)
        isempty(s) && continue
        vals = parse.(Float64, split(s))
        push!(times, vals[1])
        for k in 1:length(cols)
            push!(cols[k], vals[k + 1])
        end
    end
    mat = reduce(hcat, cols)
    return (names = String.(header[2:end]), t = times, values = mat)
end

function eval_bng_observables(observables, u_mat::AbstractMatrix{Float64})
    n_t = size(u_mat, 2)
    n_obs = length(observables)
    out = zeros(Float64, n_t, n_obs)
    @inbounds for (j, obs) in enumerate(observables)
        for (coeff, sid) in obs.terms
            for ti in 1:n_t
                out[ti, j] += coeff * u_mat[sid, ti]
            end
        end
    end
    return out
end

end # module _BNGLoader

load_egfr_net() = _BNGLoader.load_bng_model(
    joinpath(_BNGLoader.BNG_DIR, "egfr_net.net"),
    "egfr_net",
    "Blinov2006 EGFR Signaling (BioNetGen)",
    (0.0, 10.0),
)

load_BCR() = _BNGLoader.load_bng_model(
    joinpath(_BNGLoader.BNG_DIR, "bcr.net"),
    "BCR",
    "Barua2012 B-Cell Receptor Signaling (BioNetGen)",
    (0.0, 10_000.0),
)

load_fceri_gamma2() = _BNGLoader.load_bng_model(
    joinpath(_BNGLoader.BNG_DIR, "fceri_gamma2.net"),
    "fceri_gamma2",
    "Faeder2003 FceRI IgE Receptor Signaling (BioNetGen)",
    (0.0, 150.0),
)
