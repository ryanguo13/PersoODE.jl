"""Core zero-allocation PERSO solver engine (`PERSOSolver`, `step_fixed`, `integrate_fixed`, `integrate`, `solve`)."""

# 4-point and 8-point Gauss-Legendre nodes and weights on [-1, 1] (verified to full Float64 precision).
const _GL4_NODES = (
    -0.8611363115940526,
    -0.33998104358485626,
    0.33998104358485626,
    0.8611363115940526,
)
const _GL4_WEIGHTS = (
    0.34785484513745385,
    0.6521451548625461,
    0.6521451548625461,
    0.34785484513745385,
)

const _GL8_NODES = (
    -0.9602898564975363,
    -0.7966664774136267,
    -0.525532409916329,
    -0.1834346424956498,
    0.1834346424956498,
    0.525532409916329,
    0.7966664774136267,
    0.9602898564975363,
)
const _GL8_WEIGHTS = (
    0.10122853629037626,
    0.22238103445337448,
    0.31370664587788727,
    0.362683783378362,
    0.362683783378362,
    0.31370664587788727,
    0.22238103445337448,
    0.10122853629037626,
)

const _W2SA_TABLEAU = make_perso_tableau(:W2SA)

"""Cached fast/slow reaction-group partition with preallocated active pullback buffers."""
struct PartitionEntry{M<:AbstractMatrix{Float64}}
    groups_list::Vector{Int}
    f_cols::Vector{Int}
    s_cols::Vector{Int}
    f_active::Vector{Int}
    S_F_act::M
    S_F_act_t::Union{Nothing, M}
    S_act_all::M
    desc::Union{Nothing, SchurDescriptor}
    is_split::Bool
    r_act::Vector{Float64}
    z_act::Vector{Float64}
    dxi_pull::Vector{Float64}
    u_pull::Vector{Float64}
    G_F_act_dense::Matrix{Float64}
    J_F_act_dense::Matrix{Float64}
    W_act_dense::Matrix{Float64}
end

"""Preallocated step and adaptive-loop workspace buffers for `PERSOSolver`."""
struct PERSOWorkspace
    w0::Vector{Float64}
    w1::Vector{Float64}
    w_all::Vector{Float64}
    f0::Vector{Float64}
    f_i::Vector{Float64}
    dxi_all::Matrix{Float64}
    u_act::Matrix{Float64}
    Xi_i::Vector{Float64}
    dY_i::Vector{Float64}
    Y_i::Vector{Float64}
    dxi_i::Vector{Float64}
    xi_raw::Vector{Float64}
    dy_raw::Vector{Float64}
    dy_guarded::Vector{Float64}
    y_cand::Vector{Float64}
    err_vec::Vector{Float64}
    dy2::Vector{Float64}
    y_lin::Vector{Float64}
    bub::Vector{Float64}
    kap::Vector{Float64}
    sc_err::Vector{Float64}
    atol::Vector{Float64}
    snap_y::Vector{Float64}
    snap_w0::Vector{Float64}
    snap_fg::Vector{Int}
    fg::Vector{Int}
    fg_try::Vector{Int}
    lu_fg::Vector{Int}
    prev_mask::Vector{Bool}
    slow_mask::Vector{Bool}
    z_c::Vector{ComplexF64}
    v_c::Vector{ComplexF64}
    row_map::Vector{Int}
    gl_xs::Matrix{Float64}
    gl_x::Vector{Float64}
    gl_v::Vector{Float64}
    wS_led::Vector{Float64}
    initial::Vector{Float64}
    initial_pool::Vector{Float64}
    pool_tmp::Vector{Float64}
end

function PERSOWorkspace(n_states::Int, n_rxns::Int, s_stages::Int, n_groups::Int, n_pools::Int)
    return PERSOWorkspace(
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Matrix{Float64}(undef, n_rxns, s_stages),
        Matrix{Float64}(undef, n_states, s_stages),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_groups),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_rxns),
        Int[],
        Int[],
        Int[],
        Int[],
        falses(n_groups) |> Vector{Bool},
        falses(n_groups) |> Vector{Bool},
        Vector{ComplexF64}(undef, n_states),
        Vector{ComplexF64}(undef, n_rxns),
        zeros(Int, n_rxns),
        Matrix{Float64}(undef, n_states, 8),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_rxns),
        Vector{Float64}(undef, n_states),
        Vector{Float64}(undef, n_pools),
        Vector{Float64}(undef, n_pools),
    )
end

"""Single-step history-free Push-Through Extent-Resolvent Stoichiometric Operator."""
struct PERSOSolver{M<:AbstractMatrix{Float64}, FType}
    system::ReactionSystem
    flux!::Any
    flux_jac::Any
    jac_template::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    jac_update!::Any
    scale::Vector{Float64}
    config::PERSOConfig
    tableau::PERSOTableau
    order::Int
    S::SparseMatrixCSC{Float64, Int}
    S_dense::Union{Nothing, Matrix{Float64}}
    S_mat::M
    n_states::Int
    n_rxns::Int
    groups::Vector{Vector{Int}}
    n_groups::Int
    fixed::Union{Nothing, Vector{Int}}
    pools::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    weights::Union{Nothing, Vector{Float64}}
    linear_solver_hook::Any
    dense_linalg::Bool
    screen::FastGroupScreen
    block_schur::Union{Nothing, StructuralBlockSchur}
    schur_setup_seconds::Float64
    kernel_order::Int
    components::Union{Nothing, Vector{Tuple{Vector{Int}, Vector{Int}}}}
    part_cache::Dict{Vector{Int}, PartitionEntry{M}}
    ws::PERSOWorkspace
    function PERSOSolver{M, FType}(
        @nospecialize(system::ReactionSystem),
        @nospecialize(flux!),
        @nospecialize(flux_jac),
        jac_template::Union{Nothing, SparseMatrixCSC{Float64, Int}},
        @nospecialize(jac_update!),
        scale::Vector{Float64},
        config::PERSOConfig,
        tableau::PERSOTableau,
        order::Int,
        S::SparseMatrixCSC{Float64, Int},
        S_dense::Union{Nothing, Matrix{Float64}},
        S_mat::M,
        n_states::Int,
        n_rxns::Int,
        groups::Vector{Vector{Int}},
        n_groups::Int,
        fixed::Union{Nothing, Vector{Int}},
        pools::Union{Nothing, SparseMatrixCSC{Float64, Int}},
        weights::Union{Nothing, Vector{Float64}},
        @nospecialize(linear_solver_hook),
        dense_linalg::Bool,
        screen::FastGroupScreen,
        block_schur::Union{Nothing, StructuralBlockSchur},
        schur_setup_seconds::Float64,
        kernel_order::Int,
        components::Union{Nothing, Vector{Tuple{Vector{Int}, Vector{Int}}}},
        part_cache::Dict{Vector{Int}, PartitionEntry{M}},
        ws::PERSOWorkspace,
    ) where {M<:AbstractMatrix{Float64}, FType}
        return new{M, FType}(
            system, flux!, flux_jac, jac_template, jac_update!,
            scale, config, tableau, order, S, S_dense, S_mat,
            n_states, n_rxns, groups, n_groups, fixed, pools, weights,
            linear_solver_hook, dense_linalg, screen, block_schur,
            schur_setup_seconds, kernel_order, components, part_cache, ws,
        )
    end
end

function _validate_fixed_groups(fixed_groups, n_groups::Int)::Union{Nothing, Vector{Int}}
    fixed_groups === nothing && return nothing
    if fixed_groups isa AbstractArray && ndims(fixed_groups) != 1
        throw(ArgumentError("Invalid fast group indices"))
    end
    chosen = Int[]
    for g in fixed_groups
        g isa Integer || throw(ArgumentError("Invalid fast group indices"))
        gi = Int(g)
        (1 <= gi <= n_groups) || throw(ArgumentError("Invalid fast group indices"))
        push!(chosen, gi)
    end
    allunique(chosen) || throw(ArgumentError("Invalid fast group indices"))
    return chosen
end

# Generated kernels and user callbacks are reused. Updates with internal
# workspaces (e.g. colored AD) specialize this hook to isolate their scratch.
_solver_jacobian_update(@nospecialize(update!)) = update!

