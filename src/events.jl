"""
    PERSO(; variant=:W3, scale=nothing, pools=..., kwargs...)

Construct a SciML ODE algorithm after loading SciMLBase. Use with
`ODEProblem(system::ReactionSystem, (t0, tf))`. Extra configuration keywords
go to `PERSOConfig`.
"""
function PERSO end

abstract type AbstractEvents end

"""
    PresetTimeEvents(tstops, affect!)

Call `affect!(y, t)` once at each distinct scheduled time inside the closed
integration interval. Modify the state in place. Output requested at a stop
includes the change. The schedule is copied and can be reused across solves.
"""
struct PresetTimeEvents{F} <: AbstractEvents
    tstops::Vector{Float64}
    affect!::F

    function PresetTimeEvents(tstops, affect!::F) where {F}
        stops = tstops isa Real ? [Float64(tstops)] : collect(Float64, tstops)
        all(isfinite, stops) || throw(ArgumentError("Event times must be finite"))
        return new{F}(unique!(sort!(stops)), affect!)
    end
end

@inline _next_stop(::Nothing, t, t_end) = t_end
@inline function _next_stop(events::AbstractEvents, t, t_end)
    stops = events.tstops
    i = searchsortedlast(stops, t) + 1
    return i <= length(stops) ? min(stops[i], t_end) : t_end
end

@inline _apply_events!(::Nothing, y, t, tprev, alp, dy2) = false
function _apply_events!(events::PresetTimeEvents, y, t, tprev, alp, dy2)
    insorted(t, events.tstops) || return false
    events.affect!(y, t)
    return true
end

function _check_event_state(y, n, t)
    length(y) == n && all(x -> isfinite(x) && x >= 0, y) ||
        throw(PERSOError("Event at t=$t must preserve state length and finite nonnegative values"))
end

function _record_event!(solver, stats, y, before, t)
    _check_event_state(y, solver.n_states, t)
    stats.event_count += 1
    stats.min_accepted_internal = min(stats.min_accepted_internal, minimum(y))
    if solver.weights !== nothing
        for i in eachindex(y, before)
            stats.ledger_increment += solver.weights[i] * (y[i] - before[i])
        end
    end
    return nothing
end
