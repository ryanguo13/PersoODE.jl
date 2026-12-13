# Mathematical Theory & Formal Proofs

This page presents the mathematical foundations of the **Push-Through Extent-Resolvent Stoichiometric Operator (`PERSO`)**, the structural impossibility (No-Go) barriers that motivate its design, the machine-checked **Lean 4.36.0** formal verification results, and its positioning relative to existing structure-preserving ODE integrators.

---

## Problem Formulation

`PersoODE.jl` integrates autonomous stoichiometric reaction networks of the form

```math
\dot{y} = S\,w(y) = S_F\,w_F(y) + S_S\,w_S(y), \qquad y \in \mathbb{R}_{>0}^n,
```

where:
- ``S = [S_F,\; S_S] \in \mathbb{R}^{n \times m}`` is the stoichiometry matrix partitioned dynamically by [`PersoODE.FastGroupScreen`](@ref) into intact fast reaction groups ``F`` and slow reaction groups ``S``,
- ``w(y) = (w_F(y),\, w_S(y)) \in \mathbb{R}^m`` are the reaction fluxes,
- linear stoichiometric invariants (conservation pools) satisfy ``L^T S = 0`` for a conservation matrix ``L \in \mathbb{R}^{n \times p}`` (so ``L^T y(t) = L^T y_0`` along exact trajectories),
- a **driven non-equilibrium steady state (NESS)** ``y^* \in \mathbb{R}_{>0}^n`` satisfies ``S_F w_F(y^*) + S_S w_S(y^*) = 0`` with non-vanishing balanced fast and slow fluxes ``S_F w_F(y^*) = -S_S w_S(y^*) \neq 0``.

---

## Structural Impossibility (No-Go) Barriers

Two structural barriers explain why classical positivity-preserving and operator-splitting schemes fail on stiff driven multi-pool biochemical networks:

### No-Go 1: Species-Diagonal Multi-Pool Incompatibility

Consider a minimal shared-species binding network ``E + S \rightleftharpoons ES`` (``n = 3``, ``m = 1``, ``S_{\text{stoich}} = [-1, -1, 1]^T``) with two linearly independent overlapping conservation pools:
- enzyme pool ``L_1 = [1, 0, 1]^T`` (``E + ES = \text{const}``),
- substrate pool ``L_2 = [0, 1, 1]^T`` (``S + ES = \text{const}``).

**Theorem (Species-Diagonal Multi-Pool Incompatibility).** For any nonzero reaction extent ``\xi \neq 0``, a species-diagonal rescaled update ``\Delta y = \operatorname{diag}(d)\, S_{\text{stoich}}\,\xi`` satisfies both ``L_1^T \Delta y = 0`` and ``L_2^T \Delta y = 0`` **if and only if** ``d_1 = d_3`` and ``d_2 = d_3``.

*Consequence:* Any non-uniform species-diagonal damping (such as diagonal Patankar weighting on shared-species networks) strictly breaks multi-pool conservation. Restoring conservation via a single uniform scalar ``d_1 = d_2 = d_3`` collapses to a global scalar limiter (such as explicit `GeCo`), which freezes an entire stiff network whenever a single fast species depletes rapidly. *(Note: this barrier strictly isolates species-diagonal scaling from coupled-matrix Patankar methods `BBKS`/`gBBKS`, discussed in [Related Methods & Literature Positioning](@ref).)*

### No-Go 2: Fractional-Step Driven Steady-State Bias

Consider a driven NESS ``y^*`` where ``f_F(y^*) + f_S(y^*) = 0`` but ``f_F(y^*) \neq 0``, and apply symmetric Strang operator splitting ``\Phi_F^{h/2} \circ \Phi_S^h \circ \Phi_F^{h/2}``.

