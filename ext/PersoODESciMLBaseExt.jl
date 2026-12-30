module PersoODESciMLBaseExt

import PersoODE
import SciMLBase
using LinearAlgebra: mul!

struct PERSO{S,C,K} <: SciMLBase.AbstractODEAlgorithm
    scale::S
    config::C
    solver_options::K
end

function PersoODE.PERSO(; variant=:W3, scale=nothing, pools=missing, fixed_groups=nothing,
                        ledger_weights=nothing, linear_solver_hook=nothing, kwargs...)
    options = (; fixed_groups, ledger_weights, linear_solver_hook)
    pools === missing || (options = (; options..., pools))
    return PERSO(scale, (; variant, kwargs...), options)
end

# Preserve the decomposition S * flux in the problem, including after remake.
struct ReactionRHS{S}
    system::S
    v::Vector{Float64}
    busy::Threads.Atomic{Bool}
end
ReactionRHS(sys::PersoODE.ReactionSystem) =
    ReactionRHS(sys, Vector{Float64}(undef, size(sys.S, 2)), Threads.Atomic{Bool}(false))
function (f::ReactionRHS)(du, u, p, t)
    # remake can share this RHS. Never wait for another caller: flux! may
    # yield to a nested call on the same thread.
    cached = u isa Vector{Float64} && du isa Vector{Float64} &&
             !Threads.atomic_cas!(f.busy, false, true)
    v = cached ? f.v : similar(u, size(f.system.S, 2))
    try
        f.system.flux!(v, u)
        mul!(du, f.system.S, v)
    finally
        cached && (f.busy[] = false)
    end
    return nothing
end
function SciMLBase.ODEProblem(sys::PersoODE.ReactionSystem, tspan::Tuple;
                              u0=sys.y0, p=SciMLBase.NullParameters(), kwargs...)
    return SciMLBase.ODEProblem{true}(ReactionRHS(sys), copy(u0), tspan, p; kwargs...)
end

# Values on the two sides of a stop share storage except when a callback fires.
# Only :stage stores alpha/dy2 for the step from right[j] to left[j+1].
struct DenseOutput <: SciMLBase.AbstractDiffEqInterpolation
    t::Vector{Float64}
    left::Vector{Vector{Float64}}
    right::Vector{Vector{Float64}}
    alpha::Vector{Float64}
    dy2::Vector{Vector{Float64}}
    mode::Symbol
    kernel_order::Int
end
SciMLBase.interp_summary(d::DenseOutput) = d.mode == :linear ?
    "PERSO linear" : "PERSO stage-consistent dense output"

@inline function _dense_positivity_scale(
    start::Vector{Float64},
    stop::Vector{Float64},
    dy2::Vector{Float64},
    one_minus_theta::Float64,
    theta::Float64,
    c_bub::Float64,
    kord::Int,
)::Tuple{Float64,Float64,Bool}
    tau = 0.0
    has_neg = false
    @inbounds for i in eachindex(start, stop, dy2)
        yi = one_minus_theta * start[i] + theta * stop[i]
        dyi = c_bub * dy2[i]
        if dyi < 0.0
            if !(yi > 0.0)
                return (0.0, Inf, false)
            end
            ratio = -dyi / yi
            if !has_neg || ratio > tau
                tau = ratio
                has_neg = true
            end
        end
    end
    has_neg || return (1.0, 0.0, true)
    return (PersoODE.sigma_rational(tau, kord), tau, true)
end

@inline function _dense_entry(
    start_i::Float64,
    stop_i::Float64,
    dy2_i::Float64,
    one_minus_theta::Float64,
    theta::Float64,
    c_bub::Float64,
    ok_b::Bool,
    ab::Float64,
    tau_b::Float64,
    kord::Int,
)::Float64
    yi = one_minus_theta * start_i + theta * stop_i
    ok_b || return yi
    dyi = c_bub * dy2_i
    cand = yi + ab * dyi
    if yi > 0.0 && dyi < 0.0 && cand <= 0.0
        tau_i = -dyi / yi
        rem = PersoODE._positivity_inv_denom(tau_b, kord) + max(0.0, tau_b - tau_i) * ab
        cand = yi * rem
    end
    return cand
end

