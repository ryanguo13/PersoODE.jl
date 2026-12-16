"""Core data structures, configurations, statistics, and exception types for PersoODE.jl."""

const PartitionRecord = NamedTuple{
    (:time, :h, :groups, :is_split, :changed),
    Tuple{Float64, Float64, Vector{Int}, Bool, Bool},
}

"""Mutable diagnostic and provenance record returned by `integrate` / `solve`."""
mutable struct PERSOStats
    variant::Symbol
    order::Int
    rtol::Float64
    positivity_kernel::Symbol
    kernel_order::Int
    schur_mode::Symbol
    schur_setup_seconds::Float64
    accepted_steps::Int
    rejected_steps::Int
    split_accepted_steps::Int
    full_accepted_steps::Int
    group_evaluations::Int
    gradient_evaluations::Int
    partition_switches::Int
    partition_builds::Int
    partition_cache_hits::Int
    event_count::Int
    controller_resets::Int
    rollback_checks::Int
    negative_trial_failures::Int
    nfev::Int
    njev::Int
    nlu::Int
    classification_seconds::Float64
    partition_seconds::Float64
    jacobian_seconds::Float64
    lu_seconds::Float64
    solve_seconds::Float64
    flux_seconds::Float64
    diagnostic_seconds::Float64
    total_seconds::Float64
    min_rhs_argument::Float64
    min_accepted_internal::Float64
    min_output::Float64
    max_committed_pool_error::Float64
    max_trial_pool_error::Float64
    max_positivity_tau::Float64
    min_positivity_alpha::Float64
    guarded_steps::Int
    ledger_increment::Float64
    ledger_quadrature_difference::Float64
    ledger_residual::Float64
    split_coverage::Float64
    split_time_covered::Float64
    clipping_count::Int
    projection_count::Int
    fallback_count::Int
    partition_history::Vector{PartitionRecord}
    attempts::Vector{Dict{String, Any}}
    status::Symbol
    failure_reason::String
end

function PERSOStats(
    variant::Symbol,
    order::Int,
    rtol::Float64,
    positivity_kernel::Symbol,
    kernel_order::Int,
    schur_mode::Symbol,
    schur_setup_seconds::Float64,
    y_min::Float64,
)
    return PERSOStats(
        variant,
        order,
        rtol,
        positivity_kernel,
        kernel_order,
        schur_mode,
        schur_setup_seconds,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0,
        0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        y_min, y_min, y_min,
        0.0, 0.0, 0.0, 1.0,
        0,
        0.0, 0.0, 0.0,
        0.0, 0.0,
        0, 0, 0,
        PartitionRecord[],
        Dict{String, Any}[],
        :running,
        "",
    )
end

"""Exception raised when PERSO integration violates safety or convergence constraints."""
struct PERSOError <: Exception
    msg::String
    stats::Union{Nothing, PERSOStats}
end

PERSOError(msg::AbstractString) = PERSOError(String(msg), nothing)
PERSOError(msg::AbstractString, stats::Union{Nothing, PERSOStats}) = PERSOError(String(msg), stats)

function Base.showerror(io::IO, e::PERSOError)
    print(io, "PERSOError: ", e.msg)
end

"""Zero-allocation wrapper for an in-place sparse flux Jacobian `(G, y) -> G` (n_rxns x n_states)."""
struct InPlaceFluxJacobian{U}
    template::SparseMatrixCSC{Float64, Int}
    update!::U
end

function (fj::InPlaceFluxJacobian)(y::AbstractVector)
    fj.update!(fj.template, y)
    return fj.template
end

struct OutOfPlaceFluxWrapper{F}
    f::F
end

function (w::OutOfPlaceFluxWrapper)(v::AbstractVector, y::AbstractVector)
    res = w.f(y)
    @inbounds for i in eachindex(v, res)
        v[i] = res[i]
    end
    return v
end

