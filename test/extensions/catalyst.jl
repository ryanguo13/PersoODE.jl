using Test, SparseArrays, PersoODE
import Catalyst, SBMLToolkit

function catalyst_bytes(sys, v, y)
    sys.flux!(v, y)
    sys.flux_jac(y)
    return (@allocated sys.flux!(v, y)), (@allocated sys.flux_jac(y))
end

@testset "Catalyst and SBML" begin
    @test Base.get_extension(PersoODE, :PersoODECatalystExt) !== nothing
    @testset "Reversible dimerization" begin
        rn = Catalyst.@reaction_network begin
            @parameters k=3 b=1
            @species X(t)=1.0 Y(t)=0.0
            (k, b), 2X <--> Y
        end
        sys = PersoODE.ReactionSystem(rn)
        @test sys.y0 == [1, 0]
        @test sys.S == [-2 2; 1 -1]
        @test sys.groups == [[1, 2]]
        @test sys.pools == [1 2]
        @test sys.flux_jac isa InPlaceFluxJacobian
        @test sys.flux!(zeros(2), [2.0, 1.0]) == [6, 1]
        @test sys.flux_jac([2.0, 1.0]) == [6 0; 0 1]
        @test sys.flux_jac(sys.y0) == [3 0; 0 1]
        @test nnz(sys.flux_jac.template) == 2
        @test catalyst_bytes(sys, zeros(2), sys.y0) == (0, 0)

        @testset "Solver-local symbolic Jacobians" begin
            a = PERSOSolver(sys, ones(2))
            b = PERSOSolver(sys, ones(2))
            @test a.jac_update! === b.jac_update! === sys.flux_jac.update!
            @test a.jac_template === a.screen.jac_template === a.system.flux_jac.template
            @test b.jac_template === b.screen.jac_template === b.system.flux_jac.template
            # Hold the actual matrices across interleaved updates, without copying.
            G0 = sys.flux_jac(sys.y0)
            Ga = PersoODE.eval_full_gradient(a.screen, [2.0, 1.0])
            Gb = b.system.flux_jac([4.0, 1.0])
            @test G0 == [3 0; 0 1]
            @test Ga == [6 0; 0 1]
            @test Gb == [12 0; 0 1]
            @test catalyst_bytes(a.system, zeros(2), sys.y0) == (0, 0)
            @test Gb == [12 0; 0 1]
        end

        mapped = PersoODE.ReactionSystem(rn, [:Y => 0.2], Dict(:k => 4.0))
        @test mapped.y0 == [1.0, 0.2]
        @test mapped.flux!(zeros(2), mapped.y0) == [2.0, 0.2]
        manual = PersoODE.ReactionSystem(rn, [2.0, 1.0], [4, 2];
            groups = nothing, jac = false, pools = nothing)
        @test manual.groups == [[1], [2]]
        @test isnothing(manual.flux_jac) && isnothing(manual.pools)
        @test manual.flux!(zeros(2), manual.y0) == [8, 2]
        @test_throws DimensionMismatch PersoODE.ReactionSystem(rn, [1.0])
        @test_throws DimensionMismatch PersoODE.ReactionSystem(rn, [1.0, 0.0], [1.0])
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, Dict(:Z => 1))
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, ["X"])
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, [NaN, 0.0])
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, [:X => Inf])
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, [:X => missing])
        @test_throws ArgumentError PersoODE.ReactionSystem(rn, nothing, Dict(:bad => 1.0))

        custom_pools = PersoODE.ReactionSystem(rn; pools = [2.0 4.0])
        @test custom_pools.pools == [2 4]
    end

    @testset "Catalytic dependency outside the stoichiometry" begin
        rn = Catalyst.@reaction_network begin
            @species X(t) Y(t) Z(t)
            2.0, X + Z --> Y + Z
        end
        sys = PersoODE.ReactionSystem(rn, [1.0, 0.0, 0.5])
        @test iszero(sys.S[3, 1])
        @test sys.dependencies == Bool[1 0 1]
        @test sys.flux_jac(sys.y0) == [1.0 0.0 2.0]
        @test_throws ArgumentError PersoODE.ReactionSystem(rn)
        timed = Catalyst.@reaction_network begin
            t, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(timed, [1.0, 0.0])
    end

    @testset "Parameter bindings and a constant source" begin
        rn = Catalyst.@reaction_network begin
            @parameters a=1.0 k=3.0*a
            k, 0 --> X
        end
        sys = PersoODE.ReactionSystem(rn, [rn.X => 1.0], [rn.a => 2.0])
        @test isnothing(sys.pools)
        @test sys.flux!(zeros(1), sys.y0) == [6.0]
        @test nnz(sys.flux_jac(sys.y0)) == 0
        @test catalyst_bytes(sys, zeros(1), sys.y0) == (0, 0)
    end

    @testset "SBML Level 3 file to trajectory" begin
        file = joinpath(@__DIR__, "transfer.xml")
        rn = SBMLToolkit.readSBML(file, SBMLToolkit.ReactionSystemImporter())
        sys = PersoODE.ReactionSystem(rn)
        solver = PERSOSolver(sys, ones(2); config = PERSOConfig(rtol = 1e-6))
        times = 0.0:0.1:1.0
        sol = PersoODE.solve(solver, times)
        @test solver.pools == [1 1]
        @test sol.stats.status == :success
        @test sol.u[argmax(sys.y0), :] ≈ exp.(-2 .* times) rtol = 1e-5
        @test maximum(abs, sys.pools * sol.u .- 1) <= 1e-14
        @test sol.stats.max_committed_pool_error <= 1e-14
        @test sol.stats.clipping_count == sol.stats.projection_count == 0
        @test minimum(sol.u) >= 0.0
    end

    @testset "Algebraic output rules, rate aliases, and differential rejection" begin
        # (a) Catalyst observable equation + SBML assignmentRule output quantity
        rn_obs = Catalyst.@reaction_network begin
            @parameters kf=2.0 kr=1.0
            @species X(t)=1.0 Y(t)=0.0
            @variables obs(t)
            @equations obs ~ X + 1.2 * Y
            (kf, kr), X <--> Y
        end
        sys_obs = PersoODE.ReactionSystem(rn_obs)
        @test length(sys_obs.y0) == 2
        @test sys_obs.S == [-1 1; 1 -1]
        @test sys_obs.pools == [1 1]
        @test sys_obs.flux!(zeros(2), [1.0, 0.5]) == [2.0, 0.5]
        @test catalyst_bytes(sys_obs, zeros(2), sys_obs.y0) == (0, 0)

        xml_out = """<?xml version="1.0" encoding="UTF-8"?>
        <sbml xmlns="http://www.sbml.org/sbml/level3/version2/core" level="3" version="2">
          <model id="output_rule_model">
            <listOfCompartments>
              <compartment id="c" spatialDimensions="3" size="1" constant="true"/>
            </listOfCompartments>
            <listOfSpecies>
              <species id="A" compartment="c" initialAmount="1.0" hasOnlySubstanceUnits="true" boundaryCondition="false" constant="false"/>
              <species id="B" compartment="c" initialAmount="0.0" hasOnlySubstanceUnits="true" boundaryCondition="false" constant="false"/>
            </listOfSpecies>
            <listOfParameters>
              <parameter id="k" value="2.0" constant="true"/>
              <parameter id="A_plus_1_2B" value="0.0" constant="false"/>
            </listOfParameters>
            <listOfRules>
              <assignmentRule variable="A_plus_1_2B">
                <math xmlns="http://www.w3.org/1998/Math/MathML">
                  <apply><plus/><ci>A</ci><apply><times/><cn>1.2</cn><ci>B</ci></apply></apply>
                </math>
              </assignmentRule>
            </listOfRules>
            <listOfReactions>
              <reaction id="r1" reversible="false">
                <listOfReactants><speciesReference species="A" stoichiometry="1" constant="true"/></listOfReactants>
                <listOfProducts><speciesReference species="B" stoichiometry="1" constant="true"/></listOfProducts>
                <kineticLaw>
                  <math xmlns="http://www.w3.org/1998/Math/MathML">
                    <apply><times/><ci>k</ci><ci>A</ci></apply>
                  </math>
                </kineticLaw>
              </reaction>
            </listOfReactions>
          </model>
        </sbml>"""
        rn_sbml_out = SBMLToolkit.ReactionSystem(SBMLToolkit.SBML.readSBMLFromString(xml_out))
        sys_sbml_out = PersoODE.ReactionSystem(rn_sbml_out)
        @test length(sys_sbml_out.y0) == 2
        @test size(sys_sbml_out.S) == (2, 1)
        @test sys_sbml_out.pools == [1 1]
        @test catalyst_bytes(sys_sbml_out, zeros(1), sys_sbml_out.y0) == (0, 0)

        # (b) Algebraic alias (nonspecies and chained SBML assignmentRule) used inside a reaction rate
        rn_alias = Catalyst.@reaction_network begin
            @parameters k=2.0
            @species X(t)=1.0 Y(t)=0.5
            @variables sub(t) eff(t)
            @equations begin
                sub ~ 2.0 * X + Y
                eff ~ 3.0 * sub
            end
            k * eff, X --> Y
        end
        sys_alias = PersoODE.ReactionSystem(rn_alias)
        @test length(sys_alias.y0) == 2
        @test sys_alias.dependencies == Bool[1 1]
        @test sys_alias.flux!(zeros(1), [1.0, 0.5]) == [15.0]
        @test sys_alias.flux_jac([1.0, 0.5]) == [27.0 6.0]
        @test catalyst_bytes(sys_alias, zeros(1), sys_alias.y0) == (0, 0)

        xml_alias = """<?xml version="1.0" encoding="UTF-8"?>
        <sbml xmlns="http://www.sbml.org/sbml/level3/version2/core" level="3" version="2">
          <model id="alias_rule_model">
            <listOfCompartments>
              <compartment id="c" spatialDimensions="3" size="1" constant="true"/>
            </listOfCompartments>
            <listOfSpecies>
              <species id="A" compartment="c" initialAmount="1.0" hasOnlySubstanceUnits="true" boundaryCondition="false" constant="false"/>
              <species id="B" compartment="c" initialAmount="0.5" hasOnlySubstanceUnits="true" boundaryCondition="false" constant="false"/>
            </listOfSpecies>
            <listOfParameters>
              <parameter id="k" value="2.0" constant="true"/>
              <parameter id="eff" value="0.0" constant="false"/>
              <parameter id="obs" value="0.0" constant="false"/>
            </listOfParameters>
            <listOfRules>
              <assignmentRule variable="eff">
                <math xmlns="http://www.w3.org/1998/Math/MathML">
                  <apply><plus/><apply><times/><cn>2.0</cn><ci>A</ci></apply><ci>B</ci></apply>
                </math>
              </assignmentRule>
              <assignmentRule variable="obs">
                <math xmlns="http://www.w3.org/1998/Math/MathML">
                  <apply><times/><cn>3.0</cn><ci>eff</ci></apply>
                </math>
              </assignmentRule>
            </listOfRules>
            <listOfReactions>
              <reaction id="r1" reversible="false">
                <listOfReactants><speciesReference species="A" stoichiometry="1" constant="true"/></listOfReactants>
                <listOfProducts><speciesReference species="B" stoichiometry="1" constant="true"/></listOfProducts>
                <kineticLaw>
                  <math xmlns="http://www.w3.org/1998/Math/MathML">
                    <apply><times/><ci>k</ci><ci>eff</ci></apply>
                  </math>
                </kineticLaw>
              </reaction>
            </listOfReactions>
          </model>
        </sbml>"""
        rn_sbml_alias = SBMLToolkit.ReactionSystem(SBMLToolkit.SBML.readSBMLFromString(xml_alias))
        sys_sbml_alias = PersoODE.ReactionSystem(rn_sbml_alias)
        @test length(sys_sbml_alias.y0) == 2
        @test sys_sbml_alias.pools == [1 1]
        @test sys_sbml_alias.dependencies == Bool[1 1]
        idx_A = argmax(sys_sbml_alias.y0)
        idx_B = argmin(sys_sbml_alias.y0)
        @test sys_sbml_alias.y0[idx_A] == 1.0 && sys_sbml_alias.y0[idx_B] == 0.5
        @test sys_sbml_alias.flux!(zeros(1), sys_sbml_alias.y0) == [5.0]
        J_sbml = sys_sbml_alias.flux_jac(sys_sbml_alias.y0)
        @test J_sbml[1, idx_A] == 4.0 && J_sbml[1, idx_B] == 2.0
        @test catalyst_bytes(sys_sbml_alias, zeros(1), sys_sbml_alias.y0) == (0, 0)

        # (c) Rejection of genuine differential non-reaction equations (Catalyst D(Z) and SBML rateRule)
        rn_ode = Catalyst.@reaction_network begin
            @parameters k=1.0
            @species X(t)=1.0 Y(t)=0.0
            @variables Z(t)=0.0
            @equations D(Z) ~ X - Z
            k, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_ode)

        xml_rate = """<?xml version="1.0" encoding="UTF-8"?>
        <sbml xmlns="http://www.sbml.org/sbml/level3/version2/core" level="3" version="2">
          <model id="rate_rule_model">
            <listOfCompartments>
              <compartment id="c" spatialDimensions="3" size="1" constant="true"/>
            </listOfCompartments>
            <listOfSpecies>
              <species id="A" compartment="c" initialAmount="1.0" hasOnlySubstanceUnits="true" boundaryCondition="false" constant="false"/>
              <species id="B" compartment="c" initialAmount="0.0" hasOnlySubstanceUnits="true" boundaryCondition="false" constant="false"/>
            </listOfSpecies>
            <listOfParameters>
              <parameter id="k" value="1.0" constant="false"/>
            </listOfParameters>
            <listOfRules>
              <rateRule variable="k">
                <math xmlns="http://www.w3.org/1998/Math/MathML">
                  <apply><minus/><ci>A</ci><ci>k</ci></apply>
                </math>
              </rateRule>
            </listOfRules>
            <listOfReactions>
              <reaction id="r1" reversible="false">
                <listOfReactants><speciesReference species="A" stoichiometry="1" constant="true"/></listOfReactants>
                <listOfProducts><speciesReference species="B" stoichiometry="1" constant="true"/></listOfProducts>
                <kineticLaw>
                  <math xmlns="http://www.w3.org/1998/Math/MathML">
                    <apply><times/><ci>k</ci><ci>A</ci></apply>
                  </math>
                </kineticLaw>
              </reaction>
            </listOfReactions>
          </model>
        </sbml>"""
        rn_sbml_rate = SBMLToolkit.ReactionSystem(SBMLToolkit.SBML.readSBMLFromString(xml_rate))
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_sbml_rate)

        rn_coupled = Catalyst.@reaction_network begin
            @parameters k=1.0
            @species X(t)=1.0 Y(t)=0.0
            @variables a(t) b(t)
            @equations begin
                a ~ b + X
                b ~ a + Y
            end
            k, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_coupled)

        rn_dyn_constraint = Catalyst.@reaction_network begin
            @parameters k=1.0
            @species X(t)=1.0 Y(t)=0.0
            @equations X ~ 2.0 * Y
            k, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_dyn_constraint)
    end

    @testset "Observed equations, algebraic passes, boundary species, and system guards" begin
        t = Catalyst.default_t()

        # Observed equations populated on the Catalyst ReactionSystem
        Catalyst.@species X(t) Y(t)
        Catalyst.@variables obs(t)
        rn_observed = Catalyst.ReactionSystem(
            [Catalyst.Reaction(1.5, [X], [Y])],
            t;
            observed = [obs ~ X + 2.0 * Y],
            name = :observed_sys,
        )
        sys_observed = PersoODE.ReactionSystem(rn_observed, [1.0, 0.5])
        @test length(sys_observed.y0) == 2
        @test sys_observed.flux!(zeros(1), sys_observed.y0) == [1.5]

        # RHS algebraic assignment and duplicate RHS rejection
        rn_rhs = Catalyst.@reaction_network begin
            @species X(t)=1.0 Y(t)=0.5
            @variables eff(t)
            @equations 2.0 * X + Y ~ eff
            eff, X --> Y
        end
        sys_rhs = PersoODE.ReactionSystem(rn_rhs)
        @test sys_rhs.flux!(zeros(1), sys_rhs.y0) == [2.5]

        rn_dup_rhs = Catalyst.@reaction_network begin
            @species X(t)=1.0 Y(t)=0.5
            @variables eff(t)
            @equations begin
                X ~ eff
                Y ~ eff
            end
            eff, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_dup_rhs)

        # Multi-pass pending algebraic equation resolution
        rn_multipass = Catalyst.@reaction_network begin
            @species X(t)=1.0 Y(t)=0.25
            @variables a(t) b(t)
            @equations begin
                0 ~ a + b - X
                b ~ 2.0 * Y
            end
            a, X --> Y
        end
        sys_multipass = PersoODE.ReactionSystem(rn_multipass)
        @test sys_multipass.flux!(zeros(1), sys_multipass.y0) == [0.5]

        # Stuck / coupled pending algebraic equations without progress
        rn_stuck = Catalyst.@reaction_network begin
            @species X(t)=1.0 Y(t)=0.5
            @variables a(t) b(t)
            @equations begin
                0 ~ a + b - X
                0 ~ a - b - Y
            end
            a, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_stuck)

        # Non-linear algebraic equation rejection
        rn_nonlinear = Catalyst.@reaction_network begin
            @species X(t)=1.0 Y(t)=0.5
            @variables z(t)
            @equations 0 ~ z^2 - X
            z, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_nonlinear)

        # Nonspecies variable resolved purely from initial condition / binding
        rn_ic_only = Catalyst.@reaction_network begin
            @parameters k=1.5
            @species X(t)=1.0 Y(t)=0.0
            @variables c(t)=2.0
            k * c, X --> Y
        end
        sys_ic_only = PersoODE.ReactionSystem(rn_ic_only)
        @test sys_ic_only.flux!(zeros(1), sys_ic_only.y0) == [3.0]

        # Balanced boundary species (zero stoichiometry) vs unbalanced boundary species vs no dynamic species
        rn_bc_bal = Catalyst.@reaction_network begin
            @species X(t)=1.0 B(t)=2.0 [isbcspecies=true] Y(t)=0.0
            1.5, X + B --> Y + B
        end
        sys_bc_bal = PersoODE.ReactionSystem(rn_bc_bal)
        @test length(sys_bc_bal.y0) == 2
        @test sys_bc_bal.flux!(zeros(1), sys_bc_bal.y0) == [3.0]

        Catalyst.@species A_dyn(t)=1.0
        Catalyst.@species B_dyn(t)=2.0 [isbcspecies=true]
        rn_bc_unbal = Catalyst.ReactionSystem(
            [Catalyst.Reaction(1.0, [A_dyn], [B_dyn])],
            t;
            name = :bc_unbal,
            balanced_bc_check = false,
        )
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_bc_unbal)

        rn_no_dyn = Catalyst.@reaction_network begin
            @species B(t)=1.0 [isbcspecies=true]
            1.0, B --> B
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_no_dyn)

        # Unsupported non-species variable without equation or default
        rn_unsup_var = Catalyst.@reaction_network begin
            @species X(t)=1.0 Y(t)=0.0
            @variables u(t)
            u, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_unsup_var)

        # Non-flattened nested systems, spatial systems, and Catalyst events
        sub = Catalyst.@network_component sub begin
            1.0, X --> Y
        end
        rn_nested = Catalyst.ReactionSystem(Catalyst.Reaction[], t; systems = [sub], name = :parent)
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_nested)

        Catalyst.@variables x_sp
        Catalyst.@species U(t, x_sp) V(t, x_sp)
        rn_spatial = Catalyst.ReactionSystem(
            [Catalyst.Reaction(1.0, [U], [V])],
            t;
            spatial_ivs = [x_sp],
            name = :spatial_sys,
        )
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_spatial, [1.0, 0.0])

        rn_events = Catalyst.@reaction_network begin
            @discrete_events begin
                [1.0] => [X => X + 1]
            end
            1.0, X --> Y
        end
        @test_throws ArgumentError PersoODE.ReactionSystem(rn_events, [1.0, 0.0])
    end

    @testset "Shared nonlinear subexpressions and algebraic aliases (CSE)" begin
        ext = Base.get_extension(PersoODE, :PersoODECatalystExt)
        t = Catalyst.default_t()
        Catalyst.@parameters v1=2.0 v2=3.0 v3=4.0 K1=1.5 K2=2.5
        Catalyst.@species X(t)=1.2 Y(t)=0.8 Z(t)=0.3
        Catalyst.@variables denom(t) inv_d(t)

        rxs = [
            Catalyst.Reaction(v1 * X * inv_d, [X], [Y]; only_use_rate = true),
            Catalyst.Reaction(v2 * Y * inv_d, [Y], [Z]; only_use_rate = true),
            Catalyst.Reaction(v3 * X * Y * inv_d^2, [X, Y], [Z], [1, 1], [2]; only_use_rate = true),
        ]
        rn = Catalyst.ReactionSystem(
            rxs, t, [X, Y, Z], [v1, v2, v3, K1, K2];
            observed = [denom ~ 1.0 + X^2 / K1 + Y / K2, inv_d ~ 1.0 / denom],
            name = :shared_denom_sys,
        )
        sys = PersoODE.ReactionSystem(rn)
        @test sys.flux_jac.update! isa ext.SparseJacKernel

        x, y, z = 1.5, 0.7, 0.4
        v1v, v2v, v3v, K1v, K2v = 2.0, 3.0, 4.0, 1.5, 2.5
        d = 1.0 + x^2 / K1v + y / K2v
        ddx = 2.0 * x / K1v
        ddy = 1.0 / K2v
        expected_v = [v1v * x / d, v2v * y / d, v3v * x * y / d^2]
        expected_J = [
            v1v * (d - x * ddx) / d^2        -v1v * x * ddy / d^2             0.0;
            -v2v * y * ddx / d^2             v2v * (d - y * ddy) / d^2        0.0;
            v3v * y * (d - 2 * x * ddx) / d^3 v3v * x * (d - 2 * y * ddy) / d^3 0.0
        ]

        @test sys.y0 == [1.2, 0.8, 0.3]
        @test sys.flux!(zeros(3), [x, y, z]) ≈ expected_v rtol = 1e-13 atol = 1e-14
        @test Matrix(sys.flux_jac([x, y, z])) ≈ expected_J rtol = 1e-13 atol = 1e-14
        @test catalyst_bytes(sys, zeros(3), sys.y0) == (0, 0)
    end
end
