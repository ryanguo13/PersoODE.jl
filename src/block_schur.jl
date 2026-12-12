"""Structural vertex-separator block-diagonal Schur elimination for PersoODE.jl."""

function _peel_oversized_components!(
    n_states::Int,
    adj_sets::Vector{Vector{Int}},
    m_mask::Vector{Bool},
    max_blk::Int,
)
    visited = falses(n_states)
    queue = Vector{Vector{Int}}()

    for seed in 1:n_states
        (m_mask[seed] || visited[seed]) && continue
        visited[seed] = true
        comp = Int[seed]
        head = 1
        while head <= length(comp)
            u = comp[head]
            head += 1
            @inbounds for nb in adj_sets[u]
                if !m_mask[nb] && !visited[nb]
                    visited[nb] = true
                    push!(comp, nb)
                end
            end
        end
        if length(comp) > max_blk
            push!(queue, comp)
        end
    end

    in_cur = falses(n_states)
    while !isempty(queue)
        cur = pop!(queue)
        length(cur) <= max_blk && continue

        @inbounds for u in cur
            in_cur[u] = true
        end

        best_u = 0
        best_key = (-1, -1, typemin(Int))
        @inbounds for u in cur
            in_deg = 0
            for w in adj_sets[u]
                if in_cur[w]
                    in_deg += 1
                end
            end
            key = (in_deg, length(adj_sets[u]), -u)
            if key > best_key
                best_key = key
                best_u = u
            end
        end

        m_mask[best_u] = true
        in_cur[best_u] = false

        # Split remaining subgraph via BFS into connected subcomponents.
        # in_cur tracks unvisited vertices in cur \ {best_u} and clears itself.
        @inbounds for seed in cur
            in_cur[seed] || continue
            in_cur[seed] = false
            sub_comp = Int[seed]
            head = 1
            while head <= length(sub_comp)
                node = sub_comp[head]
                head += 1
                for nb in adj_sets[node]
                    if in_cur[nb]
                        in_cur[nb] = false
                        push!(sub_comp, nb)
                    end
                end
            end
            if length(sub_comp) > max_blk
                push!(queue, sub_comp)
            end
        end
    end
    return nothing
end

"""
    build_structural_separator(adj_csc::SparseMatrixCSC; pools=nothing, max_blk::Int=36, use_pools::Bool=false, hub_deg::Int=12)

Build a vertex separator `M` so the induced subgraph on `V \\ M` decomposes into
disconnected blocks of size at most `max_blk` with zero cross-block edges.
"""
function build_structural_separator(
    adj_csc::SparseMatrixCSC;
    pools = nothing,
    max_blk::Int = 36,
    use_pools::Bool = false,
    hub_deg::Int = 12,
)
    max_blk >= 1 || throw(ArgumentError("max_blk must be >= 1"))
    n_states = size(adj_csc, 1)
    size(adj_csc, 2) == n_states ||
        throw(DimensionMismatch("adj_csc must be square, got $(size(adj_csc))"))

    adj_nz = SparseMatrixCSC{Bool, Int}(adj_csc .!= 0)
    dropzeros!(adj_nz)
    adj_sym = adj_nz .| permutedims(adj_nz)

    adj_sets = Vector{Vector{Int}}(undef, n_states)
    colptr = adj_sym.colptr
    rowval = adj_sym.rowval
    nzval = adj_sym.nzval
    @inbounds for i in 1:n_states
        nbs = Int[]
        for p in colptr[i]:(colptr[i + 1] - 1)
            if nzval[p]
                nb = rowval[p]
                if nb != i
                    push!(nbs, nb)
                end
            end
        end
        adj_sets[i] = nbs
    end

    m_mask = falses(n_states)
    m_vec = Vector{Bool}(m_mask)
    used_pools = use_pools && (pools !== nothing)

    if used_pools
        p_csc = pools isa SparseMatrixCSC ? copy(pools) : sparse(pools)
        dropzeros!(p_csc)
        n_pools, p_cols = size(p_csc)
        p_cols == n_states ||
            throw(DimensionMismatch("pools must have $n_states columns, got $p_cols"))

        row_nnz = zeros(Int, n_pools)
        col_nnz = zeros(Int, n_states)
        @inbounds for v in 1:n_states
            c_start = p_csc.colptr[v]
            c_end = p_csc.colptr[v + 1] - 1
            col_nnz[v] = c_end - c_start + 1
            for p in c_start:c_end
                row_nnz[p_csc.rowval[p]] += 1
            end
        end

        pool_of = fill(-1, n_states)
        @inbounds for v in 1:n_states
            if col_nnz[v] != 1
                m_vec[v] = true
            else
                r = p_csc.rowval[p_csc.colptr[v]]
                if row_nnz[r] > max_blk
                    m_vec[v] = true
                else
                    pool_of[v] = r
                end
            end
        end

        # Eliminate any cross-pool edge among non-separator vertices.
        @inbounds for u in 1:n_states
            m_vec[u] && continue
            ru = pool_of[u]
            for v in adj_sets[u]
                if !m_vec[v] && pool_of[v] != ru
                    if length(adj_sets[u]) >= length(adj_sets[v])
                        m_vec[u] = true
                        break
                    else
                        m_vec[v] = true
                    end
                end
            end
        end
    else
        @inbounds for i in 1:n_states
            if length(adj_sets[i]) > hub_deg
                m_vec[i] = true
            end
        end
    end

    _peel_oversized_components!(n_states, adj_sets, m_vec, max_blk)

    # Recompute exact final connected components on V \ M.
    block_id = fill(-1, n_states)
    blocks_global = Vector{Vector{Int}}()
    visited = falses(n_states)
    next_bid = 1

    for seed in 1:n_states
        (m_vec[seed] || visited[seed]) && continue
        visited[seed] = true
        nodes = Int[seed]
        head = 1
        while head <= length(nodes)
            u = nodes[head]
            head += 1
            @inbounds for nb in adj_sets[u]
                if !m_vec[nb] && !visited[nb]
                    visited[nb] = true
                    push!(nodes, nb)
                end
            end
        end
        if length(nodes) > max_blk
            throw(PERSOError("Separator invariant violated: oversized block"))
        end
        sort!(nodes)
        @inbounds for u in nodes
            block_id[u] = next_bid
        end
        push!(blocks_global, nodes)
        next_bid += 1
    end

    @inbounds for u in 1:n_states
        m_vec[u] && continue
        bu = block_id[u]
        for v in adj_sets[u]
            if !m_vec[v] && block_id[v] != bu
                throw(PERSOError("Separator invariant violated: cross-block edge ($u, $v)"))
            end
        end
    end

    M_global = findall(m_vec)
    max_block_size = isempty(blocks_global) ? 0 : maximum(length, blocks_global)
    return (;
        n_states,
        M_mask = m_vec,
        M_global,
        block_id,
        blocks_global,
        n_hubs = length(M_global),
        n_blocks = length(blocks_global),
        max_block_size,
        used_pools,
    )