"""
    ReactionSystem(S, flux!, y0, [groups]; dependencies=nothing, flux_jac=nothing, pools=nothing)

Autonomous stoichiometric reaction network `dy/dt = S * w(y)`. Omit groups for
one group per reaction or use `groups=:auto` to pair equal and opposite columns.
Each row of `pools` is an invariant monitored by default in `PERSOSolver`.
"""
struct ReactionSystem{F, J}
    S::SparseMatrixCSC{Float64, Int}
    flux!::F
    flux_jac::J
    y0::Vector{Float64}
    groups::Vector{Vector{Int}}
    dependencies::SparseMatrixCSC{Bool, Int}
    time_dependent::Bool
    pools::Union{Nothing, SparseMatrixCSC{Float64, Int}}
end

# Keep the original positional constructor for previously prepared systems.
ReactionSystem(S, f, jac, y0, groups, dependencies, time_dependent) =
    ReactionSystem(S, f, jac, y0, groups, dependencies, time_dependent, nothing)

function _to_sparse_float(S::SparseMatrixCSC{Float64, Int})
    M = copy(S)
    dropzeros!(M)
    return M
end

function _to_sparse_float(S::AbstractMatrix)
    M = sparse(Float64.(S))
    dropzeros!(M)
    return M
end

"""
    auto_groups(S; merge_reversible=true)

Group identical stoichiometric columns in first-occurrence order. Opposite
columns join the same group when `merge_reversible` is enabled. Empty columns
remain independent because they carry no information about the reaction.
"""
auto_groups(S::AbstractMatrix; merge_reversible::Bool = true) =
    _auto_groups(_to_sparse_float(S), merge_reversible)

function _auto_groups(S, merge_reversible)
    groups = Vector{Int}[]
    indices = Dict{Vector{Tuple{Int,Float64}},Int}()
    for j in axes(S, 2)
        entries = nzrange(S, j)
        if isempty(entries)
            push!(groups, [j])
            continue
        end
        orient = merge_reversible && S.nzval[first(entries)] < 0 ? -1.0 : 1.0
        key = [(S.rowval[k], orient * S.nzval[k]) for k in entries]
        i = get!(indices, key, length(groups) + 1)
        i > length(groups) && push!(groups, Int[])
        push!(groups[i], j)
    end
    return groups
end

function _validate_and_build_system(
    S::SparseMatrixCSC{Float64, Int},
    @nospecialize(flux!),
    y0::Vector{Float64},
    groups::Vector{Vector{Int}},
    dependencies::SparseMatrixCSC{Bool, Int},
    @nospecialize(flux_jac),
    time_dependent::Bool,
    @nospecialize(pools),
)
    n_states, n_rxns = size(S)
    length(y0) == n_states || throw(ArgumentError("length(y0)=$(length(y0)) must match size(S,1)=$n_states"))
    size(dependencies) == (n_rxns, n_states) ||
        throw(ArgumentError("size(dependencies)=$(size(dependencies)) must be ($n_rxns, $n_states)"))
    !isempty(groups) || throw(ArgumentError("groups must be non-empty"))
    seen = falses(n_rxns)
    for g in groups
        !isempty(g) || throw(ArgumentError("reaction group cannot be empty"))
        for r in g
            1 <= r <= n_rxns || throw(ArgumentError("reaction index $r out of range 1:$n_rxns"))
            !seen[r] || throw(ArgumentError("reaction index $r appears in multiple groups"))
            seen[r] = true
        end
    end
    all(seen) || throw(ArgumentError("reaction groups must partition 1:$n_rxns completely"))
    pool_matrix = pools === nothing ? nothing : _to_sparse_float(pools)
    if pool_matrix !== nothing && (size(pool_matrix, 2) != n_states || !all(isfinite, nonzeros(pool_matrix)))
        throw(ArgumentError("Invalid invariant pool dimensions or values"))
    end
    return ReactionSystem(S, flux!, flux_jac, y0, groups, dependencies, time_dependent, pool_matrix)
end