@inline function _dense_eval_scalar(d::DenseOutput, j::Int, t::Real, idx::Integer)::Float64
    start, stop = d.right[j - 1], d.left[j]
    theta = Float64((t - d.t[j - 1]) / (d.t[j] - d.t[j - 1]))
    one_minus_theta = 1.0 - theta
    if d.mode === :linear
        return one_minus_theta * start[idx] + theta * stop[idx]
    end
    dy2 = d.dy2[j - 1]
    c_bub = -theta * one_minus_theta * d.alpha[j - 1]
    kord = d.kernel_order
    if kord == 0
        return (one_minus_theta * start[idx] + theta * stop[idx]) + c_bub * dy2[idx]
    end
    ab, tau_b, ok_b = _dense_positivity_scale(start, stop, dy2, one_minus_theta, theta, c_bub, kord)
    return _dense_entry(
        start[idx], stop[idx], dy2[idx],
        one_minus_theta, theta, c_bub, ok_b, ab, tau_b, kord,
    )
end

@inline _dense_eval!(out, d::DenseOutput, j::Int, t::Real, ::Nothing) =
    _dense_eval!(out, d, j, t, eachindex(d.right[j - 1]))

# Check the user's selection once per query, before any @inbounds access.
# Julia's logical index iterates the selected positions without allocating findall(mask).
@inline function _checked_indices(d::DenseOutput, idxs)
    if idxs isa Integer || idxs isa AbstractVector{<:Integer}
        state = first(d.left)
        indices = only(to_indices(state, (idxs,)))
        checkbounds(state, indices)
        return indices
    end
    return idxs
end

function _dense_eval!(out, d::DenseOutput, j::Int, t::Real, idxs::AbstractVector{<:Integer})
    start, stop = d.right[j - 1], d.left[j]
    theta = Float64((t - d.t[j - 1]) / (d.t[j] - d.t[j - 1]))
    one_minus_theta = 1.0 - theta
    if d.mode === :linear
        @inbounds for (k, i) in zip(eachindex(out, idxs), idxs)
            out[k] = one_minus_theta * start[i] + theta * stop[i]
        end
        return out
    end
    dy2 = d.dy2[j - 1]
    c_bub = -theta * one_minus_theta * d.alpha[j - 1]
    kord = d.kernel_order
    if kord == 0
        @inbounds for (k, i) in zip(eachindex(out, idxs), idxs)
            out[k] = (one_minus_theta * start[i] + theta * stop[i]) + c_bub * dy2[i]
        end
        return out
    end
    ab, tau_b, ok_b = _dense_positivity_scale(start, stop, dy2, one_minus_theta, theta, c_bub, kord)
    @inbounds for (k, i) in zip(eachindex(out, idxs), idxs)
        out[k] = _dense_entry(
            start[i], stop[i], dy2[i],
            one_minus_theta, theta, c_bub, ok_b, ab, tau_b, kord,
        )
    end
    return out
end

@inline function _eval_at_bracket(d::DenseOutput, j::Int, t::Real, idxs, continuity)
    if d.t[j] == t
        state = continuity == :left ? d.left[j] : d.right[j]
        return idxs === nothing ? copy(state) : state[idxs]
    end
    if idxs === nothing
        out = Vector{Float64}(undef, length(d.right[j - 1]))
        return _dense_eval!(out, d, j, t, nothing)
    elseif idxs isa Integer
        return _dense_eval_scalar(d, j, t, idxs)
    elseif idxs isa AbstractVector{<:Integer}
        out = Vector{Float64}(undef, length(idxs))
        return _dense_eval!(out, d, j, t, idxs)
    else
        state = Vector{Float64}(undef, length(d.right[j - 1]))
        _dense_eval!(state, d, j, t, nothing)
        return state[idxs]
    end
end

function (d::DenseOutput)(t::Real, idxs, ::Type{Val{0}}, p, continuity)
    continuity in (:left, :right) || throw(ArgumentError("Expected :left or :right"))
    first(d.t) <= t <= last(d.t) || throw(DomainError(t, "Time outside the solution interval"))
    j = searchsortedfirst(d.t, t)
    return _eval_at_bracket(d, j, t, _checked_indices(d, idxs), continuity)
end

# The bracket ends at the first saved time >= t. Dense grids often stay in
# the same interval or move by one step in either direction.
@inline function _next_bracket(times, j, t)
    if t > times[j]
        j < length(times) && t <= times[j + 1] && return j + 1
    elseif j == 1 || t > times[j - 1]
        return j
    elseif j == 2 || t > times[j - 2]
        return j - 1
    end
    return searchsortedfirst(times, t)