end

"""Bucket metadata for contiguous batched `s × s` blocks in `ee_buf`."""
struct SchurBucket
    s::Int
    n_b::Int
    e0::Int
    e1::Int
    b0::Int
    b1::Int
end

"""Factored block inverses for a bucket of `n_b` blocks of size `s × s`."""
struct SchurInvBucket
    s::Int
    n_b::Int
    e0::Int
    e1::Int
    inv_1x1::Vector{Float64}
    inv_blk::Array{Float64, 3}
end

"""Permutation and bucket layout descriptor for an active state subspace."""
struct SchurDescriptor
    active_states::Vector{Int}
    n_act::Int
    n_M::Int
    n_E::Int
    perm::Vector{Int}
    inv_perm::Vector{Int}
    buckets::Vector{SchurBucket}
    bucket_base::Vector{Int}
    bucket_stride::Vector{Int}
    e_local_off::Vector{Int}
    ee_diag_offsets::Vector{Int}
    total_ee::Int
end

"""Factored representation of `(alpha * I - c_bdf * J_F_act)` with preallocated solve buffers."""
mutable struct SchurFactor
    n_act::Int
    n_M::Int
    n_E::Int
    perm::Vector{Int}
    inv_buckets::Vector{SchurInvBucket}
    A_ME::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    W_E::Union{Nothing, Matrix{Float64}}
    W_E_sparse::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    schur_mode::Symbol
    schur_dense::Union{Nothing, LU{Float64, Matrix{Float64}, Vector{Int}}}
    schur_sparse::Union{Nothing, SparseArrays.UMFPACK.UmfpackLU{Float64, Int}}
    alpha::Float64
    c_bdf::Float64
    S_act::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    G_act::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    J_act::Union{Nothing, SparseMatrixCSC{Float64, Int}}
    refine_tol::Float64
    max_refine_steps::Int
    rhs_p::Vector{Float64}
    y_E::Vector{Float64}
    rhs_M::Vector{Float64}
    dx_M::Vector{Float64}
    dx_E::Vector{Float64}
    res::Vector{Float64}
    dx_corr::Vector{Float64}
    dx_try::Vector{Float64}
    tmp_G::Vector{Float64}
end

"""Block-diagonal Schur elimination engine over arbitrary active state subspaces."""
struct StructuralBlockSchur
    n_states::Int
    M_mask::Vector{Bool}
    M_global::Vector{Int}
    block_id::Vector{Int}
    blocks_global::Vector{Vector{Int}}
    max_block_size::Int
    schur_mode::Symbol
    refine_tol::Float64
    max_refine_steps::Int
    desc_cache::Dict{Vector{Int}, SchurDescriptor}