**Theorem (Fractional-Step Driven Steady-State Bias).** On affine fast/slow dynamics ``f_F(y) = J_F(y - y^*) - b_S`` and ``f_S(y) = b_S`` with ``b_S \neq 0``:
- For explicit subflows, Strang splitting introduces exact splitting bias ``\tau^2 (J_F b_S - 2 J_S b_S) - 2\tau^3 J_F J_S b_S`` (``\tau = h/2``).
- For implicit resolvent fast subflows ``(I - \frac{h}{2} J_F)^{-1}``, the post-step state ``y_3`` satisfies
  ```math
  \left(I - \frac{h}{2} J_F\right)^2 (y_3 - y^*) = -\frac{h^2}{4} J_F b_S,
  ```
  so ``y_3 \neq y^*`` for every ``h \neq 0`` whenever ``J_F b_S \neq 0``.

*Consequence:* Fractional-step fast–slow splitting cannot leave driven metabolic steady states invariant.

---

## Pillar I: Woodbury Push-Through Extent-Pullback Resolvent

Let ``A_F = \{i \in \{1, \dots, n\} : \sum_{g \in F} |S_{ig}| > 0\}`` denote the **active fast species subspace**, and let ``G_{F, A_F} = \frac{\partial w_F}{\partial y_{A_F}}`` be the active fast flux Jacobian so that ``J_{F, A_F} = S_{F, A_F} G_{F, A_F}``.

Given stage fast/slow extent sources ``(r_F, r_S)``, `PERSO` solves **only** the reduced ``|A_F| \times |A_F|`` linear system (via dense LU for ``n \le 64`` or [`PersoODE.StructuralBlockSchur`](@ref) for ``n > 64``):

```math
\left(I_{|A_F|} - \gamma h_{\text{lu}}\, J_{F, A_F}\right)\tilde{z}_{A_F} \approx S_{F, A_F} r_F + (S_S r_S)_{A_F},
```

and **pulls ``\tilde{z}_{A_F}`` back into reaction-extent space before applying the stoichiometry ``S``**:

```math
\delta\xi_F(\tilde{z}_{A_F}) := r_F + (\gamma h_{\text{lu}})\, G_{F, A_F} \tilde{z}_{A_F}, \qquad
\widehat{\Delta y}(\tilde{z}_{A_F}) := S_F\,\delta\xi_F(\tilde{z}_{A_F}) + S_S\,r_S.
```

### Structural Theorems (Pillar I)

1. **Solver-Error-Immune Multi-Pool Conservation:** For **arbitrary** ``\tilde{z}_{A_F} \in \mathbb{R}^{|A_F|}``—independent of Schur truncation, Krylov residuals, approximate ``G_{F, A_F}``, or floating-point cancellation—``\widehat{\Delta y}(\tilde{z}_{A_F}) \in \operatorname{Im}(S)`` holds identically. Hence
   ```math
   L^T \widehat{\Delta y}(\tilde{z}_{A_F}) = 0
   ```
   for every conservation law ``L \in \ker(S^T)``, without post-solve nullspace projection or iterative residual refinement (`schur_refine_steps = 0`).
2. **Woodbury Push-Through Exact Equivalence:** When ``\tilde{z}_{A_F}`` solves the reduced active-subspace system exactly, ``\widehat{\Delta y}(\tilde{z}_{A_F})`` coincides identically with the full ``n \times n`` resolvent solution
   ```math
   (I_n - \gamma h_{\text{lu}}\, S_F G_F)\,\widehat{\Delta y} = S_F r_F + S_S r_S,
   ```
   and ``\delta\xi_F`` satisfies the dual extent-space resolvent ``(I_{|F|} - \gamma h_{\text{lu}}\, G_F S_F)\,\delta\xi_F = r_F + \gamma h_{\text{lu}}\, G_F (S_S r_S)``.
3. **Active-Subspace Decoupling:** For every inactive coordinate ``i \notin A_F``, ``(\widehat{\Delta y}(\tilde{z}_{A_F}))_i = (S_S r_S)_i`` with zero linear-solver bleed from the fast solve.
4. **Exact Driven-NESS Preservation:** At any driven steady state ``S_F w_F(y^*) + S_S w_S(y^*) = 0`` with ``r_F = h w_F(y^*)`` and ``r_S = h w_S(y^*)``, the active right-hand side vanishes identically. Any homogeneous linear solver (``\mathcal{A}(0) = 0``) returns ``\tilde{z}_{A_F} = 0``, yielding ``\delta\xi_F = r_F`` and ``\widehat{\Delta y} = 0`` for all ``h > 0``.
5. **History-Free Dynamic Regrouping:** Because `PERSO` is a single-step Rosenbrock-W method evaluating the full flux ``w(Y_i)`` across both ``F`` and ``S`` at each stage, dynamic ``F \leftrightarrow S`` regrouping requires no multistep Nordsieck history and incurs zero controller resets (`controller_resets == 0`).