function ReactionSystem(
    S::AbstractMatrix,
    @nospecialize(flux_fn),
    y0::AbstractVector{<:Real},
    @nospecialize(positional_groups = nothing);
    @nospecialize(groups = positional_groups),
    @nospecialize(pools::Union{Nothing, AbstractMatrix} = nothing),
    @nospecialize(dependencies::Union{Nothing, AbstractMatrix} = nothing),
    @nospecialize(flux_jac = nothing),
    time_dependent::Bool = false,
    is_inplace::Bool = true,
)
    S_sp = _to_sparse_float(S)
    n_states, n_rxns = size(S_sp)
    y0_vec = Float64.(collect(y0))
    grp_vec = if groups === nothing
        [Int[i] for i in 1:n_rxns]
    elseif groups === :auto
        _auto_groups(S_sp, true)
    elseif groups isa AbstractVector{<:AbstractVector{<:Integer}}
        [Int.(collect(g)) for g in groups]
    else
        throw(ArgumentError("groups must be nothing, :auto or a partition of reaction indices"))
    end
    deps_sp = if dependencies === nothing
        SparseMatrixCSC{Bool, Int}((S_sp .!= 0.0)')
    elseif dependencies isa SparseMatrixCSC{Bool, Int}
        copy(dependencies)
    else
        sparse(Bool.(dependencies .!= 0))
    end
    f_wrapped = is_inplace ? flux_fn : OutOfPlaceFluxWrapper(flux_fn)
    return _validate_and_build_system(S_sp, f_wrapped, y0_vec, grp_vec, deps_sp, flux_jac, time_dependent, pools)
end

function ReactionSystem(;
    S::AbstractMatrix,
    @nospecialize(flux = nothing),
    @nospecialize(flux! = nothing),
    y0::AbstractVector{<:Real},
    @nospecialize(groups = nothing),
    @nospecialize(pools::Union{Nothing, AbstractMatrix} = nothing),
    @nospecialize(dependencies::Union{Nothing, AbstractMatrix} = nothing),
    @nospecialize(flux_jac = nothing),
    time_dependent::Bool = false,
)
    if flux! !== nothing && flux !== nothing
        throw(ArgumentError("Specify either `flux!` or `flux`, not both"))
    elseif flux! !== nothing
        return ReactionSystem(
            S, flux!, y0, groups;
            pools = pools,
            dependencies = dependencies,
            flux_jac = flux_jac,
            time_dependent = time_dependent,
            is_inplace = true,
        )
    elseif flux !== nothing
        return ReactionSystem(
            S, flux, y0, groups;
            pools = pools,
            dependencies = dependencies,
            flux_jac = flux_jac,
            time_dependent = time_dependent,
            is_inplace = false,
        )
    else
        throw(ArgumentError("Must provide `flux!` (in-place) or `flux` (out-of-place)"))
    end
end

"""Validated Rosenbrock-W / Cayley extent-pullback tableau."""
struct PERSOTableau
    variant::Symbol
    order::Int
    stages::Int
    gamma::Float64
    A::Matrix{Float64}
    G::Matrix{Float64}
    b::Vector{Float64}
    b_hat::Vector{Float64}
    A_u::Matrix{Float64}
    C::Matrix{Float64}
    m::Vector{Float64}
    m_hat::Vector{Float64}
    m_diff::Vector{Float64}
    m_d2::Vector{Float64}
end

function _normalize_variant(v::Union{Symbol, AbstractString})::Symbol
    s = Symbol(v)
    if s === :W2 || s === :W2SA || s === :W3 || s === :W2_Cayley
        return s
    elseif String(s) == "W2-Cayley"
        return :W2_Cayley
    end
    throw(ArgumentError("Unknown PERSO variant '$v'; expected :W2, :W2_Cayley, :W2SA, or :W3"))
end

function _normalize_schur_mode(m::Union{Symbol, AbstractString})::Symbol
    s = lowercase(String(m))
    if s == "dense"
        return :dense
    elseif s == "sparse" || s == "colamd" || s == "superlu"
        return :sparse
    end
    throw(ArgumentError("Unknown schur_mode '$m'; expected :dense or :sparse"))
end

"""Configuration for `PERSOSolver`."""
struct PERSOConfig
    variant::Symbol
    target::Float64
    rtol::Union{Nothing, Float64}
    atol_factor::Float64
    positivity_kernel::Symbol
    enter::Float64
    leave::Float64
    lookahead::Float64
    slow_guard::Float64
    group_every::Int
    jac_refresh::Union{Nothing, Int}
    lu_h_tol::Float64
    schur_mode::Symbol
    schur_max_blk::Int
    schur_hub_deg::Int
    schur_use_pools::Bool
    schur_refine_steps::Int
    max_norm_weight::Float64
    max_step::Union{Nothing, Float64}
    initial_step::Union{Nothing, Float64}
    max_steps::Int
    max_rejections::Int
    timeout::Float64
    dense_output::Symbol
    record_attempts::Bool
end

function PERSOConfig(;
    variant::Union{Symbol, AbstractString} = :W3,
    target::Real = 1e-3,
    rtol::Union{Nothing, Real} = nothing,
    atol_factor::Real = 0.01,
    positivity_kernel::Union{Symbol, AbstractString} = :auto,
    enter::Real = 0.22,
    leave::Real = 0.044,
    lookahead::Real = 4.0,
    slow_guard::Real = 0.55,
    group_every::Integer = 25,
    jac_refresh::Union{Nothing, Integer} = nothing,
    lu_h_tol::Real = 0.25,
    schur_mode::Union{Symbol, AbstractString} = :dense,
    schur_max_blk::Integer = 36,
    schur_hub_deg::Integer = 12,
    schur_use_pools::Bool = false,
    schur_refine_steps::Integer = 0,
    max_norm_weight::Real = 0.5,
    max_step::Union{Nothing, Real} = nothing,
    initial_step::Union{Nothing, Real} = nothing,
    max_steps::Integer = 50_000,
    max_rejections::Integer = 32,
    timeout::Real = 120.0,
    dense_output::Union{Symbol, AbstractString} = :stage,
    record_attempts::Bool = false,
)
    var_sym = _normalize_variant(variant)
    pk_sym = Symbol(positivity_kernel)
    sm_sym = _normalize_schur_mode(schur_mode)
    do_sym = Symbol(dense_output)

    cfg = PERSOConfig(
        var_sym,
        Float64(target),
        rtol === nothing ? nothing : Float64(rtol),
        Float64(atol_factor),
        pk_sym,
        Float64(enter),
        Float64(leave),
        Float64(lookahead),
        Float64(slow_guard),
        Int(group_every),
        jac_refresh === nothing ? nothing : Int(jac_refresh),
        Float64(lu_h_tol),
        sm_sym,
        Int(schur_max_blk),
        Int(schur_hub_deg),
        schur_use_pools,
        Int(schur_refine_steps),
        Float64(max_norm_weight),
        max_step === nothing ? nothing : Float64(max_step),
        initial_step === nothing ? nothing : Float64(initial_step),
        Int(max_steps),
        Int(max_rejections),
        Float64(timeout),
        do_sym,
        record_attempts,
    )

    vals = (cfg.target, cfg.atol_factor, cfg.enter, cfg.leave, cfg.lookahead,
            cfg.slow_guard, cfg.lu_h_tol, cfg.max_norm_weight, cfg.timeout)
    if !all(isfinite, vals) ||
       min(cfg.target, cfg.atol_factor, cfg.enter, cfg.leave, cfg.lookahead, cfg.slow_guard, cfg.timeout) <= 0.0 ||
       cfg.leave > cfg.enter ||
       cfg.group_every < 1 ||
       cfg.max_steps < 1 ||
       cfg.max_rejections < 1 ||
       cfg.max_norm_weight < 0.0 ||
       cfg.schur_max_blk < 1 ||
       cfg.schur_refine_steps < 0 ||
       !(cfg.positivity_kernel in (:auto, :sigma2, :sigma3, :block_budget, :none)) ||
       !(cfg.dense_output in (:stage, :linear)) ||
       (cfg.rtol !== nothing && (!isfinite(cfg.rtol) || cfg.rtol <= 0.0)) ||
       (cfg.initial_step !== nothing && (!isfinite(cfg.initial_step) || cfg.initial_step <= 0.0)) ||
       (cfg.max_step !== nothing && (!isfinite(cfg.max_step) || cfg.max_step <= 0.0))
        throw(ArgumentError("Invalid PERSOConfig"))
    end
    return cfg
end

"""Solution returned by `integrate` and `solve`."""
struct PERSOSolution
    t::Vector{Float64}
    u::Matrix{Float64}
    stats::PERSOStats
end