function _prepare_system(@nospecialize(system::ReactionSystem))
    jac = system.flux_jac
    dependencies = system.dependencies
    if jac isa InPlaceFluxJacobian
        # The solver and its screen share one private matrix. Preserve any
        # constant entries that the update function leaves untouched.
        jac = InPlaceFluxJacobian(copy(jac.template), _solver_jacobian_update(jac.update!))
    elseif jac === nothing
        ext = Base.get_extension(@__MODULE__, :PersoODESparseADExt)
        ext === nothing && return system
        jac = ext.prepare_jacobian(system)
        # Traced regulators can affect rates without appearing in stoichiometry.
        G = jac.template
        pattern = SparseMatrixCSC(size(G)..., copy(G.colptr), copy(G.rowval), fill(true, nnz(G)))
        dependencies = dependencies .| pattern
    else
        return system
    end
    return ReactionSystem(system.S, system.flux!, jac, system.y0, system.groups,
                          dependencies, system.time_dependent, system.pools)
end

function PERSOSolver(
    @nospecialize(system::ReactionSystem),
    scale::AbstractVector{<:Real};
    config::PERSOConfig = PERSOConfig(),
    @nospecialize(fixed_groups = nothing),
    @nospecialize(pools = system.pools),
    @nospecialize(ledger_weights = nothing),
    @nospecialize(linear_solver_hook = nothing),
)
    if system.time_dependent
        throw(ArgumentError("Autonomous flows only; time-dependent models are excluded"))
    end

    S = copy(system.S)
    dropzeros!(S)
    n_states, n_rxns = size(S)
    n_states >= 1 || throw(ArgumentError("System must have at least 1 state"))

    scale_vec = scale isa Vector{Float64} ? copy(scale) : Float64.(collect(scale))
    if n_states != length(system.y0) ||
       length(scale_vec) != n_states ||
       !all(x -> isfinite(x) && x > 0.0, scale_vec)
        throw(ArgumentError("Invalid dimensions or species scales"))
    end

    system = _prepare_system(system)
    groups = [copy(g) for g in system.groups]
    n_groups = length(groups)
    fixed = _validate_fixed_groups(fixed_groups, n_groups)

    pools_sp = if pools === nothing
        nothing
    else
        p = pools isa SparseMatrixCSC{Float64, Int} ? copy(pools) : sparse(Float64.(pools))
        dropzeros!(p)
        if size(p, 2) != n_states || !all(isfinite, nonzeros(p))
            throw(ArgumentError("Invalid invariant pool dimensions or values"))
        end
        p
    end

    weights_vec = if ledger_weights === nothing
        nothing
    else
        w = ledger_weights isa Vector{Float64} ? copy(ledger_weights) : Float64.(collect(ledger_weights))
        if length(w) != n_states || !all(isfinite, w)
            throw(ArgumentError("Invalid open-ledger weights"))
        end
        w
    end

    tableau = make_perso_tableau(config.variant)
    dense_linalg = n_states <= 64
    S_dense = dense_linalg ? Matrix(S) : nothing
    screen = FastGroupScreen(system, scale_vec)

    t_schur0 = time_ns()
    block_schur = if !dense_linalg
        prod_sp = abs.(S) * system.dependencies
        dropzeros!(prod_sp)
        adj_csc = SparseMatrixCSC{Bool, Int}(
            n_states,
            n_states,
            prod_sp.colptr,
            prod_sp.rowval,
            fill(true, length(prod_sp.rowval)),
        )
        StructuralBlockSchur(
            adj_csc;
            pools = config.schur_use_pools ? pools_sp : nothing,
            max_blk = config.schur_max_blk,
            schur_mode = config.schur_mode,
            use_pools = config.schur_use_pools,
            hub_deg = config.schur_hub_deg,
            max_refine_steps = config.schur_refine_steps,
        )
    else
        nothing
    end
    schur_setup_seconds = (time_ns() - t_schur0) * 1e-9

    kernel_order = if config.positivity_kernel === :auto
        tableau.order
    elseif config.positivity_kernel === :sigma2
        2
    elseif config.positivity_kernel === :sigma3
        3
    elseif config.positivity_kernel === :block_budget
        tableau.order
    else
        0
    end

    components = config.positivity_kernel === :block_budget ? build_stoichiometric_components(S) : nothing
    n_pools = pools_sp === nothing ? 0 : size(pools_sp, 1)
    ws = PERSOWorkspace(n_states, n_rxns, tableau.stages, n_groups, n_pools)
    if weights_vec !== nothing
        mul!(ws.wS_led, transpose(S), weights_vec)
    end

    flux! = system.flux!
    flux_jac = system.flux_jac
    jac_template = flux_jac isa InPlaceFluxJacobian ? (flux_jac.template::SparseMatrixCSC{Float64, Int}) : nothing
    jac_update! = flux_jac isa InPlaceFluxJacobian ? flux_jac.update! : nothing

    if dense_linalg
        M = Matrix{Float64}
        FType = LU{Float64, Matrix{Float64}, Vector{Int}}
        return PERSOSolver{M, FType}(
            system,
            flux!,
            flux_jac,
            jac_template,
            jac_update!,
            scale_vec,
            config,
            tableau,
            tableau.order,
            S,
            S_dense,
            S_dense::Matrix{Float64},
            n_states,
            n_rxns,
            groups,
            n_groups,
            fixed,
            pools_sp,
            weights_vec,
            linear_solver_hook,
            true,
            screen,
            block_schur,
            schur_setup_seconds,
            kernel_order,
            components,
            Dict{Vector{Int}, PartitionEntry{M}}(),
            ws,
        )
    else
        M = SparseMatrixCSC{Float64, Int}
        FType = SchurFactor
        return PERSOSolver{M, FType}(
            system,
            flux!,
            flux_jac,
            jac_template,
            jac_update!,
            scale_vec,
            config,
            tableau,
            tableau.order,
            S,
            nothing,
            S,
            n_states,
            n_rxns,
            groups,
            n_groups,
            fixed,
            pools_sp,
            weights_vec,
            linear_solver_hook,
            false,
            screen,
            block_schur,
            schur_setup_seconds,
            kernel_order,
            components,
            Dict{Vector{Int}, PartitionEntry{M}}(),
            ws,
        )
    end
end

function PERSOSolver(
    @nospecialize(system::ReactionSystem),
    scale::AbstractVector{<:Real},
    config::PERSOConfig;
    @nospecialize(fixed_groups = nothing),
    @nospecialize(pools = system.pools),
    @nospecialize(ledger_weights = nothing),
    @nospecialize(linear_solver_hook = nothing),
)
    return PERSOSolver(
        system,
        scale;
        config = config,
        fixed_groups = fixed_groups,
        pools = pools,
        ledger_weights = ledger_weights,
        linear_solver_hook = linear_solver_hook,
    )
end

function _resolve_rtol(solver::PERSOSolver)::Float64
    if solver.config.rtol !== nothing
        return solver.config.rtol
    end
    target = solver.config.target
    if solver.order == 3
        if solver.n_states > 64
            return target >= 1e-3 ? 2.5e-7 : 1.5e-7
        end
        return target >= 1e-3 ? 5e-5 : 2e-6
    end
    if solver.n_states > 64
        return target >= 1e-3 ? 1e-6 : 3e-7
    end
    return target >= 1e-3 ? 1e-4 : 1e-5
end

@inline function _vec_min(v::AbstractVector{Float64})::Float64
    mn = Inf
    @inbounds for i in eachindex(v)
        vi = v[i]
        if vi < mn
            mn = vi
        end
    end
    return mn
end

function _select_partition!(
    fg_out::Vector{Int},
    solver::PERSOSolver,
    kap::Vector{Float64},
    h::Float64,
    prev_fg::AbstractVector{Int};
    fixed_override::Union{Nothing, Vector{Int}} = solver.fixed,
)::Vector{Int}
    if fixed_override !== nothing
        resize!(fg_out, length(fixed_override))
        copyto!(fg_out, fixed_override)
        return fg_out
    end
    n_groups = solver.n_groups
    if n_groups <= 1
        resize!(fg_out, n_groups)
        @inbounds for i in 1:n_groups
            fg_out[i] = i
        end
        return fg_out
    end

    c = solver.config
    h_look = c.lookahead * h
    prev_mask = solver.ws.prev_mask
    fill!(prev_mask, false)
    @inbounds for k in eachindex(prev_fg)
        prev_mask[prev_fg[k]] = true
    end

    empty!(fg_out)
    @inbounds for i in 1:n_groups
        thresh = prev_mask[i] ? c.leave : c.enter
        if h_look * kap[i] >= thresh
            push!(fg_out, i)
        end
    end

    if isempty(fg_out)
        push!(fg_out, argmax(kap))
    elseif length(fg_out) >= n_groups
        slow_thresh = 0.85 * c.slow_guard
        any_slow_ok = false
        @inbounds for i in 1:n_groups
            if h * kap[i] <= slow_thresh
                any_slow_ok = true
                break
            end
        end
        if any_slow_ok
            empty!(fg_out)
            @inbounds for i in 1:n_groups
                if !(h * kap[i] <= slow_thresh)
                    push!(fg_out, i)
                end
            end
            if isempty(fg_out)
                push!(fg_out, argmax(kap))
            end
        end
    end
    return fg_out