---

## Pillar II: Order-Matched Rational Positivity Guard (``\sigma_p``)

For any ``p \ge 1`` and non-negative demand ratio ``u \ge 0``, define the smooth derivative-free rational positivity kernel ([`PersoODE.sigma_rational`](@ref)):

```math
\sigma_p(u) = \frac{1 + u + \dots + u^{p-1}}{1 + u + \dots + u^p}.
```

In particular, ``\sigma_2(u) = \frac{1 + u}{1 + u + u^2}`` for 2nd-order variants and ``\sigma_3(u) = \frac{1 + u + u^2}{1 + u + u^2 + u^3}`` for 3rd-order `:W3`.

### Algebraic & Accuracy Properties

1. **Strict Positivity & Sub-Unity Contraction:** For all ``u \ge 0``, ``0 < \sigma_p(u) \le 1`` and
   ```math
   1 - u\,\sigma_p(u) = \frac{1}{1 + u + \dots + u^p} > 0,
   ```
   so ``u\,\sigma_p(u) < 1`` strictly. For ``p = 2``, the denominator satisfies ``1 + u + u^2 = (u + \tfrac{1}{2})^2 + \tfrac{3}{4} > 0`` globally for all ``u \in \mathbb{R}``.
2. **Order-Matched Zero Lower-Order Bias:**
   ```math
   \sigma_p(u) - 1 = -\frac{u^p}{1 + u + \dots + u^p} = -u^p + O(u^{p+1}).
   ```
   On smooth interior steps where ``\Delta y = O(h)`` and ``u = O(h)``, extent throttling perturbs the step by ``\Delta y \cdot (\sigma_p(u) - 1) = O(h^{p+1})``, preserving classical ``p``-th order accuracy without Patankar's ``O(h^2)`` first-derivative damping bias (``\sigma_1'(0) = -1``). Matching ``\sigma_2`` to `:W2`/`:W2_Cayley`/`:W2SA` and ``\sigma_3`` to `:W3` via `positivity_kernel = :auto` ensures full empirical order `2` and `3`.
3. **Net-Depletion Gate & Explicit Lower Bound:** Given ``y > 0`` and stoichiometric increment ``\Delta y = S \hat{\xi}``, [`PersoODE.rational_positivity_scale`](@ref) evaluates the **net-depletion demand ratio**
   ```math
   \tau(\Delta y, y) = \max_{i:\;\Delta y_i < 0} \frac{-\Delta y_i}{y_i}
   ```
   (with ``\tau = 0`` if no species is net-depleted) and sets ``\Delta \xi = \sigma_p(\tau)\,\hat{\xi}``, ``y_{\text{next}} = y + S\Delta\xi = y + \sigma_p(\tau)\,\Delta y``. This guarantees:
   - **Strict positivity:** ``y_{\text{next}, i} \ge \frac{y_i}{1 + \tau + \dots + \tau^p} > 0`` for all ``i`` (evaluated without float64 subtraction cancellation via [`PersoODE.cancellation_safe_add!`](@ref));
   - **Exact multi-pool conservation:** ``L^T y_{\text{next}} = L^T y`` identically;
   - **Canceling-flux NESS exactness:** At any driven steady state ``S\hat{\xi} = 0`` (even with arbitrarily large canceling fast/slow fluxes), ``\tau = 0 \implies \sigma_p(0) = 1 \implies y_{\text{next}} = y``;
   - **Dimension-free ``O(h^3)`` throttling bound (``p = 2``):**
     ```math
     \left\|y_{\text{next}} - (y + \Delta y)\right\|_\infty \le \frac{1}{y_{\min}^2}\,\|\Delta y\|_\infty^3.
     ```
