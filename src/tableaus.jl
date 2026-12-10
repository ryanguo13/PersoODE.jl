"""Rosenbrock-W / Cayley extent-pullback tableaus for PERSO variants."""

"""
    _transform_rosenbrock(A, G, b, b_hat, d1)

Transform `(A, Gamma, b, b_hat, d1)` into stage-solve extent-pullback matrices
`(gamma, A_u, C, m, m_hat, m - m_hat, m_d2)`.
"""
function _transform_rosenbrock(
    A::Matrix{Float64},
    G::Matrix{Float64},
    b::Vector{Float64},
    b_hat::Vector{Float64},
    d1::Vector{Float64},
)
    s = length(b)
    gam = Float64(G[1, 1])
    G_inv = inv(G)
    T = gam * G_inv
    C_mat = tril(Matrix{Float64}(I, s, s) - T, -1)
    A_u = tril(A * T, -1)
    m = Vector{Float64}(T' * b)
    m_hat = Vector{Float64}(T' * b_hat)
    d2 = b - d1
    m_d2 = Vector{Float64}(T' * d2)
    return (gam, A_u, C_mat, m, m_hat, m - m_hat, m_d2)
end

"""
    make_perso_tableau(variant::Union{Symbol, AbstractString}) -> PERSOTableau

Return validated Rosenbrock-W / Cayley extent-pullback tableau parameters for
PERSO variants (`:W2`, `:W2_Cayley` / `"W2-Cayley"`, `:W2SA`, `:W3`).
"""
function make_perso_tableau(variant::Union{Symbol, AbstractString})::PERSOTableau
    var_sym = _normalize_variant(variant)
    gam2 = 1.0 - sqrt(2.0) / 2.0

    if var_sym === :W2
        # 2-stage L-stable W2 with positivity-optimal Backward-Euler stage node alpha_21 = gamma
        # (all stage & step combination weights positive; zero negative overshoot on stiff transients).
        a21 = gam2
        b2 = 1.0 / (2.0 * a21)
        A = [0.0 0.0; a21 0.0]
        G = [gam2 0.0; -2.0 * gam2 * a21 gam2]
        b = [1.0 - b2, b2]
        b_hat = [1.0, 0.0]
        d1 = copy(b)  # satisfies d1^T 1 = 1, d1^T (G 1) = 0
        order = 2
    elseif var_sym === :W2_Cayley
        # 2-stage L-stable W2 with exact Cayley intermediate stage alpha_21 = 2*gamma = 2 - sqrt(2),
        # so on linear fast subsystems Y_2 = (I - gamma*h*J_F)^{-1}(I + gamma*h*J_F) y_n.
        a21 = 2.0 * gam2
        b2 = 1.0 / (2.0 * a21)
        A = [0.0 0.0; a21 0.0]
        G = [gam2 0.0; -2.0 * gam2 * a21 gam2]
        b = [1.0 - b2, b2]
        b_hat = [1.0, 0.0]
        # Solve d1^T 1 = 1, d1^T (G 1) = 0
        g_vec = G * ones(2)
        d1 = [1.0 1.0; g_vec[1] g_vec[2]] \ [1.0, 0.0]
        order = 2
    elseif var_sym === :W2SA
        # 3-stage stiffly-accurate L-stable W2 with all non-negative (A_u, m) weights
        # and an L-stable embedded error estimator (R_hat(inf) == 0).
        A = [0.0 0.0 0.0; gam2 0.0 0.0; 0.0 1.0 0.0]
        G = [gam2 0.0 0.0; -gam2 gam2 0.0; 0.0 -gam2 gam2]
        b = [0.0, 1.0 - gam2, gam2]
        b_hat = [1.0 - gam2, 0.0, gam2]
        d1 = [0.0, 1.0 / (1.0 - gam2), -gam2 / (1.0 - gam2)]
        order = 2
    elseif var_sym === :W3
        # 4-stage stiffly-accurate L-stable 3rd-order Rosenbrock-W (ROS34PW2, Rang & Angermann 2005):
        # satisfies all 8 classical W3 conditions, R(inf) = 0, stiff accuracy, plus W2 embedded error.
        A = [
            0.0                    0.0                     0.0 0.0;
            8.7173304301691801e-1  0.0                     0.0 0.0;
            8.4457060015369423e-1 -1.1299064236484185e-1   0.0 0.0;
            0.0                    0.0                     1.0 0.0;
        ]
        G = [
             4.3586652150845900e-1  0.0                    0.0                   0.0;
            -8.7173304301691801e-1  4.3586652150845900e-1  0.0                   0.0;
            -9.0338057013044082e-1  5.4180672388095326e-2  4.3586652150845900e-1 0.0;
             2.4212380706095346e-1 -1.2232505839045147e+0  5.4526025533510214e-1 4.3586652150845900e-1;
        ]
        b = [
            2.4212380706095346e-1,
           -1.2232505839045147e+0,
            1.5452602553351021e+0,
            4.3586652150845900e-1,
        ]
        b_hat = [
            3.7810903145819369e-1,
           -9.6042292212423178e-2,
            5.0000000000000000e-1,
            2.1793326075422950e-1,
        ]
        B = A + G
        ones4 = ones(4)
        alpha_v = A * ones4
        g_v = G * ones4
        binv1 = B \ ones4
        d1 = vcat(ones4', alpha_v', g_v', binv1') \ [1.0, 0.0, 0.0, 1.0]
        order = 3
    else
        throw(ArgumentError("Unknown PERSO variant '$variant'; expected :W2, :W2_Cayley, :W2SA, or :W3"))
    end

    gam, A_u, C_mat, m, m_hat, m_diff, m_d2 = _transform_rosenbrock(A, G, b, b_hat, d1)
    return PERSOTableau(
        var_sym,
        order,
        length(b),
        gam,
        A,
        G,
        b,
        b_hat,
        A_u,
        C_mat,
        m,
        m_hat,
        m_diff,
        m_d2,
    )
end