end

function StructuralBlockSchur(
    adj_csc::SparseMatrixCSC;
    pools = nothing,
    max_blk::Int = 36,
    schur_mode::Union{Symbol, AbstractString} = :dense,
    use_pools::Union{Nothing, Bool} = nothing,
    hub_deg::Int = 12,
    refine_tol::Real = 1e-10,
    max_refine_steps::Integer = 2,
)
    sm = _normalize_schur_mode(schur_mode)
    up = use_pools === nothing ? (pools !== nothing) : use_pools
    sep = build_structural_separator(
        adj_csc;
        pools = pools,
        max_blk = max_blk,
        use_pools = up,
        hub_deg = hub_deg,
    )
    return StructuralBlockSchur(
        sep.n_states,
        sep.M_mask,
        sep.M_global,
        sep.block_id,
        sep.blocks_global,
        sep.max_block_size,
        sm,
        Float64(refine_tol),
        Int(max_refine_steps),
        Dict{Vector{Int}, SchurDescriptor}(),
    )
end

function StructuralBlockSchur(adj::AbstractMatrix; kwargs...)
    return StructuralBlockSchur(sparse(adj); kwargs...)
end

"""
    build_desc(bs::StructuralBlockSchur, active_states::AbstractVector{<:Integer}) -> SchurDescriptor

Compute (or retrieve cached) permutation and bucket scatter descriptor for `active_states`.
"""
function build_desc(
    bs::StructuralBlockSchur,
    active_states::AbstractVector{<:Integer},
)::SchurDescriptor
    act = active_states isa Vector{Int} ? active_states : Int.(collect(active_states))
    cached = get(bs.desc_cache, act, nothing)
    if cached !== nothing
        return cached
    end

    n_act = length(act)
    m_loc = Int[]
    e_loc = Int[]
    M_mask = bs.M_mask
    n_states = bs.n_states
    @inbounds for i in 1:n_act
        st = act[i]
        1 <= st <= n_states || throw(BoundsError(M_mask, st))
        if M_mask[st]
            push!(m_loc, i)
        else
            push!(e_loc, i)
        end
    end

    n_M = length(m_loc)
    n_E = length(e_loc)

    if n_E > 0
        bid_to_idx = Dict{Int, Int}()
        u_bids = Int[]
        groups_e = Vector{Vector{Int}}()
        @inbounds for k in 1:n_E
            loc = e_loc[k]
            bid = bs.block_id[act[loc]]
            gidx = get(bid_to_idx, bid, 0)
            if gidx == 0
                push!(u_bids, bid)
                push!(groups_e, Int[loc])
                bid_to_idx[bid] = length(u_bids)
            else
                push!(groups_e[gidx], loc)
            end
        end

        n_u = length(u_bids)
        blk_order = sortperm(1:n_u; by = g -> (length(groups_e[g]), u_bids[g]))

        e_loc_ord = Vector{Int}(undef, n_E)
        buckets = SchurBucket[]
        bucket_base = Vector{Int}(undef, n_E)
        bucket_stride = Vector{Int}(undef, n_E)
        e_local_off = Vector{Int}(undef, n_E)
        ee_diag_offsets = Vector{Int}(undef, n_E)

        e_cursor = 0
        buf_cursor = 0
        diag_idx = 1
        idx = 1
        while idx <= n_u
            s = length(groups_e[blk_order[idx]])
            run_end = idx
            while run_end < n_u && length(groups_e[blk_order[run_end + 1]]) == s
                run_end += 1
            end
            n_b = run_end - idx + 1
            span_e = n_b * s
            span_buf = n_b * s * s
            e0 = e_cursor + 1
            e1 = e_cursor + span_e
            b0 = buf_cursor + 1
            b1 = buf_cursor + span_buf
            push!(buckets, SchurBucket(s, n_b, e0, e1, b0, b1))

            @inbounds for b_local in 1:n_b
                nodes = groups_e[blk_order[idx + b_local - 1]]
                blk_base = b0 + (b_local - 1) * (s * s)
                e_blk_base = e_cursor + (b_local - 1) * s
                for r in 1:s
                    e_pos = e_blk_base + r
                    e_loc_ord[e_pos] = nodes[r]
                    bucket_base[e_pos] = blk_base
                    bucket_stride[e_pos] = s
                    e_local_off[e_pos] = r - 1
                    ee_diag_offsets[diag_idx] = blk_base + (r - 1) * (s + 1)
                    diag_idx += 1
                end
            end

            e_cursor = e1
            buf_cursor = b1
            idx = run_end + 1
        end
        total_ee = buf_cursor
    else
        e_loc_ord = Int[]
        buckets = SchurBucket[]
        bucket_base = Int[]
        bucket_stride = Int[]
        e_local_off = Int[]
        ee_diag_offsets = Int[]
        total_ee = 0
    end

    perm = Vector{Int}(undef, n_act)
    @inbounds for i in 1:n_M
        perm[i] = m_loc[i]
    end
    @inbounds for i in 1:n_E
        perm[n_M + i] = e_loc_ord[i]
    end

    inv_perm = Vector{Int}(undef, n_act)
    @inbounds for i in 1:n_act
        inv_perm[perm[i]] = i
    end

    act_copy = copy(act)
    desc = SchurDescriptor(
        act_copy,
        n_act,
        n_M,
        n_E,
        perm,
        inv_perm,
        buckets,
        bucket_base,
        bucket_stride,
        e_local_off,
        ee_diag_offsets,
        total_ee,
    )
    bs.desc_cache[act_copy] = desc
    return desc