end

function _build_partition!(solver::PERSOSolver{M}, fast_groups::Vector{Int})::Tuple{PartitionEntry{M}, Bool} where {M}
    cached = get(solver.part_cache, fast_groups, nothing)
    if cached !== nothing
        return (cached, false)
    end

    key = copy(fast_groups)
    n_groups = solver.n_groups
    fast_mask = solver.ws.prev_mask
    fill!(fast_mask, false)
    @inbounds for g in key
        fast_mask[g] = true
    end

    f_cols = Int[]
    @inbounds for g in key
        append!(f_cols, solver.groups[g])
    end
    s_cols = Int[]
    @inbounds for g in 1:n_groups
        if !fast_mask[g]
            append!(s_cols, solver.groups[g])
        end
    end

    is_split = 0 < length(key) < n_groups
    n_states = solver.n_states
    n_f = length(f_cols)

    f_active = Int[]
    if n_f > 0
        if solver.dense_linalg
            S_d = solver.S_dense::Matrix{Float64}
            @inbounds for i in 1:n_states
                rs = 0.0
                for k in 1:n_f
                    rs += abs(S_d[i, f_cols[k]])
                end
                if rs > 0.0
                    push!(f_active, i)
                end
            end
        else
            S_sp = solver.S
            colptr = S_sp.colptr
            rowval = S_sp.rowval
            nzval = S_sp.nzval
            act_mask = falses(n_states)
            @inbounds for k in 1:n_f
                c = f_cols[k]
                for p in colptr[c]:(colptr[c + 1] - 1)
                    if nzval[p] != 0.0
                        act_mask[rowval[p]] = true
                    end
                end
            end
            @inbounds for i in 1:n_states
                if act_mask[i]
                    push!(f_active, i)
                end
            end
        end
    end

    n_act = length(f_active)
    if solver.dense_linalg
        S_d = solver.S_dense::Matrix{Float64}
        S_F_act = S_d[f_active, f_cols]
        S_act_all = S_d[f_active, :]
        desc = nothing
        G_F_act_dense = Matrix{Float64}(undef, n_f, n_act)
        J_F_act_dense = Matrix{Float64}(undef, n_act, n_act)
        W_act_dense = Matrix{Float64}(undef, n_act, n_act)
    else
        S_sp = solver.S
        S_F_act = n_act > 0 ? S_sp[f_active, f_cols] : spzeros(Float64, 0, n_f)
        dropzeros!(S_F_act)
        S_act_all = n_act > 0 ? S_sp[f_active, :] : spzeros(Float64, 0, solver.n_rxns)
        dropzeros!(S_act_all)
        desc = n_act > 0 ? build_desc(solver.block_schur::StructuralBlockSchur, f_active) : nothing
        G_F_act_dense = Matrix{Float64}(undef, 0, 0)
        J_F_act_dense = Matrix{Float64}(undef, 0, 0)
        W_act_dense = Matrix{Float64}(undef, 0, 0)
    end

    part = PartitionEntry{M}(
        key,
        f_cols,
        s_cols,
        f_active,
        S_F_act,
        nothing,
        S_act_all,
        desc,
        is_split,
        Vector{Float64}(undef, n_act),
        Vector{Float64}(undef, n_act),
        Vector{Float64}(undef, n_f),
        Vector{Float64}(undef, n_act),
        G_F_act_dense,
        J_F_act_dense,
        W_act_dense,
    )
    solver.part_cache[key] = part
    return (part, true)
end

function _eval_flux!(
    v::Vector{Float64},
    solver::PERSOSolver,
    y::AbstractVector{Float64},
    stats::PERSOStats,
)::Bool
    y_min = _vec_min(y)
    if y_min < stats.min_rhs_argument
        stats.min_rhs_argument = y_min
    end
    stats.nfev += 1
    t0 = time_ns()
    ok = true
    try
        _call_flux!(solver.flux!, v, y)
    catch err
        if err isa DomainError || err isa DivideError || err isa InexactError
            ok = false
        else
            rethrow()
        end
    end
    stats.flux_seconds += (time_ns() - t0) * 1e-9
    ok || return false
    @inbounds for i in eachindex(v)
        if !isfinite(v[i])
            return false
        end
    end
    return true
end

@inline function _apply_stoich!(dest::Vector{Float64}, solver::PERSOSolver, xi::Vector{Float64})
    mul!(dest, solver.S_mat, xi)
    return dest
end

function _extract_submatrix!(
    dest::Matrix{Float64},
    G::SparseMatrixCSC{Float64, Int},
    rows::Vector{Int},
    cols::Vector{Int},
    row_map::Vector{Int},
)
    fill!(dest, 0.0)
    fill!(row_map, 0)
    @inbounds for i in eachindex(rows)
        row_map[rows[i]] = i
    end
    g_colptr = G.colptr
    g_rowval = G.rowval
    g_nzval = G.nzval
    @inbounds for j in eachindex(cols)
        c = cols[j]
        for p in g_colptr[c]:(g_colptr[c + 1] - 1)
            ri = row_map[g_rowval[p]]
            if ri != 0
                dest[ri, j] = g_nzval[p]
            end
        end
    end
    return dest
end

function _extract_submatrix!(
    dest::Matrix{Float64},
    G::AbstractMatrix,
    rows::Vector{Int},
    cols::Vector{Int},
    ::Vector{Int},
)
    @inbounds for j in eachindex(cols)
        c = cols[j]
        for i in eachindex(rows)
            dest[i, j] = Float64(G[rows[i], c])
        end
    end
    return dest
end

@noinline function _call_jac_extract!(
    G_F_act::Matrix{Float64},
    fj,
    y::Vector{Float64},
    f_cols::Vector{Int},
    f_act::Vector{Int},
    row_map::Vector{Int},
)::Nothing
    g_full = fj(y)
    _extract_submatrix!(G_F_act, g_full, f_cols, f_act, row_map)
    return nothing
end

function _eval_active_grad(
    solver::PERSOSolver{M},
    part::PartitionEntry{M},
    y::Vector{Float64},
    G_full_cached = nothing,
)::Tuple{M, M} where {M}
    f_cols = part.f_cols
    f_act = part.f_active
    n_f = length(f_cols)
    n_act = length(f_act)

    if n_act == 0 || n_f == 0
        if solver.dense_linalg
            return (part.G_F_act_dense, part.J_F_act_dense)
        else
            return (spzeros(Float64, n_f, n_act), spzeros(Float64, n_act, n_act))
        end
    end

    if G_full_cached !== nothing
        if solver.dense_linalg
            G_F_act = part.G_F_act_dense
            J_F_act = part.J_F_act_dense
            _extract_submatrix!(G_F_act, G_full_cached, f_cols, f_act, solver.ws.row_map)
            mul!(J_F_act, part.S_F_act, G_F_act)
            return (G_F_act, J_F_act)
        else
            G_sp = G_full_cached isa SparseMatrixCSC{Float64, Int} ? G_full_cached : sparse(Float64.(G_full_cached))
            G_F_act = G_sp[f_cols, f_act]
            dropzeros!(G_F_act)
            J_F_act = part.S_F_act * G_F_act
            dropzeros!(J_F_act)
            return (G_F_act, J_F_act)
        end
    end

    if solver.jac_template !== nothing
        g_full = solver.jac_template
        _call_jac_update!(solver.jac_update!, g_full, y)
        if solver.dense_linalg
            G_F_act = part.G_F_act_dense
            J_F_act = part.J_F_act_dense
            _extract_submatrix!(G_F_act, g_full, f_cols, f_act, solver.ws.row_map)
            mul!(J_F_act, part.S_F_act, G_F_act)
            return (G_F_act, J_F_act)
        else
            G_F_act = g_full[f_cols, f_act]
            dropzeros!(G_F_act)
            J_F_act = part.S_F_act * G_F_act
            dropzeros!(J_F_act)
            return (G_F_act, J_F_act)
        end
    elseif solver.flux_jac !== nothing
        if solver.dense_linalg
            G_F_act = part.G_F_act_dense
            J_F_act = part.J_F_act_dense
            _call_jac_extract!(G_F_act, solver.flux_jac, y, f_cols, f_act, solver.ws.row_map)
            mul!(J_F_act, part.S_F_act, G_F_act)
            return (G_F_act, J_F_act)
        else
            g_sp = _call_jac_oop_sparse(solver.flux_jac, y)
            G_F_act = g_sp[f_cols, f_act]
            dropzeros!(G_F_act)
            J_F_act = part.S_F_act * G_F_act
            dropzeros!(J_F_act)
            return (G_F_act, J_F_act)
        end
    end

    # Complex-step Jacobian restricted strictly to active fast coordinates A_F
    z_c = solver.ws.z_c
    v_c = solver.ws.v_c
    flux! = solver.flux!
    n_states = solver.n_states
    if solver.dense_linalg
        G_F_act = part.G_F_act_dense
        J_F_act = part.J_F_act_dense
        for j in 1:n_act
            @inbounds for k in 1:n_states
                z_c[k] = ComplexF64(y[k], 0.0)
            end
            @inbounds z_c[f_act[j]] += 1e-24im
            _call_flux_complex!(flux!, v_c, z_c)
            @inbounds for i in 1:n_f
                G_F_act[i, j] = imag(v_c[f_cols[i]]) * 1e24
            end
        end
        mul!(J_F_act, part.S_F_act, G_F_act)
        return (G_F_act, J_F_act)
    else
        colptr = Vector{Int}(undef, n_act + 1)
        rowval = Int[]
        nzval = Float64[]
        colptr[1] = 1
        for j in 1:n_act
            @inbounds for k in 1:n_states
                z_c[k] = ComplexF64(y[k], 0.0)
            end
            @inbounds z_c[f_act[j]] += 1e-24im
            _call_flux_complex!(flux!, v_c, z_c)
            @inbounds for i in 1:n_f
                val = imag(v_c[f_cols[i]]) * 1e24
                if val != 0.0
                    push!(rowval, i)
                    push!(nzval, val)
                end
            end
            colptr[j + 1] = length(rowval) + 1
        end
        G_F_sp = SparseMatrixCSC{Float64, Int}(n_f, n_act, colptr, rowval, nzval)
        J_F_sp = part.S_F_act * G_F_sp
        dropzeros!(J_F_sp)
        return (G_F_sp, J_F_sp)
    end