4. **Decoupled Species-Budget Sharing (`positivity_kernel = :block_budget`):** When ``S`` decomposes into disconnected bipartite reaction–species components ([`PersoODE.build_stoichiometric_components`](@ref))—or more generally via a positive species-budget partition ``y_i = \sum_k \beta_{ik} y_i`` (``\beta_{ik} > 0``, ``\sum_k \beta_{ik} = 1``)—each block is guarded by its own ``\sigma_p(\tau_k)``, preserving strict positivity, multi-pool conservation, and **inter-block isolation** (a stiff depleting block never freezes an unrelated block).

---

## Rosenbrock-W Order Conditions, Stability & Variants

`PersoODE.jl` uses Rosenbrock-W tableaus ([`PersoODE.make_perso_tableau`](@ref)) whose order conditions hold for an **arbitrary** matrix ``W \neq J``—specifically PERSO's fast active-subspace Jacobian ``W = S_F G_F``:

- **2-Stage L-Stable W2 (`:W2`, `:W2_Cayley`) & 3-Stage Stiffly Accurate `:W2SA`:** Use ``\gamma = 1 - \frac{\sqrt{2}}{2}`` (root of ``2\gamma^2 - 4\gamma + 1 = 0``), satisfying the W2 order conditions (``b_1 + b_2 = 1``, ``b_2 a_{21} = \tfrac{1}{2}``, ``\gamma + b_2 c_{21} = 0``). For any ``W``, ``O(h)`` discrepancies ``J - W`` cancel identically, yielding ``O(h^3)`` local truncation error alongside A-stability (``|R(\gamma, z)| \le 1`` for ``z \le 0``) and L-stability (``R(\gamma, \infty) = 0``). Both `:W2` and `:W2SA` have all non-negative transformed combination weights ``(A_u, m)``, allowing direct integration from exact-zero initial states `y0`.
- **4-Stage Stiffly Accurate 3rd-Order `:W3` (`ROS34PW2`):** A non-degenerate 3-stage Rosenbrock-W method cannot satisfy all 8 classical W3 order conditions simultaneously (``b^T \Gamma^2 \mathbf{1} = \frac{1}{2}\gamma^2 \neq 0`` causes 3-stage methods like `ROS3P` to drop to order 1 when ``W = J_F \neq J``). Four-stage `ROS34PW2` (Rang & Angermann 2005, ``\gamma \approx 0.43586652``) satisfies all 8 W3 conditions for arbitrary ``W``, is stiffly accurate and L-stable, pairs with ``\sigma_3`` via `positivity_kernel = :auto`, and provides a stage-consistent degree-2 W-interpolant (`dense_output = :stage`) that avoids Hermite endpoint-derivative blowups on fast quasi-steady modes.

---

## Machine-Checked Formal Verification (Lean 4.36.0)