end

function _sort_me_col!(rows::Vector{Int}, vals::Vector{Float64}, col_start::Int, col_end::Int)
    len = col_end - col_start + 1
    len <= 1 && return nothing
    # Insertion sort for rare non-canonical input column
    @inbounds for i in (col_start + 1):col_end
        r = rows[i]
        v = vals[i]
        j = i - 1
        while j >= col_start && rows[j] > r
            rows[j + 1] = rows[j]
            vals[j + 1] = vals[j]
            j -= 1
        end
        rows[j + 1] = r
        vals[j + 1] = v
    end
    return nothing
end

"""
    factor_schur(bs::StructuralBlockSchur, J_F_act::SparseMatrixCSC{Float64, Int}, c_bdf::Float64; desc=nothing, active_states=nothing, alpha=1.0, S_act=nothing, G_act=nothing) -> SchurFactor

Factor `(alpha * I - c_bdf * J_F_act)` via block-diagonal elimination and Schur complement.
"""
function factor_schur(
    bs::StructuralBlockSchur,
    J_F_act::SparseMatrixCSC{Float64, Int},
    c_bdf::Float64;
    desc::Union{Nothing, SchurDescriptor} = nothing,
    active_states::Union{Nothing, AbstractVector{<:Integer}} = nothing,
    alpha::Float64 = 1.0,
    S_act = nothing,
    G_act = nothing,
)::SchurFactor
    if desc === nothing
        act_arg = active_states === nothing ? (1:bs.n_states) : active_states
        desc = build_desc(bs, act_arg)
    end

    n_act = desc.n_act
    n_M = desc.n_M
    n_E = desc.n_E
    size(J_F_act) == (n_act, n_act) ||
        throw(DimensionMismatch("J_F_act size $(size(J_F_act)) must be ($n_act, $n_act)"))

    if n_act == 0
        return SchurFactor(
            0, 0, 0, desc.perm, SchurInvBucket[], nothing, nothing, nothing,
            bs.schur_mode, nothing, nothing, alpha, c_bdf,
            nothing, nothing, nothing, bs.refine_tol, bs.max_refine_steps,
            Float64[], Float64[], Float64[], Float64[], Float64[],
            Float64[], Float64[], Float64[], Float64[],
        )
    end

    perm = desc.perm
    inv_perm = desc.inv_perm
    J_colptr = J_F_act.colptr
    J_rowval = J_F_act.rowval
    J_nzval = J_F_act.nzval

    inv_buckets = SchurInvBucket[]
    A_ME = nothing

    if n_E > 0
        ee_buf = zeros(Float64, desc.total_ee)
        @inbounds for d_off in desc.ee_diag_offsets
            ee_buf[d_off] = alpha
        end

        bucket_base = desc.bucket_base
        bucket_stride = desc.bucket_stride
        e_local_off = desc.e_local_off

        if n_M > 0
            me_colptr = Vector{Int}(undef, n_E + 1)
            me_rowval = Int[]
            me_nzval = Float64[]
            sizehint!(me_rowval, min(nnz(J_F_act), n_E * n_M))
            sizehint!(me_nzval, min(nnz(J_F_act), n_E * n_M))

            @inbounds for ec in 1:n_E
                col = perm[n_M + ec]
                ec_base = bucket_base[ec]
                ec_col_off = ec_base + e_local_off[ec] * bucket_stride[ec]
                col_start = length(me_rowval) + 1
                me_colptr[ec] = col_start
                prev_pr = 0
                need_sort = false

                for p in J_colptr[col]:(J_colptr[col + 1] - 1)
                    pr = inv_perm[J_rowval[p]]
                    v = -c_bdf * J_nzval[p]
                    if pr <= n_M
                        push!(me_rowval, pr)
                        push!(me_nzval, v)
                        if pr <= prev_pr
                            need_sort = true
                        end
                        prev_pr = pr
                    else
                        er = pr - n_M
                        if bucket_base[er] != ec_base
                            throw(PERSOError("Separator invariant violated: cross-block Jacobian entry"))
                        end
                        flat = ec_col_off + e_local_off[er]
                        ee_buf[flat] += v
                    end
                end
                if need_sort
                    _sort_me_col!(me_rowval, me_nzval, col_start, length(me_rowval))
                end
            end
            me_colptr[n_E + 1] = length(me_rowval) + 1
            A_ME = SparseMatrixCSC{Float64, Int}(n_M, n_E, me_colptr, me_rowval, me_nzval)
        else
            @inbounds for ec in 1:n_E
                col = perm[ec]
                ec_base = bucket_base[ec]
                ec_col_off = ec_base + e_local_off[ec] * bucket_stride[ec]
                for p in J_colptr[col]:(J_colptr[col + 1] - 1)
                    er = inv_perm[J_rowval[p]]
                    if bucket_base[er] != ec_base
                        throw(PERSOError("Separator invariant violated: cross-block Jacobian entry"))
                    end
                    flat = ec_col_off + e_local_off[er]
                    ee_buf[flat] += -c_bdf * J_nzval[p]
                end
            end
        end

        for bkt in desc.buckets
            s = bkt.s
            n_b = bkt.n_b
            if s == 1
                inv_1x1 = Vector{Float64}(undef, n_b)
                @inbounds for k in 1:n_b
                    d = ee_buf[bkt.b0 + k - 1]
                    if d == 0.0 || !isfinite(d)
                        throw(LinearAlgebra.SingularException(k))
                    end
                    inv_1x1[k] = 1.0 / d
                end
                push!(inv_buckets, SchurInvBucket(1, n_b, bkt.e0, bkt.e1, inv_1x1, Array{Float64, 3}(undef, 0, 0, 0)))
            else
                blk_3d = reshape(view(ee_buf, bkt.b0:bkt.b1), s, s, n_b)
                inv_blk = zeros(Float64, s, s, n_b)
                @inbounds for b in 1:n_b
                    blk_b = view(blk_3d, :, :, b)
                    if !all(isfinite, blk_b)
                        throw(LinearAlgebra.SingularException(0))
                    end
                    inv_b = view(inv_blk, :, :, b)
                    for k in 1:s
                        inv_b[k, k] = 1.0
                    end
                    F_b = lu!(blk_b; check = false)
                    if !issuccess(F_b)
                        throw(LinearAlgebra.SingularException(F_b.info))
                    end
                    ldiv!(F_b, inv_b)
                    if !all(isfinite, inv_b)
                        throw(LinearAlgebra.SingularException(0))
                    end
                end
                push!(inv_buckets, SchurInvBucket(s, n_b, bkt.e0, bkt.e1, Float64[], inv_blk))
            end
        end
    end

    if n_M == 0
        return SchurFactor(
            n_act, 0, n_E, perm, inv_buckets, nothing, nothing, nothing,
            bs.schur_mode, nothing, nothing, alpha, c_bdf,
            nothing, nothing, nothing, bs.refine_tol, bs.max_refine_steps,
            Vector{Float64}(undef, n_act),
            Vector{Float64}(undef, n_E),
            Float64[],
            Float64[],
            Vector{Float64}(undef, n_E),
            Float64[], Float64[], Float64[], Float64[],
        )
    end

    W_E = nothing
    W_E_sparse = nothing
    schur_dense = nothing
    schur_sparse = nothing

    if bs.schur_mode === :dense
        A_MM = zeros(Float64, n_M, n_M)
        @inbounds for i in 1:n_M
            A_MM[i, i] = alpha
        end

        if n_E > 0
            A_EM = zeros(Float64, n_E, n_M)
            @inbounds for mc in 1:n_M
                col = perm[mc]
                for p in J_colptr[col]:(J_colptr[col + 1] - 1)
                    pr = inv_perm[J_rowval[p]]
                    v = -c_bdf * J_nzval[p]
                    if pr <= n_M
                        A_MM[pr, mc] += v
                    else
                        A_EM[pr - n_M, mc] += v
                    end
                end
            end

            W_E_mat = Matrix{Float64}(undef, n_E, n_M)
            for ib in inv_buckets
                if ib.s == 1
                    inv_1x1 = ib.inv_1x1
                    e0 = ib.e0
                    @inbounds for j in 1:n_M
                        for k in 1:ib.n_b
                            row = e0 + k - 1
                            W_E_mat[row, j] = inv_1x1[k] * A_EM[row, j]
                        end
                    end
                else
                    s = ib.s
                    n_b = ib.n_b
                    e0 = ib.e0
                    inv_blk = ib.inv_blk
                    @inbounds for b in 1:n_b
                        r0 = e0 + (b - 1) * s
                        r1 = r0 + s - 1
                        mul!(view(W_E_mat, r0:r1, :), view(inv_blk, :, :, b), view(A_EM, r0:r1, :))
                    end
                end
            end
            W_E = W_E_mat
            mul!(A_MM, A_ME::SparseMatrixCSC{Float64, Int}, W_E_mat, -1.0, 1.0)
        else
            @inbounds for mc in 1:n_M
                col = perm[mc]
                for p in J_colptr[col]:(J_colptr[col + 1] - 1)
                    pr = inv_perm[J_rowval[p]]
                    A_MM[pr, mc] += -c_bdf * J_nzval[p]
                end
            end
        end

        if !all(isfinite, A_MM)
            throw(LinearAlgebra.SingularException(0))
        end
        F_d = lu!(A_MM; check = false)
        if !issuccess(F_d)
            throw(LinearAlgebra.SingularException(F_d.info))
        end
        @inbounds for i in 1:n_M
            if F_d.factors[i, i] == 0.0 || !isfinite(F_d.factors[i, i])
                throw(LinearAlgebra.SingularException(i))
            end
        end
        schur_dense = F_d
    else
        mm_colptr = Vector{Int}(undef, n_M + 1)
        mm_rowval = Int[]
        mm_nzval = Float64[]
        sizehint!(mm_rowval, nnz(J_F_act) + n_M)
        sizehint!(mm_nzval, nnz(J_F_act) + n_M)

        em_colptr = n_E > 0 ? Vector{Int}(undef, n_M + 1) : Int[]
        em_rowval = Int[]
        em_nzval = Float64[]
        if n_E > 0
            sizehint!(em_rowval, nnz(J_F_act))
            sizehint!(em_nzval, nnz(J_F_act))
        end

        @inbounds for mc in 1:n_M
            col = perm[mc]
            mm_start = length(mm_rowval) + 1
            mm_colptr[mc] = mm_start
            mm_prev = 0
            mm_sort = false
            has_diag = false

            if n_E > 0
                em_start = length(em_rowval) + 1
                em_colptr[mc] = em_start
                em_prev = 0
                em_sort = false
                for p in J_colptr[col]:(J_colptr[col + 1] - 1)
                    pr = inv_perm[J_rowval[p]]
                    v = -c_bdf * J_nzval[p]
                    if pr <= n_M
                        if pr == mc
                            v += alpha
                            has_diag = true
                        end
                        push!(mm_rowval, pr)
                        push!(mm_nzval, v)
                        if pr <= mm_prev
                            mm_sort = true
                        end
                        mm_prev = pr
                    else
                        er = pr - n_M
                        push!(em_rowval, er)
                        push!(em_nzval, v)
                        if er <= em_prev
                            em_sort = true
                        end
                        em_prev = er
                    end
                end
                if em_sort
                    _sort_me_col!(em_rowval, em_nzval, em_start, length(em_rowval))
                end
            else
                for p in J_colptr[col]:(J_colptr[col + 1] - 1)
                    pr = inv_perm[J_rowval[p]]
                    v = -c_bdf * J_nzval[p]
                    if pr == mc
                        v += alpha
                        has_diag = true
                    end
                    push!(mm_rowval, pr)
                    push!(mm_nzval, v)
                    if pr <= mm_prev
                        mm_sort = true
                    end
                    mm_prev = pr
                end
            end

            if !has_diag
                push!(mm_rowval, mc)
                push!(mm_nzval, alpha)
                if mc <= mm_prev
                    mm_sort = true
                end
            end
            if mm_sort
                _sort_me_col!(mm_rowval, mm_nzval, mm_start, length(mm_rowval))
            end
        end
        mm_colptr[n_M + 1] = length(mm_rowval) + 1
        A_MM_sp = SparseMatrixCSC{Float64, Int}(n_M, n_M, mm_colptr, mm_rowval, mm_nzval)

        if n_E > 0
            em_colptr[n_M + 1] = length(em_rowval) + 1
            A_EM_sp = SparseMatrixCSC{Float64, Int}(n_E, n_M, em_colptr, em_rowval, em_nzval)

            ee_nnz = 0
            for ib in inv_buckets
                ee_nnz += ib.n_b * ib.s * ib.s
            end
            ee_colptr = Vector{Int}(undef, n_E + 1)
            ee_rowval = Vector{Int}(undef, ee_nnz)
            ee_nzval = Vector{Float64}(undef, ee_nnz)
            pos = 1
            col_cursor = 1
            @inbounds for ib in inv_buckets
                s = ib.s
                if s == 1
                    inv_1x1 = ib.inv_1x1
                    e0 = ib.e0
                    for k in 1:ib.n_b
                        row = e0 + k - 1
                        ee_colptr[col_cursor] = pos
                        ee_rowval[pos] = row
                        ee_nzval[pos] = inv_1x1[k]
                        pos += 1
                        col_cursor += 1
                    end
                else
                    e0 = ib.e0
                    inv_blk = ib.inv_blk
                    for b in 1:ib.n_b
                        r0 = e0 + (b - 1) * s
                        for j in 1:s
                            ee_colptr[col_cursor] = pos
                            for i in 1:s
                                ee_rowval[pos] = r0 + i - 1
                                ee_nzval[pos] = inv_blk[i, j, b]
                                pos += 1
                            end
                            col_cursor += 1
                        end
                    end
                end
            end
            ee_colptr[n_E + 1] = pos
            A_EE_inv = SparseMatrixCSC{Float64, Int}(n_E, n_E, ee_colptr, ee_rowval, ee_nzval)

            W_E_sp = A_EE_inv * A_EM_sp
            W_E_sparse = W_E_sp
            S_schur_sp = A_MM_sp - (A_ME::SparseMatrixCSC{Float64, Int}) * W_E_sp
            dropzeros!(S_schur_sp)
        else
            S_schur_sp = A_MM_sp
            dropzeros!(S_schur_sp)
        end

        if !all(isfinite, S_schur_sp.nzval)
            throw(LinearAlgebra.SingularException(0))
        end
        F_s = lu(S_schur_sp; check = false)
        if !issuccess(F_s)
            throw(LinearAlgebra.SingularException(0))
        end
        schur_sparse = F_s
    end

    S_act_sp = nothing
    G_act_sp = nothing
    J_act_sp = nothing
    tmp_G_len = 0
    if bs.max_refine_steps > 0
        if S_act !== nothing && G_act !== nothing
            S_act_sp = S_act isa SparseMatrixCSC{Float64, Int} ? copy(S_act) : sparse(Float64.(S_act))
            G_act_sp = G_act isa SparseMatrixCSC{Float64, Int} ? copy(G_act) : sparse(Float64.(G_act))
            tmp_G_len = size(G_act_sp, 1)
        else
            J_act_sp = copy(J_F_act)
        end
    end

    res_buf = bs.max_refine_steps > 0 ? Vector{Float64}(undef, n_act) : Float64[]
    dx_corr_buf = bs.max_refine_steps > 0 ? Vector{Float64}(undef, n_act) : Float64[]
    dx_try_buf = bs.max_refine_steps > 0 ? Vector{Float64}(undef, n_act) : Float64[]
    tmp_G_buf = tmp_G_len > 0 ? Vector{Float64}(undef, tmp_G_len) : Float64[]

    return SchurFactor(
        n_act,
        n_M,
        n_E,
        perm,
        inv_buckets,
        A_ME,
        W_E,
        W_E_sparse,
        bs.schur_mode,
        schur_dense,
        schur_sparse,
        alpha,
        c_bdf,
        S_act_sp,
        G_act_sp,
        J_act_sp,
        bs.refine_tol,
        bs.max_refine_steps,
        Vector{Float64}(undef, n_act),
        Vector{Float64}(undef, n_E),
        Vector{Float64}(undef, n_M),
        Vector{Float64}(undef, n_M),
        Vector{Float64}(undef, n_E),
        res_buf,
        dx_corr_buf,
        dx_try_buf,
        tmp_G_buf,
    )