end

function _factor_active(
    solver::PERSOSolver{M, FType},
    J_F_act::M,
    G_F_act::M,
    part::PartitionEntry{M},
    h::Float64;
    gamma::Float64 = solver.tableau.gamma,
)::Union{Nothing, FType} where {M, FType}
    n_act = length(part.f_active)
    n_act == 0 && return nothing
    gam = gamma
    if solver.dense_linalg
        W_act = part.W_act_dense
        c_bdf = gam * h
        @inbounds for j in 1:n_act
            for i in 1:n_act
                W_act[i, j] = (i == j ? 1.0 : 0.0) - c_bdf * J_F_act[i, j]
            end
        end
        if !all(isfinite, W_act)
            throw(LinearAlgebra.SingularException(0))
        end
        F = lu!(W_act; check = false)
        if !issuccess(F)
            throw(LinearAlgebra.SingularException(F.info))
        end
        @inbounds for i in 1:n_act
            d = F.factors[i, i]
            if d == 0.0 || !isfinite(d)
                throw(LinearAlgebra.SingularException(i))
            end
        end
        return F
    else
        return factor_schur(
            solver.block_schur::StructuralBlockSchur,
            J_F_act,
            gam * h;
            desc = part.desc,
            S_act = part.S_F_act,
            G_act = G_F_act,
        )
    end
end

@noinline function _call_linear_hook!(
    hook,
    z_act::Vector{Float64},
    r_act::Vector{Float64},
    f_active::Vector{Int},
)::Nothing
    z_new = hook(z_act, r_act, f_active)
    if z_new !== z_act
        copyto!(z_act, z_new)
    end
    return nothing
end

@inline function _solve_active!(
    z_act::Vector{Float64},
    solver::PERSOSolver{M, FType},
    fac_obj::FType,
    r_act::Vector{Float64},
    part::PartitionEntry{M},
)::Vector{Float64} where {M, FType}
    if solver.dense_linalg
        ldiv!(z_act, fac_obj, r_act)
    else
        solve!(z_act, fac_obj, r_act)
    end
    if solver.linear_solver_hook !== nothing
        _call_linear_hook!(solver.linear_solver_hook, z_act, r_act, part.f_active)
    end
    return z_act
end

function _guard_state_only!(
    y_next::Vector{Float64},
    dy_guarded::Vector{Float64},
    solver::PERSOSolver,
    y::Vector{Float64},
    dy_raw::Vector{Float64},
)::Tuple{Bool, Float64, Float64}
    kord = solver.kernel_order
    if kord == 0
        @inbounds for i in eachindex(y, dy_raw, y_next, dy_guarded)
            dyi = dy_raw[i]
            dy_guarded[i] = dyi
            y_next[i] = y[i] + dyi
        end
        return (true, 1.0, 0.0)
    end

    comps = solver.components
    if comps !== nothing && length(comps) > 1
        copyto!(dy_guarded, dy_raw)
        copyto!(y_next, y)
        min_alpha = 1.0
        max_tau = 0.0
        for (s_idx, _) in comps
            alp_c, tau_c, ok_c = rational_positivity_scale(y, dy_raw, s_idx, kord)
            ok_c || return (false, 0.0, Inf)
            @inbounds for k in eachindex(s_idx)
                dy_guarded[s_idx[k]] *= alp_c
            end
            cancellation_safe_add!(y_next, y, dy_raw, s_idx, alp_c, tau_c, kord)
            if alp_c < min_alpha
                min_alpha = alp_c
            end
            if tau_c > max_tau
                max_tau = tau_c
            end
        end
        return (true, min_alpha, max_tau)
    end

    alp, tau, ok = rational_positivity_scale(y, dy_raw, kord)
    ok || return (false, 0.0, Inf)
    if alp == 1.0
        @inbounds for i in eachindex(y, dy_raw, y_next, dy_guarded)
            dyi = dy_raw[i]
            dy_guarded[i] = dyi
            y_next[i] = y[i] + dyi
        end
        return (true, 1.0, tau)
    end

    @inbounds for i in eachindex(dy_raw, dy_guarded)
        dy_guarded[i] = alp * dy_raw[i]
    end
    cancellation_safe_add!(y_next, y, dy_raw, alp, tau, kord)
    return (true, alp, tau)
end

