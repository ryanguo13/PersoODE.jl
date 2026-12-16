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
end
function (f::ReactionRHS)(du, u, p, t)
    v = similar(u, size(f.system.S, 2))
    f.system.flux!(v, u)
    mul!(du, f.system.S, v)
    return nothing
end
function SciMLBase.ODEProblem(sys::PersoODE.ReactionSystem, tspan::Tuple;
                              u0=sys.y0, p=SciMLBase.NullParameters(), kwargs...)
    return SciMLBase.ODEProblem{true}(ReactionRHS(sys), copy(u0), tspan, p; kwargs...)
end

# Values on the two sides of a stop share storage except when a callback fires.
# Each alpha/dy2 pair belongs to the step from right[j] to left[j+1].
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

function (d::DenseOutput)(t::Real, idxs, ::Type{Val{0}}, p, continuity)
    continuity in (:left, :right) || throw(ArgumentError("Expected :left or :right"))
    first(d.t) <= t <= last(d.t) || throw(DomainError(t, "Time outside the solution interval"))
    j = searchsortedfirst(d.t, t)
    if d.t[j] == t
        state = continuity == :left ? d.left[j] : d.right[j]
        return idxs === nothing ? copy(state) : state[idxs]
    end
    start, stop = d.right[j - 1], d.left[j]
    theta = Float64((t - d.t[j - 1]) / (d.t[j] - d.t[j - 1]))
    state = PersoODE._dense_state!(similar(start), similar(start), similar(start),
        d.mode, d.kernel_order, start, stop, d.alpha[j - 1], d.dy2[j - 1], theta)
    return idxs === nothing ? state : state[idxs]
end
function (d::DenseOutput)(ts::AbstractVector, idxs, deriv, p, continuity)
    return SciMLBase.DiffEqArray([d(t, idxs, deriv, p, continuity) for t in ts], ts)
end
function (d::DenseOutput)(out, t, idxs, deriv, p, continuity)
    out .= d(t, idxs, deriv, p, continuity)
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

struct SciMLEvents <: PersoODE.AbstractEvents
    tstops::Vector{Float64}
    integrator::CallbackIntegrator
    callbacks::Tuple
    interp::DenseOutput
    saves::Vector{Tuple{Bool,Bool}}
end

function run_callbacks!(i, callbacks, initial, before)
    changed = save_before = save_after = false
    for cb in callbacks
        i.modified = false
        if initial
            cb.initialize(cb, i.u, i.t, i)
            i.modified || i.u != before || continue
        elseif cb.condition(i.u, i.t, i)
            cb.affect!(i)
        else
            continue
        end
        PersoODE._check_event_state(i.u, length(before), i.t)
        changed = true
        save_before |= cb.save_positions[1]
        save_after |= cb.save_positions[2]
    end
    return changed, save_before, save_after
end

function PersoODE._apply_events!(events::SciMLEvents, y, t, tprev, alp, dy2)
    d, i = events.interp, events.integrator
    i.u, i.t, i.tprev, i.dt = y, t, tprev, t - tprev
    before = copy(y)
    changed, save_before, save_after = run_callbacks!(i, events.callbacks, dy2 === nothing, before)
    if changed && i.u !== y
        copyto!(y, i.u)
    end
    push!(d.t, t)
    push!(d.left, before)
    push!(d.right, changed ? copy(y) : before)
    push!(events.saves, (save_before, save_after))
    if dy2 !== nothing
        push!(d.alpha, alp)
        push!(d.dy2, copy(dy2))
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
    d = events.interp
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
    return ts, us
end

function PersoODE.solve(prob::SciMLBase.ODEProblem, alg::PERSO; kwargs...)
    return solve_reactions(prob, alg; prob.kwargs..., kwargs...)
end

function solve_reactions(prob, alg; callback=nothing, tstops=Float64[], saveat=nothing,
                         save_everystep=saveat === nothing, reltol=get(alg.config, :rtol, nothing),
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
    interp = DenseOutput(Float64[], Vector{Float64}[], Vector{Float64}[], Float64[],
                         Vector{Float64}[], config.dense_output, solver.kernel_order)
    i = CallbackIntegrator(alg, prob.p, (; prob), Float64.(prob.u0), t0, t0, 0., 1, stops, false)
    events = SciMLEvents(stops, i, cb.discrete_callbacks, interp, Tuple{Bool,Bool}[])
    result = PersoODE.integrate(solver, grid; y0=prob.u0, events)
    for callback in events.callbacks
        callback.finalize(callback, i.u, i.t, i)
    end
    ts, us = saved_values(result, events, save_everystep)
    return SciMLBase.build_solution(prob, alg, ts, us; dense=true, interp,
        stats=result.stats, retcode=SciMLBase.ReturnCode.Success)
end

end # module