end

@inline function _maxabs(v::AbstractVector{Float64})::Float64
    mx = 0.0
    @inbounds for i in eachindex(v)
        a = abs(v[i])
        if !isfinite(a) || a > mx
            mx = a
        end
    end
    return mx
end

function _solve_once!(dx::Vector{Float64}, fac::SchurFactor, rhs::AbstractVector{Float64})::Vector{Float64}
    n_act = fac.n_act
    n_M = fac.n_M
    n_E = fac.n_E
    n_act == 0 && return dx

    perm = fac.perm
    rhs_p = fac.rhs_p
    @inbounds for i in 1:n_act
        rhs_p[i] = rhs[perm[i]]
    end

    if n_E > 0
        y_E = fac.y_E
        @inbounds for ib in fac.inv_buckets
            if ib.s == 1
                inv_1x1 = ib.inv_1x1
                e0 = ib.e0
                for k in 1:ib.n_b
                    idx = e0 + k - 1
                    y_E[idx] = inv_1x1[k] * rhs_p[n_M + idx]
                end
            else
                s = ib.s
                n_b = ib.n_b
                e0 = ib.e0
                inv_blk = ib.inv_blk
                for b in 1:n_b
                    r0 = e0 + (b - 1) * s
                    r1 = r0 + s - 1
                    mul!(view(y_E, r0:r1), view(inv_blk, :, :, b), view(rhs_p, (n_M + r0):(n_M + r1)))
                end
            end
        end
    end

    if n_M > 0
        rhs_M = fac.rhs_M
        @inbounds for i in 1:n_M
            rhs_M[i] = rhs_p[i]
        end
        if n_E > 0
            mul!(rhs_M, fac.A_ME::SparseMatrixCSC{Float64, Int}, fac.y_E, -1.0, 1.0)
        end
        dx_M = fac.dx_M
        if fac.schur_mode === :dense
            ldiv!(dx_M, fac.schur_dense::LU{Float64, Matrix{Float64}, Vector{Int}}, rhs_M)
        else
            ldiv!(dx_M, fac.schur_sparse::SparseArrays.UMFPACK.UmfpackLU{Float64, Int}, rhs_M)
        end
        @inbounds for i in 1:n_M
            dx[perm[i]] = dx_M[i]
        end
    end

    if n_E > 0
        dx_E = fac.dx_E
        y_E = fac.y_E
        @inbounds for i in 1:n_E
            dx_E[i] = y_E[i]
        end
        if n_M > 0
            if fac.schur_mode === :dense
                mul!(dx_E, fac.W_E::Matrix{Float64}, fac.dx_M, -1.0, 1.0)
            else
                mul!(dx_E, fac.W_E_sparse::SparseMatrixCSC{Float64, Int}, fac.dx_M, -1.0, 1.0)
            end
        end
        @inbounds for i in 1:n_E
            dx[perm[n_M + i]] = dx_E[i]
        end
    end

    @inbounds for i in 1:n_act
        if !isfinite(dx[i])
            throw(LinearAlgebra.SingularException(0))
        end
    end
    return dx