function _step_stage_pullback!(
    solver::PERSOSolver{M, FType},
    y::Vector{Float64},
    w0::Vector{Float64},
    h::Float64,
    part::PartitionEntry{M},
    fac_obj::Union{Nothing, FType},
    G_F_act::Union{Nothing, M},
    lu_h::Float64,
    stats::PERSOStats;
    tab::PERSOTableau = solver.tableau,
)::Tuple{Bool, Symbol, Float64, Float64} where {M, FType}
    s_stages = tab.stages
    gam = tab.gamma
    A_u = tab.A_u
    C_mat = tab.C
    m = tab.m
    m_diff = tab.m_diff
    m_d2 = tab.m_d2

    n_states = solver.n_states
    n_rxns = solver.n_rxns
    ws = solver.ws
    f_cols = part.f_cols
    f_act = part.f_active
    n_act = length(f_act)

    f0 = ws.f0
    _apply_stoich!(f0, solver, w0)

    all_zero = true
    @inbounds for k in 1:n_states
        if f0[k] != 0.0
            all_zero = false
            break
        end
    end
    if all_zero
        @inbounds for k in 1:n_states
            ws.y_cand[k] = y[k]
            ws.dy_raw[k] = 0.0
            ws.dy_guarded[k] = 0.0
            ws.err_vec[k] = 0.0
            ws.dy2[k] = 0.0
        end
        return (true, :ok, 1.0, 0.0)
    end

    dxi_all = ws.dxi_all
    u_act = ws.u_act
    Xi_i = ws.Xi_i
    dY_i = ws.dY_i
    Y_i = ws.Y_i
    dxi_i = ws.dxi_i
    w_all = ws.w_all
    f_i = ws.f_i

    max_stage_tau = 0.0
    scale_pull = gam * lu_h

    for i in 1:s_stages
        if i == 1
            w_cur = w0
            f_cur = f0
        else
            fill!(Xi_i, 0.0)
            @inbounds for j in 1:(i - 1)
                aij = A_u[i, j]
                aij == 0.0 && continue
                for r in 1:n_rxns
                    Xi_i[r] += aij * dxi_all[r, j]
                end
            end
            _apply_stoich!(dY_i, solver, Xi_i)
            ok_i, _, tau_i = _guard_state_only!(Y_i, ws.dy_guarded, solver, y, dY_i)
            if tau_i > max_stage_tau
                max_stage_tau = tau_i
            end
            ok_i || return (false, :negative_zero_species_stage, 0.0, max_stage_tau)
            _eval_flux!(w_all, solver, Y_i, stats) ||
                return (false, :negative_or_nonfinite_stage_flux, 0.0, max_stage_tau)
            _apply_stoich!(f_i, solver, w_all)
            w_cur = w_all
            f_cur = f_i
        end

        @inbounds for r in 1:n_rxns
            dxi_i[r] = h * w_cur[r]
        end
        if i > 1
            @inbounds for j in 1:(i - 1)
                cij = C_mat[i, j]
                cij == 0.0 && continue
                for r in 1:n_rxns
                    dxi_i[r] += cij * dxi_all[r, j]
                end
            end
        end

        if n_act > 0
            r_act = part.r_act
            z_act = part.z_act
            dxi_pull = part.dxi_pull
            u_pull = part.u_pull

            @inbounds for k in 1:n_act
                r_act[k] = h * f_cur[f_act[k]]
            end
            if i > 1
                @inbounds for j in 1:(i - 1)
                    cij = C_mat[i, j]
                    cij == 0.0 && continue
                    for k in 1:n_act
                        r_act[k] += cij * u_act[k, j]
                    end
                end
            end

            t_slv = time_ns()
            _solve_active!(z_act, solver, fac_obj::FType, r_act, part)
            stats.solve_seconds += (time_ns() - t_slv) * 1e-9

            mul!(dxi_pull, G_F_act::M, z_act)
            @inbounds for k in eachindex(dxi_pull)
                val = scale_pull * dxi_pull[k]
                dxi_pull[k] = val
                dxi_i[f_cols[k]] += val
            end
            mul!(u_pull, part.S_F_act, dxi_pull)
            @inbounds for k in 1:n_act
                u_act[k, i] = r_act[k] + u_pull[k]
            end
        end

        @inbounds for r in 1:n_rxns
            dxi_all[r, i] = dxi_i[r]
        end
    end

    xi_raw = ws.xi_raw
    fill!(xi_raw, 0.0)
    @inbounds for j in 1:s_stages
        mj = m[j]
        mj == 0.0 && continue
        for r in 1:n_rxns
            xi_raw[r] += mj * dxi_all[r, j]
        end
    end
    _apply_stoich!(ws.dy_raw, solver, xi_raw)

    ok_c, alp, tau_c = _guard_state_only!(ws.y_cand, ws.dy_guarded, solver, y, ws.dy_raw)
    if tau_c > max_stage_tau
        max_stage_tau = tau_c
    end
    ok_c || return (false, :negative_zero_species_commit, 0.0, max_stage_tau)

    # Embedded error vector
    fill!(Xi_i, 0.0)
    @inbounds for j in 1:s_stages
        mdj = m_diff[j]
        mdj == 0.0 && continue
        for r in 1:n_rxns
            Xi_i[r] += mdj * dxi_all[r, j]
        end
    end
    _apply_stoich!(ws.err_vec, solver, Xi_i)
    if alp < 1.0 || (solver.components !== nothing && length(solver.components) > 1)
        @inbounds for k in 1:n_states
            ws.err_vec[k] += ws.dy_guarded[k] - ws.dy_raw[k]
        end
    end

    # Stage-consistent degree-2 dense output bubble increment
    if solver.config.dense_output === :stage
        fill!(Xi_i, 0.0)
        @inbounds for j in 1:s_stages
            md2j = m_d2[j]
            md2j == 0.0 && continue
            for r in 1:n_rxns
                Xi_i[r] += md2j * dxi_all[r, j]
            end
        end
        _apply_stoich!(ws.dy2, solver, Xi_i)
    end

    return (true, :ok, alp, max_stage_tau)
end

@inline function _eval_dense_col!(
    dest::AbstractVector{Float64},
    solver::PERSOSolver,
    y::Vector{Float64},
    y_cand::Vector{Float64},
    alp::Float64,
    dy2::Vector{Float64},
    theta::Float64,
)
    return _dense_state!(dest, solver.ws.y_lin, solver.ws.bub, solver.config.dense_output,
        solver.kernel_order, y, y_cand, alp, dy2, theta)
end

@inline function _dense_state!(dest, y_lin, bub, mode, kord, y, y_cand, alp, dy2, theta)
    @inbounds for i in eachindex(y, y_cand, y_lin)
        y_lin[i] = (1.0 - theta) * y[i] + theta * y_cand[i]
    end
    if mode === :linear
        @inbounds for i in eachindex(dest, y_lin)
            dest[i] = y_lin[i]
        end
        return dest
    end
    c_bub = -theta * (1.0 - theta) * alp
    @inbounds for i in eachindex(dy2, bub)
        bub[i] = c_bub * dy2[i]
    end
    if kord == 0
        @inbounds for i in eachindex(dest, y_lin, bub)
            dest[i] = y_lin[i] + bub[i]
        end
        return dest
    end
    ab, tau_b, ok_b = rational_positivity_scale(y_lin, bub, kord)
    if !ok_b
        @inbounds for i in eachindex(dest, y_lin)
            dest[i] = y_lin[i]
        end
    else
        cancellation_safe_add!(dest, y_lin, bub, ab, tau_b, kord)
    end
    return dest
end

function _pool_error(solver::PERSOSolver, y::AbstractVector{Float64}, pool_denom::Float64)::Float64
    pools = solver.pools
    pools === nothing && return 0.0
    ws = solver.ws
    mul!(ws.pool_tmp, pools, y)
    mx = 0.0
    @inbounds for i in eachindex(ws.pool_tmp, ws.initial_pool)
        d = abs(ws.pool_tmp[i] - ws.initial_pool[i])
        if !isfinite(d) || d > mx
            mx = d
        end
    end
    return mx / pool_denom
end

function _pool_baseline!(solver::PERSOSolver, y)
    solver.pools === nothing && return 1.0
    baseline = mul!(solver.ws.initial_pool, solver.pools, y)
    return max(1e-12, maximum(abs, baseline; init=0.0))
end

"""
    step_fixed(solver::PERSOSolver, y::AbstractVector{<:Real}, h::Real; part=nothing, fixed_groups=nothing)

Perform a single fixed step of size `h` from `y`, returning `(y_cand, step_info)`.
"""
function step_fixed(
    solver::PERSOSolver,
    y::AbstractVector{<:Real},
    h::Real;
    part::Union{Nothing, PartitionEntry} = nothing,
    fixed_groups = nothing,
)
    length(y) == solver.n_states ||
        throw(DimensionMismatch("length(y)=$(length(y)) must match n_states=$(solver.n_states)"))
    y_vec = y isa Vector{Float64} ? y : Float64.(collect(y))
    hf = Float64(h)
    ws = solver.ws
    rtol = _resolve_rtol(solver)
    dummy_stats = PERSOStats(
        solver.config.variant,
        solver.order,
        rtol,
        solver.config.positivity_kernel,
        solver.kernel_order,
        solver.dense_linalg ? :dense : solver.config.schur_mode,
        solver.schur_setup_seconds,
        _vec_min(y_vec),
    )

    fixed_ov = fixed_groups === nothing ? solver.fixed : _validate_fixed_groups(fixed_groups, solver.n_groups)
    if part === nothing
        _, G_full = evaluate!(ws.kap, solver.screen, y_vec; need_kappa = true)
        _select_partition!(ws.fg, solver, ws.kap, hf, Int[]; fixed_override = fixed_ov)
        part_use, _ = _build_partition!(solver, ws.fg)
    else
        G_full = nothing
        part_use = part
    end

    if !_eval_flux!(ws.w0, solver, y_vec, dummy_stats)
        dummy_stats.status = :failed
        dummy_stats.failure_reason = "Fixed PERSO step failed: nonfinite_initial_flux"
        throw(PERSOError(dummy_stats.failure_reason, dummy_stats))
    end
    G_F_act, J_F_act = _eval_active_grad(solver, part_use, y_vec, G_full)
    fac_obj = _factor_active(solver, J_F_act, G_F_act, part_use, hf)
    ok, reason, alp, tau = _step_stage_pullback!(
        solver, y_vec, ws.w0, hf, part_use, fac_obj, G_F_act, hf, dummy_stats
    )
    if !ok
        dummy_stats.status = :failed
        dummy_stats.failure_reason = "Fixed PERSO step failed: $(reason)"
        throw(PERSOError(dummy_stats.failure_reason, dummy_stats))
    end

    y_out = copy(ws.y_cand)
    step_info = (
        y_cand = y_out,
        dy_raw = copy(ws.dy_raw),
        dy_guarded = copy(ws.dy_guarded),
        alpha = alp,
        tau = tau,
        err_vec = copy(ws.err_vec),
        dy2 = solver.config.dense_output === :stage ? copy(ws.dy2) : nothing,
    )
    return (y_out, step_info)