The core algebraic, stability, and structural theorems of `PERSO` have been formally mechanized and machine-checked in **Lean 4.36.0** as a zero-dependency standalone proof package (5,435 lines across 10 modules; clean cold build `lake --wfail build` with **0 `sorry`**, **0 custom axioms**, **0 warnings**, and **66 `#print axioms` audits** depending exclusively on Lean's built-in axioms `propext`, `Classical.choice`, and `Quot.sound`).

Non-vacuity is established constructively by building computable `LinearOrderedField` instances for both `Rat` and the exact quadratic extension `QSqrt2` (``\mathbb{Q}[\sqrt{2}]``), proving ``\sqrt{2}`` irrational (`Perso.sqrt2_irrational`) and instantiating the exact L-stable ROS2 constant ``\gamma = 1 - \sqrt{2}/2 \in \mathbb{Q}[\sqrt{2}]`` (`Perso.QSqrt2.gammaROS2_poly`).

| Verification Module | Key Mechanized Theorems | Mathematical Guarantee Verified |
|---|---|---|
| `Perso.Algebra`, `Perso.LinearAlgebra`, `Perso.QSqrt2` | `sqrt2_irrational`, `QSqrt2.gammaROS2_poly`, `isConservationLaw_iff_transpose` | Computable ordered-field instances (`Rat`, ``\mathbb{Q}[\sqrt{2}]``) and exact ``2\gamma^2 - 4\gamma + 1 = 0`` |
| `Perso.NoGo` | `NoGo_SpeciesDiagonalMultiPool`, `NoGo_FractionalStepDrivenSteadyState`, `NoGo1_concrete_witness`, `NoGo2_concrete_witness` | No-Go 1 (species-diagonal multi-pool impossibility) & No-Go 2 (explicit and implicit-resolvent Strang NESS bias) |
| `Perso.PillarI` | `PillarI_SolverErrorImmune_MultiPoolConservation`, `PillarI_WoodburyDual_Equiv`, `PillarI_ActiveSubspace_PushThrough`, `PillarI_DrivenSteadyState_Exactness` | Inexact-solver conservation, bidirectional Woodbury equivalence, active-subspace lifting, exact NESS fixed point |
| `Perso.PillarII` | `denom_pos`, `sigma_pos_le_one`, `one_sub_mul_sigma`, `second_order_deviation`, `guardStep_pos`, `guardStep_cubic_bound`, `netDepletionGate_canceling_fluxes`, `budgetPartition_block_isolation` | Global positivity of ``\sigma_2(u) = \frac{1+u}{1+u+u^2}``, ``O(h^3)`` throttling bias, canceling-flux NESS gate, and block-budget isolation |
| `Perso.RosenbrockW` | `ros2_stage_stability_eq`, `ros2_arbitraryW_order2_cubic_bound`, `ROS2_A_stable`, `ROS2_L_stable_proj`, `ROS2_L_stable_limit`, `ROS2_QSqrt2_witness` | Arbitrary-``W`` vector ``O(h^3)`` order-2 consistency, A-stability (``z \le 0``), and projective / ``\varepsilon``–``M`` L-stability |
| `Perso.UnifiedPERSO` | `MasterUnifiedPERSOTheorem`, `MasterUnifiedPERSO_ROS2Theorem`, `MasterPERSO_QSqrt2_Witness` | Simultaneous conservation, strict positivity, driven NESS exactness, and ``O(h^3)`` perturbation bound on full 2-stage `PERSO-ROS2` |

!!! note "Verification Scope vs. Implementation Extensions"
    The Lean 4 formalization mechanizes Pillar I, No-Go 1 & 2, Pillar II for ``\sigma_2(u) = \frac{1+u}{1+u+u^2}`` and `BudgetPartition`, 2-stage Rosenbrock-W (`ROS2`), and the Master Unified `PERSO-ROS2` theorem over arbitrary ordered fields (instantiated on `Rat` and ``\mathbb{Q}[\sqrt{2}]``). `PersoODE.jl` additionally implements the higher-order extension ``\sigma_3`` paired with 4-stage 3rd-order `:W3` (`ROS34PW2`), `:W2_Cayley`, `:W2SA`, and `StructuralBlockSchur` vertex-separator elimination, which are verified empirically by the Julia test and benchmark suites (see [Benchmarks](@ref)).

---

## Scope & Numerical Caveats

- **Stiff boundary regime (``u_i \gtrsim 1``):** When a trial step produces a large depletion ratio ``u_i \gtrsim 1``, ``\sigma_p(u_i)`` smoothly acts as an emergency positivity shield (preventing negative-concentration domain errors such as fractional power-law kinetics) while preserving exact multi-pool conservation ``L^T y_{\text{next}} = L^T y``. The adaptive error controller then reduces ``h`` into the smooth interior regime ``u_i = O(h)`` where ``\sigma_p(u_i) = 1 - O(h^p)`` restores full order without switching discontinuities.
- **Exact-zero initial states with `:W3`:** Because `:W3` (`ROS34PW2`) has negative internal tableau entries (``A_{32} < 0``, ``b_2 < 0``), trace initialization `max.(y0, 1e-18 .* scale)` is recommended when `y0` contains exact zeros on active species; non-negative `:W2` and `:W2SA` integrate raw zero `y0` directly (see [Quickstart & Variants](@ref)).
- **Autonomous systems:** `PERSOSolver` targets autonomous networks ``\dot{y} = S\,w(y)`` (`time_dependent == false`).

---

## Related Methods & Literature Positioning

While reaction-extent coordinates, Woodbury reduction, Rosenbrock-W methods, and rational limiters are individually well-studied, `PERSO` combines them into a closed-form stiff fast–slow operator with exact solver-error-immune multi-pool conservation and order-matched positivity:

- **Modified Patankar–Runge–Kutta (`MPRK`) & Coupled Patankar (`BBKS`/`gBBKS`):** Burchard, Deleersnijder & Meister (2003, *Appl. Numer. Math.* 47(1):1–30), Kopecz & Meister (2018, *Appl. Numer. Math.* 123:159–179), Bruggeman et al. (2007, *Appl. Numer. Math.* 57(1):36–58), and Ávila, Kopecz & Meister (2020, *Appl. Numer. Math.* 157:19–37). Pairwise production–destruction Patankar weights do not preserve overlapping multi-pool invariants under species-diagonal scaling (No-Go 1), while coupled species-space Patankar systems do not isolate an active-species Schur subspace and can exhibit order reduction or oscillations near vanishing states (Torlo, Öffner & Ranocha 2022, *Appl. Numer. Math.* 182:117–147; Izgin, Kopecz & Meister 2022, *SIAM J. Numer. Anal.* 60(6):3029–3051).
- **Explicit Geometric Conservative (`GeCo`) Schemes:** Martiradonna, Colonna & Diele (2020, *Appl. Numer. Math.* 155:38–57) and Izgin, Kopecz, Martiradonna & Meister (2023, *Appl. Numer. Math.* 193:43–66). Scaling the full RHS by a single global scalar preserves all linear invariants trivially, but `GeCo` is explicit and globally freezes a large stiff network if a single fast species depletes rapidly.
- **Relaxation Runge–Kutta (`MRRK`) & Patankar–Relaxation:** Biswas & Ketcheson (2023, *J. Sci. Comput.* 97(1):4) and Izgin, Ranocha & Shu (2026, `arXiv:2604.02308`). Preserving positivity alongside linear invariants via relaxation generally requires solving an auxiliary nonlinear or coupled linear–nonlinear relaxation equation per step, whereas `PERSO` enforces both in closed form via extent-pullback and ``\sigma_p``.
- **Projection, Clipping & Extent-Coordinate Integrators:** Sandu (2001, *J. Comput. Phys.* 170(1):1–14), Shampine, Thompson, Kierzenka & Byrne (2005, *Appl. Math. Comput.* 170(1):556–569), Formaggia & Scotti (2011, *SIAM J. Numer. Anal.* 49(3):1267–1288), and Rodrigues, Srinivasan, Billeter & Bonvin (2015, 2017). Component clipping breaks conservation laws; post-step QP projection requires iterative optimization; full extent-space ODEs factor an ``m \times m`` system rather than an active-species ``|A_F| \times |A_F|`` Schur subspace.
- **Species-Space Rosenbrock-W, `ROK`, `GARK-ROW` & Operator Splitting:** Steihaug & Wolfbrandt (1979), Hairer & Wanner (*Solving ODEs II*, Ch. IV.4 & IV.7), Rang & Angermann (2005, `ROS34PW2`), Tranquilli & Sandu (2014, *SIAM J. Sci. Comput.* 36(3):A1313–A1338, `ROK`), Sandu, Günther & Roberts (2021, *Appl. Numer. Math.* 161:286–310, `GARK-ROW`), Sportisse (2000, DOI `10.1006/jcph.2000.6495`), and Descombes et al. (2011, DOI `10.1142/S1793744211000412`). Classical W-methods preserve linear invariants only when ``L^T W = 0`` *and* the linear solve is exact; sparse/Schur/Krylov linear-solver residuals leak out of ``\operatorname{Im}(S)`` in species space, whereas `PERSO`'s Woodbury extent pullback guarantees ``\widehat{\Delta y} \in \operatorname{Im}(S)`` identically for arbitrary inexact solves.