end

function (d::DenseOutput)(ts::AbstractVector, idxs, ::Type{Val{0}}, p, continuity)
    continuity in (:left, :right) || throw(ArgumentError("Expected :left or :right"))
    t0, tf = first(d.t), last(d.t)
    indices = _checked_indices(d, idxs)
    T = indices isa Integer ? Float64 :
        (indices === nothing || indices isa AbstractVector{<:Integer}) ? Vector{Float64} : Any
    vals = Vector{T}(undef, length(ts))
    j = 1
    for (k, t) in enumerate(ts)
        t0 <= t <= tf || throw(DomainError(t, "Time outside the solution interval"))
        j = _next_bracket(d.t, j, t)
        vals[k] = _eval_at_bracket(d, j, t, indices, continuity)
    end
    return SciMLBase.DiffEqArray(vals, ts)
end

# Validate the entire grid before writing. A scalar selection produces a
# vector, otherwise each column holds the selected state at one time.
function (d::DenseOutput)(out, ts::AbstractVector, idxs, ::Type{Val{0}}, p, continuity)
    continuity in (:left, :right) || throw(ArgumentError("Expected :left or :right"))
    indices = _checked_indices(d, idxs)
    if indices isa Integer
        expected = (length(ts),)
    elseif indices === nothing || indices isa AbstractVector{<:Integer}
        n = indices === nothing ? length(first(d.left)) : length(indices)
        expected = (n, length(ts))
    else
        out .= d(ts, idxs, Val{0}, p, continuity)
        return out
    end
    size(out) == expected || throw(DimensionMismatch("Expected output size $expected"))
    t0, tf = first(d.t), last(d.t)
    for t in ts
        t0 <= t <= tf || throw(DomainError(t, "Time outside the solution interval"))
    end
    j = 1
    for (k, t) in zip(axes(out, ndims(out)), ts)
        j = _next_bracket(d.t, j, t)
        if indices isa Integer
            out[k] = _eval_at_bracket(d, j, t, indices, continuity)
        else
            _eval_at_bracket!(view(out, :, k), d, j, t, indices, continuity)
        end
    end
    return out
end

function (d::DenseOutput)(out, t::Real, idxs, ::Type{Val{0}}, p, continuity)
    continuity in (:left, :right) || throw(ArgumentError("Expected :left or :right"))
    first(d.t) <= t <= last(d.t) || throw(DomainError(t, "Time outside the solution interval"))
    j = searchsortedfirst(d.t, t)
    return _eval_at_bracket!(out, d, j, t, _checked_indices(d, idxs), continuity)
end

@inline function _eval_at_bracket!(out, d::DenseOutput, j::Int, t::Real, idxs, continuity)
    if idxs isa Integer
        out .= _eval_at_bracket(d, j, t, idxs, continuity)
        return out
    end
    if d.t[j] == t
        state = continuity == :left ? d.left[j] : d.right[j]
        if idxs === nothing
            length(out) == length(state) ||
                throw(DimensionMismatch("Output length must match the state length"))
            copyto!(out, state)
        elseif idxs isa AbstractVector{<:Integer}
            @inbounds for (k, i) in zip(eachindex(out, idxs), idxs)
                out[k] = state[i]
            end
        else
            out .= state[idxs]
        end
        return out
    end
    if idxs === nothing || idxs isa AbstractVector{<:Integer}
        return _dense_eval!(out, d, j, t, idxs)
    end
    state = Vector{Float64}(undef, length(d.right[j - 1]))
    _dense_eval!(state, d, j, t, nothing)
    out .= state[idxs]
    return out
end

mutable struct CallbackIntegrator{A,P,S} <:
        SciMLBase.AbstractODEIntegrator{A,true,Vector{Float64},Float64}
    alg::A
    p::P
    sol::S
    u::Vector{Float64}
    t::Float64
    tprev::Float64
    dt::Float64
    tdir::Int
    tstops::Vector{Float64}
    modified::Bool
end

function SciMLBase.add_tstop!(i::CallbackIntegrator, t)
    stop = Float64(t)
    isfinite(stop) || throw(ArgumentError("Nonfinite tstop"))
    k = searchsortedfirst(i.tstops, stop)
    if k > length(i.tstops) || i.tstops[k] != stop
        insert!(i.tstops, k, stop)
    end
    return nothing