end

"""
    integrate_fixed(solver::PERSOSolver, y0::AbstractVector{<:Real}, start::Real, stop::Real, steps::Integer; fixed_groups=nothing, reset_cache=false) -> PERSOSolution

Integrate on a uniform fixed grid of `steps` steps from `start` to `stop` without adaptivity.
"""
function integrate_fixed(
    solver::PERSOSolver,
    y0::AbstractVector{<:Real},
    start::Real,
    stop::Real,
    steps::Integer;
    reset_cache::Bool = false,
    fixed_groups = nothing,
)::PERSOSolution
    steps >= 1 || throw(ArgumentError("steps must be >= 1"))
    start_f = Float64(start)
    stop_f = Float64(stop)
    (isfinite(start_f) && isfinite(stop_f) && stop_f > start_f) ||
        throw(ArgumentError("Invalid fixed integration interval [$start, $stop]"))
    length(y0) == solver.n_states ||
        throw(DimensionMismatch("length(y0)=$(length(y0)) must match n_states=$(solver.n_states)"))

    fixed_ov = fixed_groups === nothing ? solver.fixed : _validate_fixed_groups(fixed_groups, solver.n_groups)
    t0 = time_ns()
    reset_cache && empty!(solver.part_cache)
    y = Float64.(collect(y0))
    n_steps = Int(steps)
    h = (stop_f - start_f) / n_steps
    ts = collect(range(start_f, stop_f; length = n_steps + 1))
    out = Matrix{Float64}(undef, solver.n_states, n_steps + 1)
    out[:, 1] .= y

    rtol = _resolve_rtol(solver)
    stats = PERSOStats(
        solver.config.variant,
        solver.order,
        rtol,
        solver.config.positivity_kernel,
        solver.kernel_order,
        solver.dense_linalg ? :dense : solver.config.schur_mode,
        solver.schur_setup_seconds,
        _vec_min(y),
    )

    ws = solver.ws
    try
        for k in 1:n_steps
            t_cls = time_ns()
            _, G_full = evaluate!(ws.kap, solver.screen, y; need_kappa = true)
            _select_partition!(ws.fg, solver, ws.kap, h, Int[]; fixed_override = fixed_ov)
            stats.classification_seconds += (time_ns() - t_cls) * 1e-9
            stats.group_evaluations += 1
            stats.gradient_evaluations += 1
            stats.njev += 1

            t_pb = time_ns()
            part, built = _build_partition!(solver, ws.fg)
            stats.partition_seconds += (time_ns() - t_pb) * 1e-9
            stats.partition_builds += Int(built)
            stats.partition_cache_hits += Int(!built)

            if !_eval_flux!(ws.w0, solver, y, stats)
                throw(PERSOError("Fixed PERSO step failed: nonfinite_initial_flux", stats))
            end

            t_j = time_ns()
            G_F_act, J_F_act = _eval_active_grad(solver, part, y, G_full)
            stats.jacobian_seconds += (time_ns() - t_j) * 1e-9

            t_lu = time_ns()
            fac_obj = _factor_active(solver, J_F_act, G_F_act, part, h)
            stats.lu_seconds += (time_ns() - t_lu) * 1e-9
            if !isempty(part.f_active)
                stats.nlu += 1
            end

            ok, reason, alp, tau = _step_stage_pullback!(
                solver, y, ws.w0, h, part, fac_obj, G_F_act, h, stats
            )
            if !ok
                throw(PERSOError("Fixed PERSO step failed: $(reason)", stats))
            end

            copyto!(y, ws.y_cand)
            out[:, k + 1] .= y
            stats.accepted_steps += 1
            if part.is_split
                stats.split_accepted_steps += 1
                stats.split_time_covered += h
            else
                stats.full_accepted_steps += 1
            end
            ymin = _vec_min(y)
            if ymin < stats.min_accepted_internal
                stats.min_accepted_internal = ymin
            end
            if tau > stats.max_positivity_tau
                stats.max_positivity_tau = tau
            end
            if alp < stats.min_positivity_alpha
                stats.min_positivity_alpha = alp
            end
            if alp < 1.0
                stats.guarded_steps += 1
            end
        end

        stats.min_output = minimum(out)
        total_span = stop_f - start_f
        stats.split_coverage = total_span > 0.0 ? stats.split_time_covered / total_span : 0.0
        stats.status = :success
        return PERSOSolution(ts, out, stats)
    catch err
        stats.status = :failed
        if err isa PERSOError
            if isempty(stats.failure_reason)
                stats.failure_reason = err.msg
            end
            throw(PERSOError(stats.failure_reason, stats))
        end
        stats.failure_reason = sprint(showerror, err)
        throw(PERSOError(stats.failure_reason, stats))
    finally
        stats.total_seconds = (time_ns() - t0) * 1e-9
    end
end