end

function _residual!(fac::SchurFactor, rhs::AbstractVector{Float64}, dx::Vector{Float64})::Bool
    res = fac.res
    n_act = fac.n_act
    alpha = fac.alpha
    c_bdf = fac.c_bdf
    S_act = fac.S_act
    G_act = fac.G_act
    if S_act !== nothing && G_act !== nothing
        tmp_G = fac.tmp_G
        mul!(tmp_G, G_act, dx)
        @inbounds for k in eachindex(tmp_G)
            tmp_G[k] *= c_bdf
        end
        mul!(res, S_act, tmp_G)
        @inbounds for i in 1:n_act
            res[i] = rhs[i] - alpha * dx[i] + res[i]
        end
        return true
    end
    J_act = fac.J_act
    if J_act !== nothing
        mul!(res, J_act, dx)
        @inbounds for i in 1:n_act
            res[i] = rhs[i] - alpha * dx[i] + c_bdf * res[i]
        end
        return true
    end
    return false
end

"""
    solve!(dx::Vector{Float64}, fac::SchurFactor, rhs::AbstractVector{Float64}) -> Vector{Float64}

Solve `(alpha * I - c_bdf * J_F_act) * dx = rhs` in-place with zero allocations,
optionally performing iterative refinement if `fac.max_refine_steps > 0`.
"""
function solve!(dx::Vector{Float64}, fac::SchurFactor, rhs::AbstractVector{Float64})::Vector{Float64}
    n_act = fac.n_act
    length(dx) == n_act ||
        throw(DimensionMismatch("length(dx)=$(length(dx)) must match n_act=$n_act"))
    length(rhs) == n_act ||
        throw(DimensionMismatch("length(rhs)=$(length(rhs)) must match n_act=$n_act"))

    _solve_once!(dx, fac, rhs)

    if fac.max_refine_steps > 0 && fac.n_M > 0 && n_act > 0
        rhs_norm = _maxabs(rhs)
        if rhs_norm > 0.0 && _residual!(fac, rhs, dx)
            res_norm = _maxabs(fac.res)
            thresh = fac.refine_tol * rhs_norm
            if res_norm > thresh
                dx_corr = fac.dx_corr
                dx_try = fac.dx_try
                for _ in 1:fac.max_refine_steps
                    _solve_once!(dx_corr, fac, fac.res)
                    @inbounds for i in 1:n_act
                        dx_try[i] = dx[i] + dx_corr[i]
                    end
                    _residual!(fac, rhs, dx_try)
                    try_norm = _maxabs(fac.res)
                    if try_norm < res_norm
                        @inbounds for i in 1:n_act
                            dx[i] = dx_try[i]
                        end
                        res_norm = try_norm
                        if res_norm <= thresh
                            break
                        end
                    else
                        break
                    end
                end
            end
        end
    end

    return dx
end

"""
    solve(fac::SchurFactor, rhs::AbstractVector{Float64}) -> Vector{Float64}

Out-of-place Schur solve returning a newly allocated solution vector.
"""
function solve(fac::SchurFactor, rhs::AbstractVector{Float64})::Vector{Float64}
    return solve!(Vector{Float64}(undef, length(rhs)), fac, rhs)
end