end
@static if isdefined(SciMLBase, :derivative_discontinuity!)
    SciMLBase.derivative_discontinuity!(i::CallbackIntegrator, modified) = (i.modified = modified)
else
    SciMLBase.u_modified!(i::CallbackIntegrator, modified) = (i.modified = modified)
end

struct EventSaveLog
    t::Vector{Float64}
    left::Vector{Vector{Float64}}
    right::Vector{Vector{Float64}}
end

struct SciMLEvents{I<:CallbackIntegrator, C<:Tuple, S<:Union{DenseOutput, EventSaveLog}} <: PersoODE.AbstractEvents
    tstops::Vector{Float64}
    integrator::I
    callbacks::C
    store::S
    save_everystep::Bool
    saves::Vector{Tuple{Bool,Bool}}
    before::Vector{Float64}
end

@inline function _run_one_callback!(i, cb, initial::Bool, before::Vector{Float64}, already_saved::Bool)
    i.modified = false
    if initial
        copyto!(before, i.u)
        cb.initialize(cb, i.u, i.t, i)
        (i.modified || i.u != before) || return (false, false, false, already_saved)
    elseif cb.condition(i.u, i.t, i)
        if !already_saved
            copyto!(before, i.u)
            already_saved = true
        end
        cb.affect!(i)
    else
        return (false, false, false, already_saved)
    end
    PersoODE._check_event_state(i.u, length(before), i.t)
    return (true, cb.save_positions[1], cb.save_positions[2], already_saved)
end

@inline _run_callbacks!(i, ::Tuple{}, initial::Bool, before::Vector{Float64}, already_saved::Bool) =
    (false, false, false, already_saved)

@inline function _run_callbacks!(i, callbacks::Tuple, initial::Bool, before::Vector{Float64}, already_saved::Bool)
    c1, sb1, sa1, saved1 = _run_one_callback!(i, first(callbacks), initial, before, already_saved)
    c2, sb2, sa2, saved2 = _run_callbacks!(i, Base.tail(callbacks), initial, before, saved1)
    return (c1 | c2, sb1 | sb2, sa1 | sa2, saved2)
end

@inline function _apply_callbacks!(events, y, t, tprev, initial, before, already_saved)
    i = events.integrator
    # At initialization i.u still owns its constructor buffer. Reuse it for
    # each initializer's input, keeping the whole set's left limit in before.
    snapshot = initial ? i.u : before
    i.u, i.t, i.tprev, i.dt = y, t, tprev, t - tprev
    if initial && !already_saved
        copyto!(before, y)
    end
    changed, save_before, save_after, _ =
        _run_callbacks!(i, events.callbacks, initial, snapshot, already_saved)
    if changed && i.u !== y
        copyto!(y, i.u)
    end
    return changed, save_before, save_after
end

function PersoODE._apply_events!(events::SciMLEvents{I,C,DenseOutput}, y, t, tprev, alp, dy2) where {I,C}
    d = events.store
    before = copy(y)
    if isempty(events.callbacks)
        changed, save_before, save_after = false, false, false
    else
        changed, save_before, save_after =
            _apply_callbacks!(events, y, t, tprev, dy2 === nothing, before, true)
    end
    push!(d.t, t)
    push!(d.left, before)
    push!(d.right, changed ? copy(y) : before)
    push!(events.saves, (save_before, save_after))
    if d.mode === :stage && dy2 !== nothing
        push!(d.alpha, alp)
        push!(d.dy2, copy(dy2))
    end
    return changed
end

function PersoODE._apply_events!(events::SciMLEvents{I,C,EventSaveLog}, y, t, tprev, alp, dy2) where {I,C}
    d = events.store
    changed = false
    save_before = false
    save_after = false
    if !isempty(events.callbacks)
        changed, save_before, save_after =
            _apply_callbacks!(events, y, t, tprev, dy2 === nothing, events.before, false)
    end
    if events.save_everystep || save_before || save_after
        if save_before && save_after
            push!(d.t, t)
            push!(d.left, copy(events.before))
            push!(d.right, copy(y))
            push!(events.saves, (true, true))
        elseif save_before
            b = copy(events.before)
            push!(d.t, t)
            push!(d.left, b)
            push!(d.right, b)
            push!(events.saves, (true, false))
        else
            r = copy(y)
            push!(d.t, t)
            push!(d.left, r)
            push!(d.right, r)
            push!(events.saves, (false, save_after))
        end
    end
    return changed