function _integrate_loop!(
    solver::PERSOSolver{M, FType},
    times::Vector{Float64},
    out::Matrix{Float64},
    y::Vector{Float64},
    stats::PERSOStats,
    rtol::Float64,
    start_clock::UInt64,
    events,
)::PERSOSolution where {M, FType}
    c = solver.config
    n_states = solver.n_states
    n_groups = solver.n_groups
    ws = solver.ws

    jac_refresh = c.jac_refresh !== nothing ? c.jac_refresh : (solver.dense_linalg ? 2 : 10)
    @inbounds for i in 1:n_states
        ws.atol[i] = c.atol_factor * rtol * solver.scale[i]
        ws.initial[i] = y[i]
    end

    t = times[1]
    t_end = times[end]
    if _apply_events!(events, y, t, t, 1.0, nothing)
        _record_event!(solver, stats, y, ws.initial, t)
    end
    pool_denom = _pool_baseline!(solver, y)
    h_max = c.max_step === nothing ? (t_end - t) : min(c.max_step, t_end - t)
    out[:, 1] .= y
    out_idx = 2
    n_times = length(times)

    t_cls = time_ns()
    _, G_full = evaluate!(ws.kap, solver.screen, y; need_kappa = true)
    stats.classification_seconds += (time_ns() - t_cls) * 1e-9
    stats.group_evaluations += 1
    stats.gradient_evaluations += 1
    stats.njev += 1

    if !_eval_flux!(ws.w0, solver, y, stats)
        throw(PERSOError("Nonfinite reaction flux", stats))
    end
    _apply_stoich!(ws.f0, solver, ws.w0)

    h = if c.initial_step !== nothing
        min(c.initial_step, h_max)
    else
        sum_d0 = 0.0
        sum_d1 = 0.0
        @inbounds for i in 1:n_states
            sc = ws.atol[i] + abs(y[i]) * rtol
            sum_d0 += (y[i] / sc)^2
            sum_d1 += (ws.f0[i] / sc)^2
        end
        d0 = sqrt(sum_d0 / n_states)
        d1 = sqrt(sum_d1 / n_states)
        h0 = (d0 < 1e-5 || d1 < 1e-5) ? 1e-6 : min(n_states > 64 ? 1e-3 : 1e-2, 0.01 * (d0 / d1))
        h_floor = min(h_max, max(1e-12, 1024.0 * eps(Float64) * max(1.0, abs(t))))
        clamp(h0, h_floor, h_max)
    end

    _select_partition!(ws.fg, solver, ws.kap, h, Int[])
    t_pb = time_ns()
    part, built = _build_partition!(solver, ws.fg)
    stats.partition_seconds += (time_ns() - t_pb) * 1e-9
    stats.partition_builds += Int(built)
    stats.partition_cache_hits += Int(!built)

    G_F_act_val, J_F_act_val = _eval_active_grad(solver, part, y, G_full)
    G_F_act::Union{Nothing, M} = G_F_act_val
    J_F_act::M = J_F_act_val
    jac_fresh = true
    acc_at_refresh = 0
    acc_at_jac = 0
    fac_obj::Union{Nothing, FType} = nothing
    lu_h = NaN
    has_lu_h = false
    has_lu_fg = false
    empty!(ws.lu_fg)
    consecutive_rejections = 0
    use_zero_fallback = false

    for _ in 1:c.max_steps
        if t == t_end
            break
        end
        if (time_ns() - start_clock) * 1e-9 > c.timeout
            throw(PERSOError("PERSO trajectory exceeded $(c.timeout)s limit", stats))
        end

        tab_use = use_zero_fallback ? _W2SA_TABLEAU : solver.tableau
        step_order = tab_use.order

        # Use the same representable endpoint for the stages, dense output and clock.
        # Adding the final remainder back to t can round away from t_end.
        t_stop = _next_stop(events, t, t_end)
        remaining = t_stop - t
        h = min(h, h_max, remaining)
        t_next = h == remaining ? t_stop : min(t + h, t_stop)
        if !(t_next > t)
            throw(PERSOError("Step size underflow at t=$t, h=$h", stats))
        end
        h = t_next - t
        isfinite(h) || throw(PERSOError("Nonfinite step size at t=$t", stats))

        # Snapshot committed state for atomic rollback verification
        snap_t = t
        copyto!(ws.snap_y, y)
        copyto!(ws.snap_w0, ws.w0)
        resize!(ws.snap_fg, length(ws.fg))
        copyto!(ws.snap_fg, ws.fg)
        snap_out_idx = out_idx
        snap_led = stats.ledger_increment
        snap_qd = stats.ledger_quadrature_difference

        if solver.fixed === nothing && (stats.accepted_steps - acc_at_refresh >= c.group_every)
            t_cls = time_ns()
            _, G_full = evaluate!(ws.kap, solver.screen, y; need_kappa = true)
            stats.classification_seconds += (time_ns() - t_cls) * 1e-9
            stats.group_evaluations += 1
            stats.gradient_evaluations += 1
            stats.njev += 1
            acc_at_refresh = stats.accepted_steps
            acc_at_jac = stats.accepted_steps
            jac_fresh = true
            G_F_act = nothing
            fac_obj = nothing
        else
            G_full = nothing
        end

        resize!(ws.fg_try, length(ws.fg))
        copyto!(ws.fg_try, ws.fg)
        part_try = part

        if solver.fixed === nothing
            slow_mask = ws.slow_mask
            fill!(slow_mask, true)
            @inbounds for g in ws.fg_try
                slow_mask[g] = false
            end
            slow_exceeded = false
            @inbounds for g in 1:n_groups
                if slow_mask[g] && h * ws.kap[g] > c.slow_guard
                    slow_exceeded = true
                    break
                end
            end
            if slow_exceeded
                t_cls = time_ns()
                _select_partition!(ws.fg_try, solver, ws.kap, h, ws.fg_try)
                fill!(slow_mask, true)
                @inbounds for g in ws.fg_try
                    slow_mask[g] = false
                end
                still_exceeded = false
                @inbounds for g in 1:n_groups
                    if slow_mask[g] && h * ws.kap[g] > c.slow_guard
                        still_exceeded = true
                        break
                    end
                end
                if still_exceeded
                    resize!(ws.fg_try, n_groups)
                    @inbounds for g in 1:n_groups
                        ws.fg_try[g] = g
                    end
                end
                stats.classification_seconds += (time_ns() - t_cls) * 1e-9
                if ws.fg_try != ws.fg
                    t_pb = time_ns()
                    part_try, built = _build_partition!(solver, ws.fg_try)
                    stats.partition_seconds += (time_ns() - t_pb) * 1e-9
                    stats.partition_builds += Int(built)
                    stats.partition_cache_hits += Int(!built)
                end
            end
        end

        part_changed = (ws.fg_try != ws.fg)
        n_act = length(part_try.f_active)
        need_jac = (
            n_act > 0 && (
                G_F_act === nothing ||
                (stats.accepted_steps - acc_at_jac >= jac_refresh) ||
                !has_lu_fg ||
                ws.lu_fg != ws.fg_try
            )
        )
        if need_jac
            t_j = time_ns()
            G_F_act_val, J_F_act_val = _eval_active_grad(solver, part_try, y, jac_fresh ? G_full : nothing)
            G_F_act = G_F_act_val
            J_F_act = J_F_act_val
            stats.jacobian_seconds += (time_ns() - t_j) * 1e-9
            if !jac_fresh
                stats.njev += 1
            end
            jac_fresh = true
            acc_at_jac = stats.accepted_steps
            fac_obj = nothing
        end

        if n_act > 0 && (fac_obj === nothing || !has_lu_h || abs(h - lu_h) / lu_h > c.lu_h_tol)
            t_lu = time_ns()
            sing_fail = false
            try
                fac_obj = _factor_active(solver, J_F_act, G_F_act::M, part_try, h; gamma = tab_use.gamma)
            catch err
                if err isa LinearAlgebra.SingularException || err isa LinearAlgebra.LAPACKException
                    sing_fail = true
                else
                    rethrow()
                end
            end
            stats.lu_seconds += (time_ns() - t_lu) * 1e-9
            if sing_fail
                fac_obj = nothing
                stats.rejected_steps += 1
                consecutive_rejections += 1
                G_F_act = nothing
                h *= 0.5
                if consecutive_rejections >= c.max_rejections
                    throw(PERSOError("Exceeded max_rejections (singular_linear_factor)", stats))
                end
                continue
            end
            stats.nlu += 1
            lu_h = h
            has_lu_h = true
            has_lu_fg = true
            resize!(ws.lu_fg, length(ws.fg_try))
            copyto!(ws.lu_fg, ws.fg_try)
        end

        ok, reject_reason, alp, tau = _step_stage_pullback!(
            solver, y, ws.w0, h, part_try, fac_obj, G_F_act, has_lu_h ? lu_h : h, stats;
            tab = tab_use,
        )

        err_norm = NaN
        if ok
            y_cand = ws.y_cand
            trial_pe = _pool_error(solver, y_cand, pool_denom)
            if trial_pe > stats.max_trial_pool_error
                stats.max_trial_pool_error = trial_pe
            end

            sum_sq = 0.0
            wmax = 0.0
            neg_or_nan = false
            @inbounds for i in 1:n_states
                yc = y_cand[i]
                if !isfinite(yc) || yc < -1e-12 * solver.scale[i]
                    neg_or_nan = true
                end
                sc = ws.atol[i] + rtol * max(abs(y[i]), abs(yc))
                s_i = abs(ws.err_vec[i]) / sc
                sum_sq += s_i * s_i
                if !isfinite(s_i) || s_i > wmax
                    wmax = s_i
                end
            end
            wrms = n_states > 0 ? sqrt(sum_sq / n_states) : 0.0
            err_norm = max(wrms, c.max_norm_weight * wmax)
            if !isfinite(err_norm)
                ok = false
                reject_reason = :nonfinite_error_norm
            elseif err_norm > 1.0
                ok = false
                reject_reason = :local_error_budget
            elseif neg_or_nan
                ok = false
                reject_reason = :negative_endpoint
            end
        end

        if ok
            if !_eval_flux!(ws.w1, solver, ws.y_cand, stats)
                ok = false
                reject_reason = :negative_or_nonfinite_endpoint_flux
            end
        end

        if !ok
            stats.rejected_steps += 1
            if reject_reason === :negative_zero_species_stage ||
               reject_reason === :negative_or_nonfinite_stage_flux ||
               reject_reason === :negative_zero_species_commit ||
               reject_reason === :negative_endpoint ||
               reject_reason === :negative_or_nonfinite_endpoint_flux
                stats.negative_trial_failures += 1
            end
            consecutive_rejections += 1
            rolled_back = (
                t == snap_t &&
                y == ws.snap_y &&
                ws.w0 == ws.snap_w0 &&
                ws.fg == ws.snap_fg &&
                out_idx == snap_out_idx &&
                stats.ledger_increment == snap_led &&
                stats.ledger_quadrature_difference == snap_qd
            )
            stats.rollback_checks += 1
            if !rolled_back
                throw(PERSOError("Rejected PERSO trial mutated committed state", stats))
            end
            if c.record_attempts
                push!(stats.attempts, Dict{String, Any}(
                    "time" => t,
                    "h" => h,
                    "groups" => copy(part_try.groups_list),
                    "status" => "rejected",
                    "reason" => String(reject_reason),
                    "rollback_verified" => true,
                ))
            end
            if consecutive_rejections >= c.max_rejections
                throw(PERSOError("Exceeded max_rejections=$(c.max_rejections) ($(reject_reason))", stats))
            end
            if !use_zero_fallback &&
               solver.order == 3 &&
               (reject_reason === :negative_zero_species_stage ||
                reject_reason === :negative_zero_species_commit) &&
               any(iszero, y)
                use_zero_fallback = true
                fac_obj = nothing
                has_lu_h = false
                continue
            end
            if reject_reason === :local_error_budget && isfinite(err_norm)
                h *= max(0.2, 0.9 * (err_norm^(-1.0 / step_order)))
            else
                h *= 0.5
            end
            if !jac_fresh
                G_F_act = nothing
            end
            fac_obj = nothing
            continue
        end

        # Step accepted: open-ledger quadrature & stage-consistent dense output
        y_cand = ws.y_cand
        dy2 = ws.dy2

        if solver.weights !== nothing
            t_d = time_ns()
            int4 = 0.0
            @inbounds for q in 1:4
                theta = (_GL4_NODES[q] + 1.0) * 0.5
                col_q = ws.gl_x
                _eval_dense_col!(col_q, solver, y, y_cand, alp, dy2, theta)
                _eval_flux!(ws.gl_v, solver, col_q, stats) ||
                    throw(PERSOError("Nonfinite reaction flux", stats))
                int4 += _GL4_WEIGHTS[q] * dot(ws.wS_led, ws.gl_v)
            end
            int4 *= (0.5 * h)

            int8 = 0.0
            @inbounds for q in 1:8
                theta = (_GL8_NODES[q] + 1.0) * 0.5
                col_q = ws.gl_x
                _eval_dense_col!(col_q, solver, y, y_cand, alp, dy2, theta)
                _eval_flux!(ws.gl_v, solver, col_q, stats) ||
                    throw(PERSOError("Nonfinite reaction flux", stats))
                int8 += _GL8_WEIGHTS[q] * dot(ws.wS_led, ws.gl_v)
            end
            int8 *= (0.5 * h)

            stats.ledger_increment += int8
            stats.ledger_quadrature_difference += abs(int8 - int4)
            stats.diagnostic_seconds += (time_ns() - t_d) * 1e-9
        end

        stop_idx = searchsortedlast(times, t_next)
        if stop_idx >= out_idx
            for k in out_idx:stop_idx
                theta = (times[k] - t) / h
                _eval_dense_col!(view(out, :, k), solver, y, y_cand, alp, dy2, theta)
                # Each column belongs to this segment's pool baseline, before any jump.
                pe = _pool_error(solver, view(out, :, k), pool_denom)
                stats.max_committed_pool_error = max(stats.max_committed_pool_error, pe)
            end
            out_idx = stop_idx + 1
        end

        if part_changed
            stats.partition_switches += 1
        end
        resize!(ws.fg, length(ws.fg_try))
        copyto!(ws.fg, ws.fg_try)
        part = part_try
        if part.is_split
            stats.split_time_covered += h
            stats.split_accepted_steps += 1
        else
            stats.full_accepted_steps += 1
        end

        push!(stats.partition_history, (
            time = t,
            h = h,
            groups = copy(part.groups_list),
            is_split = part.is_split,
            changed = part_changed,
        ))
        if c.record_attempts
            push!(stats.attempts, Dict{String, Any}(
                "time" => t,
                "h" => h,
                "groups" => copy(part.groups_list),
                "status" => "accepted",
                "alpha" => alp,
                "tau" => tau,
            ))
        end

        t = t_next
        copyto!(y, y_cand)
        copyto!(ws.w0, ws.w1)
        jac_fresh = false
        consecutive_rejections = 0
        stats.accepted_steps += 1
        if use_zero_fallback
            stats.fallback_count += 1
            use_zero_fallback = false
            fac_obj = nothing
            has_lu_h = false
        end

        ymin = _vec_min(y)
        if ymin < stats.min_accepted_internal
            stats.min_accepted_internal = ymin
        end
        comm_pe = _pool_error(solver, y, pool_denom)
        if comm_pe > stats.max_committed_pool_error
            stats.max_committed_pool_error = comm_pe
        end
        if tau > stats.max_positivity_tau
            stats.max_positivity_tau = tau
        end
        if alp < stats.min_positivity_alpha
            stats.min_positivity_alpha = alp
        end
        if alp < 1.0
            stats.guarded_steps += 1
        end

        if _apply_events!(events, y, t, snap_t, alp, dy2)
            _record_event!(solver, stats, y, y_cand, t)
            pool_denom = _pool_baseline!(solver, y)
            if times[out_idx - 1] == t
                out[:, out_idx - 1] .= y
            end
            # Keep the step controller and topology. Refresh all state-dependent data.
            if t < t_end
                _eval_flux!(ws.w0, solver, y, stats) ||
                    throw(PERSOError("Invalid reaction flux after event at t=$t", stats))
                use_zero_fallback = false
                G_F_act = nothing
                fac_obj = nothing
                has_lu_h = false
                has_lu_fg = false
                acc_at_refresh = stats.accepted_steps - c.group_every
            end
        end

        fac = min(5.0, 0.9 * (max(err_norm, 1e-12)^(-1.0 / step_order)))
        if fac >= 1.25 || fac <= 0.8
            h *= fac
        end
    end

    if t != t_end || out_idx <= n_times
        throw(PERSOError("PERSO did not reach t_end: t=$t/$t_end, accepted=$(stats.accepted_steps)", stats))
    end

    out_bad = false
    @inbounds for j in 1:n_times
        for i in 1:n_states
            val = out[i, j]
            if !isfinite(val) || val < -1e-12 * solver.scale[i]
                out_bad = true
                break
            end
        end
        out_bad && break
    end
    if out_bad
        throw(PERSOError("Nonfinite or significant negative returned trajectory; no clipping", stats))
    end

    stats.min_output = minimum(out)
    if solver.weights !== nothing
        diff_led = 0.0
        @inbounds for i in 1:n_states
            diff_led += solver.weights[i] * (out[i, n_times] - ws.initial[i])
        end
        stats.ledger_residual = diff_led - stats.ledger_increment
    end
    total_span = times[end] - times[1]
    stats.split_coverage = total_span > 0.0 ? stats.split_time_covered / total_span : 0.0
    stats.status = :success
    return PERSOSolution(times, out, stats)
