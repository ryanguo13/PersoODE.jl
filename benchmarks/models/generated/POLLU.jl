# Verwer (1994) POLLU atmospheric photochemistry stiff ODE benchmark (n=20, m=25).
# Source: https://raw.githubusercontent.com/SciML/SciMLBenchmarks.jl/master/benchmarks/StiffODE/Pollution.jmd

using LinearAlgebra
using SparseArrays
using PersoODE: InPlaceFluxJacobian

const _POLLU_K1  = 0.35e0
const _POLLU_K2  = 0.266e2
const _POLLU_K3  = 0.123e5
const _POLLU_K4  = 0.86e-3
const _POLLU_K5  = 0.82e-3
const _POLLU_K6  = 0.15e5
const _POLLU_K7  = 0.13e-3
const _POLLU_K8  = 0.24e5
const _POLLU_K9  = 0.165e5
const _POLLU_K10 = 0.9e4
const _POLLU_K11 = 0.22e-1
const _POLLU_K12 = 0.12e5
const _POLLU_K13 = 0.188e1
const _POLLU_K14 = 0.163e5
const _POLLU_K15 = 0.48e7
const _POLLU_K16 = 0.35e-3
const _POLLU_K17 = 0.175e-1
const _POLLU_K18 = 0.1e9
const _POLLU_K19 = 0.444e12
const _POLLU_K20 = 0.124e4
const _POLLU_K21 = 0.21e1
const _POLLU_K22 = 0.578e1
const _POLLU_K23 = 0.474e-1
const _POLLU_K24 = 0.178e4
const _POLLU_K25 = 0.312e1

function _pollu_flux!(v::AbstractVector, y::AbstractVector)
    @inbounds begin
        y1  = y[1]
        y2  = y[2]
        y3  = y[3]
        y4  = y[4]
        y5  = y[5]
        y6  = y[6]
        y7  = y[7]
        y9  = y[9]
        y10 = y[10]
        y11 = y[11]
        y13 = y[13]
        y14 = y[14]
        y16 = y[16]
        y17 = y[17]
        y19 = y[19]
        y20 = y[20]

        v[1]  = _POLLU_K1  * y1
        v[2]  = _POLLU_K2  * y2  * y4
        v[3]  = _POLLU_K3  * y5  * y2
        v[4]  = _POLLU_K4  * y7
        v[5]  = _POLLU_K5  * y7
        v[6]  = _POLLU_K6  * y7  * y6
        v[7]  = _POLLU_K7  * y9
        v[8]  = _POLLU_K8  * y9  * y6
        v[9]  = _POLLU_K9  * y11 * y2
        v[10] = _POLLU_K10 * y11 * y1
        v[11] = _POLLU_K11 * y13
        v[12] = _POLLU_K12 * y10 * y2
        v[13] = _POLLU_K13 * y14
        v[14] = _POLLU_K14 * y1  * y6
        v[15] = _POLLU_K15 * y3
        v[16] = _POLLU_K16 * y4
        v[17] = _POLLU_K17 * y4
        v[18] = _POLLU_K18 * y16
        v[19] = _POLLU_K19 * y16
        v[20] = _POLLU_K20 * y17 * y6
        v[21] = _POLLU_K21 * y19
        v[22] = _POLLU_K22 * y19
        v[23] = _POLLU_K23 * y1  * y4
        v[24] = _POLLU_K24 * y19 * y1
        v[25] = _POLLU_K25 * y20
    end
    return v
end