end

function output_times(t0, tf, saveat)
    saveat === nothing && return [t0, tf]
    if saveat isa Real
        isfinite(saveat) && saveat > 0 || throw(ArgumentError("saveat must be positive"))
        saveat = t0:Float64(saveat):tf
    end
    grid = collect(Float64, saveat)
    all(t -> t0 <= t <= tf, grid) || throw(ArgumentError("saveat outside the time span"))
    return unique!(sort!(push!(grid, t0, tf)))
end

# Merge the requested grid with callback saves, keeping both sides of a discontinuity.
function saved_values(result, events, save_everystep)
    d = events.store
    ts, us = Float64[], Vector{Float64}[]
    k = 1
    for j in eachindex(d.t)
        t = d.t[j]
        while k <= length(result.t) && result.t[k] < t
            push!(ts, result.t[k])
            push!(us, result.u[:, k])
            k += 1
        end
        requested = k <= length(result.t) && result.t[k] == t
        k += requested
        before, after = events.saves[j]
        if before
            push!(ts, t)
            push!(us, d.left[j])
        end
        if after || (!before && (save_everystep || requested))
            push!(ts, t)
            push!(us, d.right[j])
        end
    end
    while k <= length(result.t)
        push!(ts, result.t[k])
        push!(us, result.u[:, k])
        k += 1
    end
    return ts, us
end

function PersoODE.solve(prob::SciMLBase.ODEProblem, alg::PERSO; kwargs...)
    return solve_reactions(prob, alg; prob.kwargs..., kwargs...)
end

function solve_reactions(prob, alg; callback=nothing, tstops=Float64[], saveat=nothing,
                         save_everystep=saveat === nothing, dense::Bool=true,
                         reltol=get(alg.config, :rtol, nothing),
                         dt=get(alg.config, :initial_step, nothing), dtmax=get(alg.config, :max_step, nothing),
                         maxiters=get(alg.config, :max_steps, 50_000))
    hasproperty(prob.f, :f) && prob.f.f isa ReactionRHS ||
        throw(ArgumentError("PERSO requires ODEProblem(system::ReactionSystem, (t0, tf))"))
    sys = prob.f.f.system
    t0, tf = Float64.(prob.tspan)
    isfinite(t0) && isfinite(tf) && tf > t0 || throw(ArgumentError("Expected finite t0 < tf"))
    grid = output_times(t0, tf, saveat)
    cb = SciMLBase.CallbackSet(callback)
    isempty(cb.continuous_callbacks) || throw(ArgumentError("PERSO supports discrete callbacks only"))
    stops = unique!(sort!(collect(Float64, tstops)))
    all(isfinite, stops) || throw(ArgumentError("Nonfinite tstop"))
    config = PersoODE.PERSOConfig(; alg.config..., rtol=reltol, initial_step=dt,
                                 max_step=dtmax, max_steps=maxiters)
    scale = alg.scale === nothing ? max.(abs.(prob.u0), 1.0) : alg.scale
    solver = PersoODE.PERSOSolver(sys, scale; config, alg.solver_options...)
    store = dense ?
        DenseOutput(Float64[], Vector{Float64}[], Vector{Float64}[], Float64[],
                    Vector{Float64}[], config.dense_output, solver.kernel_order) :
        EventSaveLog(Float64[], Vector{Float64}[], Vector{Float64}[])
    i = CallbackIntegrator(alg, prob.p, (; prob), Float64.(prob.u0), t0, t0, 0., 1, stops, false)
    events = SciMLEvents(stops, i, cb.discrete_callbacks, store, save_everystep,
                         Tuple{Bool,Bool}[], Vector{Float64}(undef, length(prob.u0)))
    result = PersoODE.integrate(solver, grid; y0=prob.u0, events)
    for callback in events.callbacks
        callback.finalize(callback, i.u, i.t, i)
    end
    ts, us = saved_values(result, events, save_everystep)
    if dense
        return SciMLBase.build_solution(prob, alg, ts, us; dense=true, interp=store,
            stats=result.stats, retcode=SciMLBase.ReturnCode.Success)
    else
        return SciMLBase.build_solution(prob, alg, ts, us; dense=false,
            stats=result.stats, retcode=SciMLBase.ReturnCode.Success)
    end
end

end # module