end

"""
    integrate(solver::PERSOSolver, times; y0=nothing, reset_cache=false, events=nothing) -> PERSOSolution

Adaptive single-step PERSO integration returning states at all requested strictly increasing `times`.
With [`PresetTimeEvents`](@ref), output at an event time includes the state change.
Times must remain finite and distinct after conversion to `Float64`. Throws `PERSOError`
if the time cannot advance or the step budget runs out before the final time.
"""
function integrate(
    solver::PERSOSolver,
    times::AbstractVector{<:Real};
    reset_cache::Bool = false,
    events::Union{Nothing, AbstractEvents} = nothing,
    y0::Union{Nothing, AbstractVector{<:Real}} = nothing,
)::PERSOSolution
    t_vec = Float64.(collect(times))
    n_times = length(t_vec)
    n_times >= 2 || throw(ArgumentError("Invalid output times or state"))
    all(isfinite, t_vec) || throw(ArgumentError("Invalid output times or state"))
    @inbounds for i in 1:(n_times - 1)
        t_vec[i + 1] > t_vec[i] || throw(ArgumentError("Invalid output times or state"))
    end

    y = y0 === nothing ? copy(solver.system.y0::Vector{Float64}) : Float64.(collect(y0))
    length(y) == solver.n_states || throw(ArgumentError("Invalid output times or state"))

    start_clock = time_ns()
    reset_cache && empty!(solver.part_cache)
    c = solver.config
    rtol = _resolve_rtol(solver)

    stats = PERSOStats(
        c.variant,
        solver.order,
        rtol,
        c.positivity_kernel,
        solver.kernel_order,
        solver.dense_linalg ? :dense : c.schur_mode,
        solver.schur_setup_seconds,
        _vec_min(y),
    )

    init_bad = false
    @inbounds for i in 1:solver.n_states
        yi = y[i]
        if !isfinite(yi) || yi < -1e-12 * solver.scale[i]
            init_bad = true
            break
        end
    end
    if init_bad
        stats.status = :failed
        stats.failure_reason = "Nonfinite or significant negative initial state; no clipping"
        stats.total_seconds = (time_ns() - start_clock) * 1e-9
        throw(PERSOError(stats.failure_reason, stats))
    end

    out = Matrix{Float64}(undef, solver.n_states, n_times)
    try
        return _integrate_loop!(solver, t_vec, out, y, stats, rtol, start_clock, events)
    catch err
        stats.status = :failed
        if err isa PERSOError
            if isempty(stats.failure_reason)
                stats.failure_reason = err.msg
            end
            throw(PERSOError(stats.failure_reason, stats))
        end
        stats.failure_reason = sprint(showerror, err)
        throw(PERSOError(stats.failure_reason, stats))
    finally
        stats.total_seconds = (time_ns() - start_clock) * 1e-9
    end
end

"""
    solve(solver::PERSOSolver, times; y0=nothing, reset_cache=false, events=nothing) -> PERSOSolution

Alias for `integrate(solver, times; y0=y0)`.
"""
function solve(
    solver::PERSOSolver,
    times::AbstractVector{<:Real};
    reset_cache::Bool = false,
    events::Union{Nothing, AbstractEvents} = nothing,
    y0::Union{Nothing, AbstractVector{<:Real}} = nothing,
)::PERSOSolution
    return integrate(solver, times; y0, reset_cache, events)
end