function _pollu_update_G!(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nz = G.nzval
    @inbounds begin
        y1  = Float64(y[1])
        y2  = Float64(y[2])
        y4  = Float64(y[4])
        y5  = Float64(y[5])
        y6  = Float64(y[6])
        y7  = Float64(y[7])
        y9  = Float64(y[9])
        y10 = Float64(y[10])
        y11 = Float64(y[11])
        y17 = Float64(y[17])
        y19 = Float64(y[19])

        # Col 1 (y[1]): rows [1, 10, 14, 23, 24]
        nz[1]  = _POLLU_K1
        nz[2]  = _POLLU_K10 * y11
        nz[3]  = _POLLU_K14 * y6
        nz[4]  = _POLLU_K23 * y4
        nz[5]  = _POLLU_K24 * y19

        # Col 2 (y[2]): rows [2, 3, 9, 12]
        nz[6]  = _POLLU_K2  * y4
        nz[7]  = _POLLU_K3  * y5
        nz[8]  = _POLLU_K9  * y11
        nz[9]  = _POLLU_K12 * y10

        # Col 3 (y[3]): row [15]
        nz[10] = _POLLU_K15

        # Col 4 (y[4]): rows [2, 16, 17, 23]
        nz[11] = _POLLU_K2  * y2
        nz[12] = _POLLU_K16
        nz[13] = _POLLU_K17
        nz[14] = _POLLU_K23 * y1

        # Col 5 (y[5]): row [3]
        nz[15] = _POLLU_K3  * y2

        # Col 6 (y[6]): rows [6, 8, 14, 20]
        nz[16] = _POLLU_K6  * y7
        nz[17] = _POLLU_K8  * y9
        nz[18] = _POLLU_K14 * y1
        nz[19] = _POLLU_K20 * y17

        # Col 7 (y[7]): rows [4, 5, 6]
        nz[20] = _POLLU_K4
        nz[21] = _POLLU_K5
        nz[22] = _POLLU_K6  * y6

        # Col 8 (y[8]): empty

        # Col 9 (y[9]): rows [7, 8]
        nz[23] = _POLLU_K7
        nz[24] = _POLLU_K8  * y6

        # Col 10 (y[10]): row [12]
        nz[25] = _POLLU_K12 * y2

        # Col 11 (y[11]): rows [9, 10]
        nz[26] = _POLLU_K9  * y2
        nz[27] = _POLLU_K10 * y1

        # Col 12 (y[12]): empty

        # Col 13 (y[13]): row [11]
        nz[28] = _POLLU_K11

        # Col 14 (y[14]): row [13]
        nz[29] = _POLLU_K13

        # Col 15 (y[15]): empty

        # Col 16 (y[16]): rows [18, 19]
        nz[30] = _POLLU_K18
        nz[31] = _POLLU_K19

        # Col 17 (y[17]): row [20]
        nz[32] = _POLLU_K20 * y6

        # Col 18 (y[18]): empty

        # Col 19 (y[19]): rows [21, 22, 24]
        nz[33] = _POLLU_K21
        nz[34] = _POLLU_K22
        nz[35] = _POLLU_K24 * y1

        # Col 20 (y[20]): row [25]
        nz[36] = _POLLU_K25
    end
    return G
end

function _pollu_build_stoichiometry()::SparseMatrixCSC{Float64, Int}
    I = Int[
        # dy[1] = -r1-r10-r14-r23-r24+r2+r3+r9+r11+r12+r22+r25
        1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
        # dy[2] = -r2-r3-r9-r12+r1+r21
        2, 2, 2, 2, 2, 2,
        # dy[3] = -r15+r1+r17+r19+r22
        3, 3, 3, 3, 3,
        # dy[4] = -r2-r16-r17-r23+r15
        4, 4, 4, 4, 4,
        # dy[5] = -r3+r4+r4+r6+r7+r13+r20
        5, 5, 5, 5, 5, 5,
        # dy[6] = -r6-r8-r14-r20+r3+r18+r18
        6, 6, 6, 6, 6, 6,
        # dy[7] = -r4-r5-r6+r13
        7, 7, 7, 7,
        # dy[8] = r4+r5+r6+r7
        8, 8, 8, 8,
        # dy[9] = -r7-r8
        9, 9,
        # dy[10] = -r12+r7+r9
        10, 10, 10,
        # dy[11] = -r9-r10+r8+r11
        11, 11, 11, 11,
        # dy[12] = r9
        12,
        # dy[13] = -r11+r10
        13, 13,
        # dy[14] = -r13+r12
        14, 14,
        # dy[15] = r14
        15,
        # dy[16] = -r18-r19+r16
        16, 16, 16,
        # dy[17] = -r20
        17,
        # dy[18] = r20
        18,
        # dy[19] = -r21-r22-r24+r23+r25
        19, 19, 19, 19, 19,
        # dy[20] = -r25+r24
        20, 20,
    ]
    J = Int[
        # dy[1]
        1, 10, 14, 23, 24, 2, 3, 9, 11, 12, 22, 25,
        # dy[2]
        2, 3, 9, 12, 1, 21,
        # dy[3]
        15, 1, 17, 19, 22,
        # dy[4]
        2, 16, 17, 23, 15,
        # dy[5]
        3, 4, 6, 7, 13, 20,
        # dy[6]
        6, 8, 14, 20, 3, 18,
        # dy[7]
        4, 5, 6, 13,
        # dy[8]
        4, 5, 6, 7,
        # dy[9]
        7, 8,
        # dy[10]
        12, 7, 9,
        # dy[11]
        9, 10, 8, 11,
        # dy[12]
        9,
        # dy[13]
        11, 10,
        # dy[14]
        13, 12,
        # dy[15]
        14,
        # dy[16]
        18, 19, 16,
        # dy[17]
        20,
        # dy[18]
        20,
        # dy[19]
        21, 22, 24, 23, 25,
        # dy[20]
        25, 24,
    ]
    V = Float64[
        # dy[1]
        -1.0, -1.0, -1.0, -1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0,
        # dy[2]
        -1.0, -1.0, -1.0, -1.0, 1.0, 1.0,
        # dy[3]
        -1.0, 1.0, 1.0, 1.0, 1.0,
        # dy[4]
        -1.0, -1.0, -1.0, -1.0, 1.0,
        # dy[5]
        -1.0, 2.0, 1.0, 1.0, 1.0, 1.0,
        # dy[6]
        -1.0, -1.0, -1.0, -1.0, 1.0, 2.0,
        # dy[7]
        -1.0, -1.0, -1.0, 1.0,
        # dy[8]
        1.0, 1.0, 1.0, 1.0,
        # dy[9]
        -1.0, -1.0,
        # dy[10]
        -1.0, 1.0, 1.0,
        # dy[11]
        -1.0, -1.0, 1.0, 1.0,
        # dy[12]
        1.0,
        # dy[13]
        -1.0, 1.0,
        # dy[14]
        -1.0, 1.0,
        # dy[15]
        1.0,
        # dy[16]
        -1.0, -1.0, 1.0,
        # dy[17]
        -1.0,
        # dy[18]
        1.0,
        # dy[19]
        -1.0, -1.0, -1.0, 1.0, 1.0,
        # dy[20]
        -1.0, 1.0,
    ]
    S = sparse(I, J, V, 20, 25)
    dropzeros!(S)
    return S
end

function _pollu_build_groups(S::SparseMatrixCSC{Float64, Int})::Vector{Vector{Int}}
    n_rxns = size(S, 2)
    colptr = S.colptr
    rowval = S.rowval
    nzval = S.nzval
    paired = falses(n_rxns)
    groups = Vector{Int}[]
    for i in 1:n_rxns
        paired[i] && continue
        si = colptr[i]
        ei = colptr[i + 1] - 1
        leni = ei - si + 1
        partner = 0
        for j in (i + 1):n_rxns
            paired[j] && continue
            sj = colptr[j]
            ej = colptr[j + 1] - 1
            if ej - sj + 1 == leni
                same_neg = true
                @inbounds for offset in 0:(leni - 1)
                    if rowval[si + offset] != rowval[sj + offset] ||
                       nzval[si + offset] != -nzval[sj + offset]
                        same_neg = false
                        break
                    end
                end
                if same_neg
                    partner = j
                    break
                end
            end
        end
        if partner != 0
            paired[i] = true
            paired[partner] = true
            push!(groups, Int[i, partner])
        else
            paired[i] = true
            push!(groups, Int[i])
        end
    end
    return groups
end

"""
    load_POLLU()

Load the Verwer (1994) `POLLU` atmospheric photochemistry stiff ODE benchmark (`n=20, m=25`)
with zero-allocation `flux!` and `InPlaceFluxJacobian`.
"""
function load_POLLU()
    S = _pollu_build_stoichiometry()

    y0 = zeros(Float64, 20)
    y0[2]  = 0.2
    y0[4]  = 0.04
    y0[7]  = 0.1
    y0[8]  = 0.3
    y0[9]  = 0.01
    y0[17] = 0.007

    groups = _pollu_build_groups(S)

    G_colptr = Int[1, 6, 10, 11, 15, 16, 20, 23, 23, 25, 26, 28, 28, 29, 30, 30, 32, 33, 33, 36, 37]
    G_rowval = Int[
        1, 10, 14, 23, 24,
        2, 3, 9, 12,
        15,
        2, 16, 17, 23,
        3,
        6, 8, 14, 20,
        4, 5, 6,
        7, 8,
        12,
        9, 10,
        11,
        13,
        18, 19,
        20,
        21, 22, 24,
        25,
    ]

    dependencies = SparseMatrixCSC{Bool, Int}(25, 20, copy(G_colptr), copy(G_rowval), fill(true, 36))
    G_template = SparseMatrixCSC{Float64, Int}(25, 20, G_colptr, G_rowval, zeros(Float64, 36))
    _pollu_update_G!(G_template, y0)
    flux_jac = InPlaceFluxJacobian(G_template, _pollu_update_G!)

    pools = Matrix{Float64}(nullspace(Matrix(S'))')
    for i in 1:size(pools, 1)
        row = @view pools[i, :]
        nrm = norm(row)
        if nrm > 0.0
            row ./= nrm
        end
    end

    species_names = ["y$i" for i in 1:20]

    return (;
        id = "POLLU",
        name = "Verwer1994_Atmospheric_Pollution",
        S = S,
        y0 = y0,
        groups = groups,
        dependencies = dependencies,
        pools = pools,
        flux! = _pollu_flux!,
        flux_jac = flux_jac,
        default_tspan = (0.0, 60.0),
        species_names = species_names,
    )
end
