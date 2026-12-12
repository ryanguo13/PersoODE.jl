# Auto-generated from SBML by benchmarks/download_and_codegen_sbml.py
# Model: BIOMD0000000070 (Holzhutter2004 Human Erythrocyte Metabolism)
# SBML SHA-256: e7c75807c9fb400701117f80393a8a5f60d407bab3dd9b809ae6f2d7216eee18

module _Model_BIOMD0000000070

using SparseArrays
using PersoODE: InPlaceFluxJacobian

const ID = "BIOMD0000000070"
const NAME = "Holzhutter2004 Human Erythrocyte Metabolism"
const DEFAULT_TSPAN = (0.0, 100.0)
const SPECIES_NAMES = String["Glcin", "MgATP", "Glc6P", "MgADP", "Fru6P", "Fru16P2", "GraP", "DHAP", "Phi", "NAD", "Gri13P2", "NADH", "Gri3P", "Gri23P2f", "Gri2P", "PEP", "Pyr", "Lac", "NADPHf", "NADPf", "AMPf", "ADPf", "GlcA6P", "Rul5P", "GSSG", "GSH", "Xul5P", "Rib5P", "Sed7P", "E4P", "MgAMP", "ATPf", "Mgf", "MgGri23P2", "P1NADP", "P1f", "P1NADPH", "P2NADP", "P2f", "P2NADPH"]

const N_STATES = 40
const N_RXNS = 38

const S_COLPTR = Int[
    1, 2, 6, 8, 12, 15, 17, 22, 26, 28, 31, 33, 35, 39, 43, 47,
    50, 54, 58, 62, 66, 68, 70, 72, 76, 80, 83, 87, 88, 89, 90, 93,
    96, 99, 102, 105, 108, 111, 114,
]
const S_ROWVAL = Int[
    1, 1, 2, 3, 4, 3, 5, 2, 4, 5, 6, 6, 7, 8, 7, 8,
    7, 9, 10, 11, 12, 2, 4, 11, 13, 11, 14, 9, 13, 14, 13, 15,
    15, 16, 2, 4, 16, 17, 10, 12, 17, 18, 17, 18, 19, 20, 2, 4,
    9, 2, 4, 21, 22, 3, 19, 20, 23, 19, 20, 23, 24, 19, 20, 25,
    26, 25, 26, 24, 27, 24, 28, 7, 27, 28, 29, 5, 7, 29, 30, 2,
    28, 31, 5, 7, 27, 30, 9, 18, 17, 2, 32, 33, 4, 22, 33, 21,
    31, 33, 14, 33, 34, 20, 35, 36, 19, 36, 37, 20, 38, 39, 19, 39,
    40,
]
const S_NZVAL = Float64[
    1.0, -1.0, -1.0, 1.0, 1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, 1.0, 1.0, 1.0, -1.0,
    -1.0, -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
    1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    1.0, 1.0, -1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    2.0, 1.0, -2.0, -1.0, 1.0, -1.0, 1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0,
    1.0, -1.0, 1.0, 1.0, -1.0, 1.0, 1.0, 1.0,
    -1.0, 1.0, 1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
    1.0, 1.0, -1.0, 1.0, -1.0, 1.0, 1.0, 1.0,
    -1.0,
]

const Y0 = Float64[
    4.5663, 1.4, 0.0394, 0.1, 0.0153, 0.0097, 0.0061, 0.1492,
    0.9992, 0.0653, 0.0005, 0.0002, 0.0658, 2.0601, 0.0084, 0.0109,
    0.084, 1.6803, 0.004, 0.0, 0.0, 0.25, 0.025, 0.0047,
    0.0004, 3.1136, 0.0127, 0.014, 0.0154, 0.0063, 0.0, 0.25,
    0.8, 0.5, 0.0, 0.0, 0.024, 0.0, 0.0, 0.024,
]

const GROUPS = Vector{Int}[
    Int[1],
    Int[2],
    Int[3],
    Int[4],
    Int[5],
    Int[6],
    Int[7],
    Int[8],
    Int[9],
    Int[10],
    Int[11],
    Int[12],
    Int[13],
    Int[14],
    Int[15],
    Int[16],
    Int[17],
    Int[18],
    Int[19],
    Int[20],
    Int[21],
    Int[22],
    Int[23],
    Int[24],
    Int[25],
    Int[26],
    Int[27],
    Int[28],
    Int[29],
    Int[30],
    Int[31],
    Int[32],
    Int[33],
    Int[34],
    Int[35],
    Int[36],
    Int[37],
    Int[38],
]

const DEPENDENCIES = reshape(Bool[
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, true, false, false, false, true, false, false,
    false, false, true, false, false, true, true, true, true, false, false, false, false, false, false, true,
    false, false, false, false, true, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, true, false, false, false, true, false, false, false, false, true, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, true, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, true, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, true, true, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, true, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, true, true, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, true, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, true, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, true, false, false, false, false, true, true, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, true, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    true, true, false, false, false, false, false, true, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, true, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
], 38, 40)

const POOLS = reshape(Float64[
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -0.07722462718079845,
    0.37907661297689665, 0.14411838897137536, 0.9312976823894702, 0.12444986162575476, 0.565635702584053, 0.4239014764242126, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, -0.07722462718079862, 0.37907661297689665, 0.14411838897137533,
    0.9312976823894705, 0.12444986162575368, 0.5656357025840529, 0.42390147642421255, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.354873725584687,
    0.00483019409610857, 0.00498767341471042, -0.4243283084724696, 1.0, -0.2953980973517022, 1.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.3548737255846869, 0.004830194096108461, 0.004987673414710144,
    -0.4243283084724699, 0.9999999999999987, -0.2953980973517023, 0.9999999999999992, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -0.04192450048325484, -0.6715779403931861,
    0.5825945552850786, 0.21760976566500237, -0.3163297670789117, -0.24949214813702134, 0.6188491568753731, -0.04192450048325463, -0.671577940393186, 0.5825945552850788,
    0.2176097656650021, -0.31632976707891214, -0.24949214813702134, 0.6188491568753732, 0.2422641047650318, 0.5929539571209533, -0.028800930212229892, 0.0852876130279679,
    -0.47214451080850406, 0.19530574984688812, 0.7042590297811908, 0.24226410476503207, 0.5929539571209534, -0.028800930212229923, 0.08528761302796752, -0.47214451080850156,
    0.19530574984688853, 0.704259029781191, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    1.0, -0.683143356649888, 0.09362605362368365, 0.17113691644125661, -0.022714373793893714, 1.0, -0.6371767748971602, 0.49999999999999983,
    -0.34157167832494406, 0.04681302681184179, 0.08556845822062832, -0.011357186896946756, 0.5, -0.31858838744858015, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, -0.07722462718079855, 0.3790766129768965, 0.14411838897137536, 0.9312976823894697, 0.12444986162575344, 0.5656357025840527,
    0.4239014764242124, 0.24226410476503166, 0.5929539571209533, -0.028800930212229844, 0.0852876130279679, -0.47214451080850056, 0.19530574984688842, 0.704259029781191,
    -0.31948873194583055, -0.2138773441440569, 0.17291931918360526, 0.846010069361502, 0.5965943724342566, 0.37032995273716446, -0.2803575533569785, -0.3194887319458303,
    -0.21387734414405687, 0.1729193191836056, 0.8460100693615017, 0.5965943724342603, 0.37032995273716424, -0.2803575533569775, 0.031668550631720555, 0.3284220596068143,
    1.0, -0.4119739380019694, 0.02094599809503233, -0.05902179919021789, -0.2671544270233928, 0.07359305111497512, 1.0, 0.4174054447149209,
    -0.6295837036669714, 0.33727576517394464, 0.19047034894680362, -0.8860035838987657, 0.03166855063172033, 0.32842205960681353, 0.9999999999999996, -0.4119739380019687,
    0.020945998095033076, -0.059021799190218084, -0.2671544270233925, 0.3017076388997181, -0.011377793208564212, 0.2103724624049765, 1.0, -0.09454031553867855,
    -0.9836311825971495, -0.16830303366595586, 0.34363213938297266, 0.6602001471846224, -0.3722220928801024, 0.7823902343349975, 0.22178945154023433, -0.7341390344601284,
    -0.7871521905413281, 0.30170763889971797, -0.011377793208564066, 0.21037246240497656, 0.9999999999999997, -0.09454031553867676, -0.9836311825971499, -0.168303033665955,
], 7, 40)

const G_COLPTR = Int[
    1, 3, 13, 16, 22, 26, 29, 35, 37, 39, 41, 44, 46, 49, 55, 57,
    59, 63, 66, 72, 78, 81, 83, 85, 88, 89, 91, 94, 97, 99, 101, 104,
    109, 115, 121, 122, 124, 125, 126, 128, 129,
]
const G_ROWVAL = Int[
    1, 2, 2, 4, 8, 13, 16, 17, 18, 19, 26, 31, 2, 3, 18, 2,
    4, 8, 13, 17, 32, 3, 4, 25, 27, 4, 5, 13, 5, 6, 7, 24,
    25, 27, 5, 6, 7, 28, 7, 14, 7, 8, 9, 7, 14, 8, 10, 11,
    2, 9, 10, 18, 19, 34, 11, 12, 12, 13, 13, 14, 15, 30, 14, 15,
    29, 15, 18, 19, 20, 36, 38, 15, 18, 19, 20, 35, 37, 4, 17, 33,
    17, 32, 18, 19, 19, 22, 23, 20, 20, 21, 22, 24, 27, 23, 24, 26,
    24, 25, 25, 27, 4, 26, 33, 4, 13, 18, 19, 31, 2, 4, 31, 32,
    33, 34, 2, 9, 10, 18, 19, 34, 35, 35, 36, 36, 37, 37, 38, 38,
]
const G_NNZ = 128

function flux!(v::AbstractVector, y::AbstractVector)
    @inbounds begin
        v[1] = 19.764705882352942 * (5.0 - y[1]) / (y[1] / 6.9 + 2.7 * y[1] / 1.7 / 6.9 + 3.9411764705882355)
        v[2] = 10.972222222222223 * (y[1] / (y[1] + 0.1)) * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) / ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0)
        v[3] = 935.0 * (y[3] - y[5] / 0.3925) / (y[3] + 0.182 * (y[5] / 0.071 + 1.0))
        v[4] = 239.0 * (y[5] * y[2] - y[6] * y[4] / 100000.0) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        v[5] = 13930.986430985915 * (y[6] - y[7] * y[8] / 0.114) / (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0)
        v[6] = 5456.600098 * (y[8] - y[7] / 0.0407) / (y[8] + 0.838 * (y[7] / 0.428 + 1.0))
        v[7] = 4410256.41025641 * (y[10] * y[7] * y[9] - y[11] * y[12] / 0.000192) / ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1)
        v[8] = 7142857.142857143 * (y[4] * y[11] - y[2] * y[13] / 1455.0) / ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1)
        v[9] = 76000.0 * (y[11] - (y[14] + y[34]) / 100000.0) / ((y[14] + y[34]) / 0.04 + 1.0)
        v[10] = 0.53 * (y[14] + y[34] - y[13] / 100000.0) / (y[14] + y[34] + 0.2)
        v[11] = 2000.0 * (y[13] - y[15] / 0.145) / (y[13] + 5.0 * (y[15] + 1.0))
        v[12] = 1500.0 * (y[15] - y[16] / 1.7) / (y[15] + y[16] + 1.0)
        v[13] = 570.0 * (y[16] * y[4] - y[17] * y[2] / 13790.0) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        v[14] = 2800000.0 * (y[17] * y[12] - y[18] * y[10] / 9090.0)
        v[15] = 243.4 * (y[17] * y[19] - y[18] * y[20] / 14181.8)
        v[16] = 1.68 * y[2]
        v[17] = 191666.6666666667 * (y[2] * y[21] - y[4] * y[22] / 0.25) / ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121)
        v[18] = 661794.4433777662 * (y[3] * y[20] - y[23] * y[19] / 2000.0) / (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0)
        v[19] = 8750000.0 * (y[23] * y[20] - y[24] * y[19] / 141.7) / ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045)
        v[20] = 90.0 * (y[25] * y[19] / 0.000555504 - (y[26]^2 / 400.0) * y[20] / 0.0728) / (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0)
        v[21] = 0.03 * y[26]
        v[22] = 4634.0 * (y[24] - y[27] / 2.7) / (y[24] + 0.19 * (y[27] / 0.5 + 1.0))
        v[23] = 730.0 * (y[24] - y[28] / 3.0) / (y[24] + 0.78 * (y[28] / 2.2 + 1.0))
        v[24] = 23.5 * (y[28] * y[27] - y[7] * y[29] / 1.05) / ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7])
        v[25] = 27.2 * (y[29] * y[7] - y[30] * y[5] / 1.05) / ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30])
        v[26] = 1.1 * (y[28] * y[2] - y[31] / 100000.0) / ((y[2] + 0.03) * (y[28] + 0.57))
        v[27] = 23.5 * (y[30] * y[27] - y[7] * y[5] / 1.2) / ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7])
        v[28] = 100.0 * (1.0 - y[9])
        v[29] = 10000.0 * (1.68 - y[18])
        v[30] = 10000.0 * (0.084 - y[17])
        v[31] = 10000000.0 * (y[2] - y[33] * y[32] / 0.072)
        v[32] = 10000000.0 * (y[4] - y[33] * y[22] / 0.76)
        v[33] = 10000000.0 * (y[31] - y[33] * y[21] / 16.64)
        v[34] = 10000000.0 * (y[34] - y[33] * y[14] / 1.667)
        v[35] = 10000000.0 * (y[35] - y[36] * y[20] / 0.0002)
        v[36] = 10000000.0 * (y[37] - y[36] * y[19] / 1e-05)
        v[37] = 10000000.0 * (y[38] - y[39] * y[20] / 1e-05)
        v[38] = 10000000.0 * (y[40] - y[39] * y[19] / 0.0002)
    end
    return v
end

function update_G!(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nzval = G.nzval
    @inbounds begin
        nzval[1] = (-19.764705882352942 * (y[1] / 6.9 + 2.7 * y[1] / 1.7 / 6.9 + 3.9411764705882355) - 7.413870919211676 * (5.0 - y[1])) / ((y[1] / 6.9 + 2.7 * y[1] / 1.7 / 6.9 + 3.9411764705882355) * (y[1] / 6.9 + 2.7 * y[1] / 1.7 / 6.9 + 3.9411764705882355))
        nzval[2] = 10.972222222222223 * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) * ((y[1] + 0.1 - y[1]) / ((y[1] + 0.1) * (y[1] + 0.1))) / ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0)
        nzval[3] = (10.972222222222223 * (y[1] / (y[1] + 0.1)) * (2.1012658227848102 * y[33] / 1.14 + 1.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) - 7.619598765432099 * (y[1] / (y[1] + 0.1)) * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) * (y[33] / 1.14 + 1.0)) / (((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0))
        nzval[4] = (239.0 * y[5] * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) - 239.0 * (y[5] * y[2] - y[6] * y[4] / 100000.0) * (y[5] + 0.1) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0)) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[5] = (7142857.142857143 * -(y[13] / 1455.0) * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) - 14880952.380952382 * (y[4] * y[11] - y[2] * y[13] / 1455.0) * (y[13] / 1.2 + 1.0)) / (((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1))
        nzval[6] = (570.0 * -(y[17] / 13790.0) * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) - 570.0 * (y[16] * y[4] - y[17] * y[2] / 13790.0) * (y[16] + 0.225) * (y[4] + 0.474) * (22.418879056047196 * ((y[32] + y[2]) / 3.39 + 1.0)^3 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4))) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        nzval[7] = 1.68
        nzval[8] = (191666.6666666667 * y[21] * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) - 2129629.6296296297 * (y[2] * y[21] - y[4] * y[22] / 0.25) * (y[21] / 0.08 + 1.0)) / (((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121))
        nzval[9] = -(883570.6854175783 * (y[3] * y[20] - y[23] * y[19] / 2000.0)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[10] = -(56818181.81818182 * (y[23] * y[20] - y[24] * y[19] / 141.7)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[11] = (1.1 * y[28] * (y[2] + 0.03) * (y[28] + 0.57) - 1.1 * (y[28] * y[2] - y[31] / 100000.0) * (y[28] + 0.57)) / ((y[2] + 0.03) * (y[28] + 0.57) * (y[2] + 0.03) * (y[28] + 0.57))
        nzval[12] = 10000000.0
        nzval[13] = (10.972222222222223 * (y[1] / (y[1] + 0.1)) * -(y[4] / 3900.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) - 2438.271604938272 * (y[1] / (y[1] + 0.1)) * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) * (y[33] / 1.03 + 1.0)) / (((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0))
        nzval[14] = (935.0 * (y[3] + 0.182 * (y[5] / 0.071 + 1.0)) - 935.0 * (y[3] - y[5] / 0.3925)) / ((y[3] + 0.182 * (y[5] / 0.071 + 1.0)) * (y[3] + 0.182 * (y[5] / 0.071 + 1.0)))
        nzval[15] = (661794.4433777662 * y[20] * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) - 661794.4433777662 * (y[3] * y[20] - y[23] * y[19] / 2000.0) * (14.992503748125937 * y[20] / 0.00367)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[16] = 10.972222222222223 * (y[1] / (y[1] + 0.1)) * -(y[3] / 3900.0) / ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0)
        nzval[17] = 239.0 * -(y[6] / 100000.0) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[18] = (7142857.142857143 * y[11] * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) - 20408163.265306123 * (y[4] * y[11] - y[2] * y[13] / 1455.0) * (y[11] / 0.002 + 1.0)) / (((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1))
        nzval[19] = (570.0 * y[16] * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) - 570.0 * (y[16] * y[4] - y[17] * y[2] / 13790.0) * (y[16] + 0.225) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0)) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        nzval[20] = (191666.6666666667 * -(y[22] / 0.25) * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) - 191666.6666666667 * (y[2] * y[21] - y[4] * y[22] / 0.25) * (y[22] / 0.0121 + 9.090909090909092)) / (((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121))
        nzval[21] = 10000000.0
        nzval[22] = (-2382.165605095541 * (y[3] + 0.182 * (y[5] / 0.071 + 1.0)) - 2396.760563380282 * (y[3] - y[5] / 0.3925)) / ((y[3] + 0.182 * (y[5] / 0.071 + 1.0)) * (y[3] + 0.182 * (y[5] / 0.071 + 1.0)))
        nzval[23] = (239.0 * y[2] * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) - 239.0 * (y[5] * y[2] - y[6] * y[4] / 100000.0) * ((y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) + 0.004288 * (y[5] + 0.1) * (y[2] + 0.068) * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^3 * (-(10.0 * (y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) * ((y[21] + y[31]) / 0.033 + 1.0)) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0) * ((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0))))) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[24] = (27.2 * -(y[30] / 1.05) * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) - 27.2 * (y[29] * y[7] - y[30] * y[5] / 1.05) * (0.4653 * y[7] + 0.8683 * y[30] + 0.006095)) / (((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]))
        nzval[25] = (23.5 * -(y[7] / 1.2) * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) - 23.5 * (y[30] * y[27] - y[7] * y[5] / 1.2) * (0.122 * y[30] + 0.0287 * y[7] + 0.0003)) / (((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]))
        nzval[26] = 239.0 * -(y[4] / 100000.0) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[27] = (13930.986430985915 * (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0) - 13930.986430985915 * (y[6] - y[7] * y[8] / 0.114) * (y[7] / 0.0012496 + 140.8450704225352)) / ((y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0) * (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0))
        nzval[28] = -(570.0 * (y[16] * y[4] - y[17] * y[2] / 13790.0) * (y[16] + 0.225) * (y[4] + 0.474) * (-(15200.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 * (y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^3) / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4 * (y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4))) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        nzval[29] = (13930.986430985915 * -(y[8] / 0.114) * (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0) - 13930.986430985915 * (y[6] - y[7] * y[8] / 0.114) * (y[8] / 0.00208208 + y[6] / 0.0012496 + 17.482517482517483)) / ((y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0) * (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0))
        nzval[30] = (-134068.79847665847 * (y[8] + 0.838 * (y[7] / 0.428 + 1.0)) - 10683.717014308411 * (y[8] - y[7] / 0.0407)) / ((y[8] + 0.838 * (y[7] / 0.428 + 1.0)) * (y[8] + 0.838 * (y[7] / 0.428 + 1.0)))
        nzval[31] = (4410256.41025641 * y[10] * y[9] * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) - 882051282.051282 * (y[10] * y[7] * y[9] - y[11] * y[12] / 0.000192) * (y[10] / 0.05 + 1.0) * (y[9] / 3.9 + 1.0)) / (((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1))
        nzval[32] = (23.5 * -(y[29] / 1.05) * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) - 23.5 * (y[28] * y[27] - y[7] * y[29] / 1.05) * (0.41139 * y[29] + 48.8 * y[27] + 12.432)) / (((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]))
        nzval[33] = (27.2 * y[29] * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) - 27.2 * (y[29] * y[7] - y[30] * y[5] / 1.05) * (y[29] + 0.4653 * y[5] + 0.04765)) / (((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]))
        nzval[34] = (23.5 * -(y[5] / 1.2) * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) - 23.5 * (y[30] * y[27] - y[7] * y[5] / 1.2) * (0.0287 * y[5] + 0.215 * y[27] + 0.0548)) / (((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]))
        nzval[35] = (13930.986430985915 * -(y[7] / 0.114) * (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0) - 13930.986430985915 * (y[6] - y[7] * y[8] / 0.114) * ((y[7] + 0.1906) / 0.00208208)) / ((y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0) * (y[6] / 0.0071 + y[7] / 0.0572 + y[8] * (y[7] + 0.1906) / 0.00208208 + y[6] * y[7] / 0.0012496 + 1.0))
        nzval[36] = (5456.600098 * (y[8] + 0.838 * (y[7] / 0.428 + 1.0)) - 5456.600098 * (y[8] - y[7] / 0.0407)) / ((y[8] + 0.838 * (y[7] / 0.428 + 1.0)) * (y[8] + 0.838 * (y[7] / 0.428 + 1.0)))
        nzval[37] = (4410256.41025641 * y[10] * y[7] * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) - 1130834.9769888232 * (y[10] * y[7] * y[9] - y[11] * y[12] / 0.000192) * (y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0)) / (((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1))
        nzval[38] = -100.0
        nzval[39] = (4410256.41025641 * y[7] * y[9] * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) - 88205128.2051282 * (y[10] * y[7] * y[9] - y[11] * y[12] / 0.000192) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0)) / (((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1))
        nzval[40] = 2800000.0 * -(y[18] / 9090.0)
        nzval[41] = (4410256.41025641 * -(y[12] / 0.000192) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) - 1260073260.07326 * (y[10] * y[7] * y[9] - y[11] * y[12] / 0.000192) * (y[12] / 0.0083 + 1.0)) / (((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1))
        nzval[42] = (7142857.142857143 * y[4] * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) - 3571428571.428571 * (y[4] * y[11] - y[2] * y[13] / 1455.0) * (y[4] / 0.35 + 1.0)) / (((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1))
        nzval[43] = 76000.0 / ((y[14] + y[34]) / 0.04 + 1.0)
        nzval[44] = (4410256.41025641 * -(y[11] / 0.000192) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) - 531356194.00679636 * (y[10] * y[7] * y[9] - y[11] * y[12] / 0.000192) * (y[11] / 0.0035 + 1.0)) / (((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1) * ((y[10] / 0.05 + 1.0) * (y[7] / 0.005 + 1.0) * (y[9] / 3.9 + 1.0) + (y[12] / 0.0083 + 1.0) * (y[11] / 0.0035 + 1.0) - 1))
        nzval[45] = 2800000.0 * y[17]
        nzval[46] = (7142857.142857143 * -(y[2] / 1455.0) * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) - 5952380.952380952 * (y[4] * y[11] - y[2] * y[13] / 1455.0) * (y[2] / 0.48 + 1.0)) / (((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1) * ((y[4] / 0.35 + 1.0) * (y[11] / 0.002 + 1.0) + (y[2] / 0.48 + 1.0) * (y[13] / 1.2 + 1.0) - 1))
        nzval[47] = -5.300000000000001e-06 / (y[14] + y[34] + 0.2)
        nzval[48] = (2000.0 * (y[13] + 5.0 * (y[15] + 1.0)) - 2000.0 * (y[13] - y[15] / 0.145)) / ((y[13] + 5.0 * (y[15] + 1.0)) * (y[13] + 5.0 * (y[15] + 1.0)))
        nzval[49] = -(10.972222222222223 * (y[1] / (y[1] + 0.1)) * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) * (y[33] / 3.5432 + 0.37037037037037035)) / (((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0))
        nzval[50] = (-0.76 * ((y[14] + y[34]) / 0.04 + 1.0) - 1900000.0 * (y[11] - (y[14] + y[34]) / 100000.0)) / (((y[14] + y[34]) / 0.04 + 1.0) * ((y[14] + y[34]) / 0.04 + 1.0))
        nzval[51] = (0.53 * (y[14] + y[34] + 0.2) - 0.53 * (y[14] + y[34] - y[13] / 100000.0)) / ((y[14] + y[34] + 0.2) * (y[14] + y[34] + 0.2))
        nzval[52] = -(289119.4597543758 * (y[3] * y[20] - y[23] * y[19] / 2000.0)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[53] = -(72916666.66666667 * (y[23] * y[20] - y[24] * y[19] / 141.7) * (y[20] / 0.018 + 1.0)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[54] = 10000000.0 * -(y[33] / 1.667)
        nzval[55] = (-13793.103448275862 * (y[13] + 5.0 * (y[15] + 1.0)) - 10000.0 * (y[13] - y[15] / 0.145)) / ((y[13] + 5.0 * (y[15] + 1.0)) * (y[13] + 5.0 * (y[15] + 1.0)))
        nzval[56] = (1500.0 * (y[15] + y[16] + 1.0) - 1500.0 * (y[15] - y[16] / 1.7)) / ((y[15] + y[16] + 1.0) * (y[15] + y[16] + 1.0))
        nzval[57] = (-882.3529411764706 * (y[15] + y[16] + 1.0) - 1500.0 * (y[15] - y[16] / 1.7)) / ((y[15] + y[16] + 1.0) * (y[15] + y[16] + 1.0))
        nzval[58] = (570.0 * y[4] * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) - 570.0 * (y[16] * y[4] - y[17] * y[2] / 13790.0) * ((y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) + (y[16] + 0.225) * (y[4] + 0.474) * (-(337.77777777777777 * ((y[32] + y[2]) / 3.39 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4 * (y[16] / 0.225 + 1.0)^3) / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4 * (y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4)))) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        nzval[59] = 570.0 * -(y[2] / 13790.0) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        nzval[60] = 2800000.0 * y[12]
        nzval[61] = 243.4 * y[19]
        nzval[62] = -10000.0
        nzval[63] = 2800000.0 * -(y[10] / 9090.0)
        nzval[64] = 243.4 * -(y[20] / 14181.8)
        nzval[65] = -10000.0
        nzval[66] = 243.4 * y[17]
        nzval[67] = (661794.4433777662 * -(y[23] / 2000.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) - 212113603.6467199 * (y[3] * y[20] - y[23] * y[19] / 2000.0)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[68] = (8750000.0 * -(y[24] / 141.7) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) - 8750000.0 * (y[23] * y[20] - y[24] * y[19] / 141.7) * ((y[23] / 0.058 + 1.0) / 0.0045)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[69] = (90.0 * (y[25] / 0.000555504) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) - 90.0 * (y[25] * y[19] / 0.000555504 - (y[26]^2 / 400.0) * y[20] / 0.0728) * ((y[25] / 0.0652 + 1.0) / 0.00852)) / ((y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0))
        nzval[70] = 10000000.0 * -(y[36] / 1e-05)
        nzval[71] = 10000000.0 * -(y[39] / 0.0002)
        nzval[72] = 243.4 * -(y[18] / 14181.8)
        nzval[73] = (661794.4433777662 * y[3] * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) - 661794.4433777662 * (y[3] * y[20] - y[23] * y[19] / 2000.0) * ((y[3] / 0.0667 + 1.0) / 0.00367)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[74] = (8750000.0 * y[23] * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) - 486111111.1111111 * (y[23] * y[20] - y[24] * y[19] / 141.7) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[75] = (90.0 * -(y[26]^2 / 400.0 / 0.0728) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) - 1285.7142857142856 * (y[25] * y[19] / 0.000555504 - (y[26]^2 / 400.0) * y[20] / 0.0728) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0)) / ((y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0))
        nzval[76] = 10000000.0 * -(y[36] / 0.0002)
        nzval[77] = 10000000.0 * -(y[39] / 1e-05)
        nzval[78] = -(1.024832 * (y[5] * y[2] - y[6] * y[4] / 100000.0) * (y[5] + 0.1) * (y[2] + 0.068) * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^3 * (-(30.3030303030303 * (y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) * (y[5] / 0.1 + 1.0)) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0) * ((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[79] = (191666.6666666667 * y[2] * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) - 2395833.3333333335 * (y[2] * y[21] - y[4] * y[22] / 0.25) * (y[2] / 0.09 + 1.0)) / (((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121))
        nzval[80] = 10000000.0 * -(y[33] / 16.64)
        nzval[81] = (191666.6666666667 * -(y[4] / 0.25) * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) - 191666.6666666667 * (y[2] * y[21] - y[4] * y[22] / 0.25) * (y[4] / 0.0121 + 9.090909090909092)) / (((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121) * ((y[2] / 0.09 + 1.0) * (y[21] / 0.08 + 1.0) + (y[4] + y[22]) / 0.11 + y[4] * y[22] / 0.0121))
        nzval[82] = 10000000.0 * -(y[33] / 0.76)
        nzval[83] = 661794.4433777662 * -(y[19] / 2000.0) / (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0)
        nzval[84] = (8750000.0 * y[20] * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) - 8750000.0 * (y[23] * y[20] - y[24] * y[19] / 141.7) * (100.0 * (y[20] / 0.018 + 1.0) + 17.241379310344826 * y[19] / 0.0045)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[85] = 8750000.0 * -(y[19] / 141.7) / ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045)
        nzval[86] = (4634.0 * (y[24] + 0.19 * (y[27] / 0.5 + 1.0)) - 4634.0 * (y[24] - y[27] / 2.7)) / ((y[24] + 0.19 * (y[27] / 0.5 + 1.0)) * (y[24] + 0.19 * (y[27] / 0.5 + 1.0)))
        nzval[87] = (730.0 * (y[24] + 0.78 * (y[28] / 2.2 + 1.0)) - 730.0 * (y[24] - y[28] / 3.0)) / ((y[24] + 0.78 * (y[28] / 2.2 + 1.0)) * (y[24] + 0.78 * (y[28] / 2.2 + 1.0)))
        nzval[88] = (90.0 * (y[19] / 0.000555504) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) - 90.0 * (y[25] * y[19] / 0.000555504 - (y[26]^2 / 400.0) * y[20] / 0.0728) * (15.337423312883438 * y[19] / 0.00852)) / ((y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0))
        nzval[89] = (90.0 * -(y[20] * (2.0 * y[26] / 400.0) / 0.0728) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) - 90.0 * (y[25] * y[19] / 0.000555504 - (y[26]^2 / 400.0) * y[20] / 0.0728) * (y[20] / 0.07) * ((y[26] / 20.0 + 0.05 * y[26] + 1.0) / 20.0)) / ((y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0) * (y[19] * (y[25] / 0.0652 + 1.0) / 0.00852 + (y[20] / 0.07) * (y[26] * (y[26] / 20.0 + 1.0) / 20.0 + 1.0) + 1.0))
        nzval[90] = 0.03
        nzval[91] = (-1716.2962962962963 * (y[24] + 0.19 * (y[27] / 0.5 + 1.0)) - 1760.92 * (y[24] - y[27] / 2.7)) / ((y[24] + 0.19 * (y[27] / 0.5 + 1.0)) * (y[24] + 0.19 * (y[27] / 0.5 + 1.0)))
        nzval[92] = (23.5 * y[28] * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) - 23.5 * (y[28] * y[27] - y[7] * y[29] / 1.05) * (y[28] + 48.8 * y[7] + 0.4177)) / (((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]))
        nzval[93] = (23.5 * y[30] * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) - 23.5 * (y[30] * y[27] - y[7] * y[5] / 1.2) * (y[30] + 0.215 * y[7] + 0.00184)) / (((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]))
        nzval[94] = (-243.33333333333331 * (y[24] + 0.78 * (y[28] / 2.2 + 1.0)) - 258.8181818181818 * (y[24] - y[28] / 3.0)) / ((y[24] + 0.78 * (y[28] / 2.2 + 1.0)) * (y[24] + 0.78 * (y[28] / 2.2 + 1.0)))
        nzval[95] = (23.5 * y[27] * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) - 23.5 * (y[28] * y[27] - y[7] * y[29] / 1.05) * (y[27] + 0.00774 * y[29] + 0.3055)) / (((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]))
        nzval[96] = (1.1 * y[2] * (y[2] + 0.03) * (y[28] + 0.57) - 1.1 * (y[28] * y[2] - y[31] / 100000.0) * (y[2] + 0.03)) / ((y[2] + 0.03) * (y[28] + 0.57) * (y[2] + 0.03) * (y[28] + 0.57))
        nzval[97] = (23.5 * -(y[7] / 1.05) * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) - 23.5 * (y[28] * y[27] - y[7] * y[29] / 1.05) * (0.00774 * y[28] + 0.41139 * y[7] + 0.00496)) / (((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]) * ((y[28] + 0.4177) * y[27] + (0.00774 * y[29] + 0.3055) * y[28] + (0.41139 * y[29] + 12.432) * y[7] + 0.00496 * y[29] + 48.8 * y[27] * y[7]))
        nzval[98] = (27.2 * y[7] * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) - 27.2 * (y[29] * y[7] - y[30] * y[5] / 1.05) * (y[7] + 2.524 * y[30] + 0.00823)) / (((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]))
        nzval[99] = (27.2 * -(y[5] / 1.05) * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) - 27.2 * (y[29] * y[7] - y[30] * y[5] / 1.05) * (0.8683 * y[5] + 2.524 * y[29] + 0.1733)) / (((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]) * ((y[7] + 0.00823) * y[29] + (0.4653 * y[5] + 0.04765) * y[7] + (0.8683 * y[5] + 0.1733) * y[30] + 0.006095 * y[5] + 2.524 * y[29] * y[30]))
        nzval[100] = (23.5 * y[27] * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) - 23.5 * (y[30] * y[27] - y[7] * y[5] / 1.2) * (y[27] + 0.122 * y[5] + 0.3055)) / (((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]) * ((y[30] + 0.00184) * y[27] + (0.122 * y[5] + 0.3055) * y[30] + (0.0287 * y[5] + 0.0548) * y[7] + 0.0003 * y[5] + 0.215 * y[27] * y[7]))
        nzval[101] = -(1.024832 * (y[5] * y[2] - y[6] * y[4] / 100000.0) * (y[5] + 0.1) * (y[2] + 0.068) * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^3 * (-(30.3030303030303 * (y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) * (y[5] / 0.1 + 1.0)) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0) * ((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[102] = -1.1000000000000001e-05 / ((y[2] + 0.03) * (y[28] + 0.57))
        nzval[103] = 10000000.0
        nzval[104] = -(1.024832 * (y[5] * y[2] - y[6] * y[4] / 100000.0) * (y[5] + 0.1) * (y[2] + 0.068) * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^3 * (100.0 * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[105] = -(570.0 * (y[16] * y[4] - y[17] * y[2] / 13790.0) * (y[16] + 0.225) * (y[4] + 0.474) * (22.418879056047196 * ((y[32] + y[2]) / 3.39 + 1.0)^3 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4))) / ((y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0) * (y[16] + 0.225) * (y[4] + 0.474) * (19.0 * ((y[32] + y[2]) / 3.39 + 1.0)^4 / ((y[16] / 0.225 + 1.0)^4 * (y[6] / 0.005 + 1.0)^4) + 1.0))
        nzval[106] = -(883570.6854175783 * (y[3] * y[20] - y[23] * y[19] / 2000.0)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[107] = -(56818181.81818182 * (y[23] * y[20] - y[24] * y[19] / 141.7)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[108] = 10000000.0 * -(y[33] / 0.072)
        nzval[109] = (10.972222222222223 * (y[1] / (y[1] + 0.1)) * (2.1012658227848102 * y[2] / 1.14) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) - 10.972222222222223 * (y[1] / (y[1] + 0.1)) * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) * (0.8771929824561404 * (y[2] / 1.44) + 0.970873786407767 * (y[3] / 0.0045 + 1.55) + (y[14] + y[34]) / 3.5432 + 0.970873786407767)) / (((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0))
        nzval[110] = -(1.024832 * (y[5] * y[2] - y[6] * y[4] / 100000.0) * (y[5] + 0.1) * (y[2] + 0.068) * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^3 * (2.272727272727273 * (y[32] / 0.01 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))) / ((y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0) * (y[5] + 0.1) * (y[2] + 0.068) * (0.001072 * ((y[32] / 0.01 + 1.0) * (y[33] / 0.44 + 1.0) / (((y[21] + y[31]) / 0.033 + 1.0) * (y[5] / 0.1 + 1.0)))^4 + 1.0))
        nzval[111] = 10000000.0 * -(y[32] / 0.072)
        nzval[112] = 10000000.0 * -(y[22] / 0.76)
        nzval[113] = 10000000.0 * -(y[21] / 16.64)
        nzval[114] = 10000000.0 * -(y[14] / 1.667)
        nzval[115] = -(10.972222222222223 * (y[1] / (y[1] + 0.1)) * (y[2] + 2.1012658227848102 * y[2] * y[33] / 1.14 - y[3] * y[4] / 3900.0) * (y[33] / 3.5432 + 0.37037037037037035)) / (((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0) * ((y[2] / 1.44) * (y[33] / 1.14 + 1.0) + y[33] / 1.03 + (y[3] / 0.0045 + 1.55) * (y[33] / 1.03 + 1.0) + (y[14] + y[34]) / 2.7 + y[33] * (y[14] + y[34]) / 3.5432 + 1.0))
        nzval[116] = (-0.76 * ((y[14] + y[34]) / 0.04 + 1.0) - 1900000.0 * (y[11] - (y[14] + y[34]) / 100000.0)) / (((y[14] + y[34]) / 0.04 + 1.0) * ((y[14] + y[34]) / 0.04 + 1.0))
        nzval[117] = (0.53 * (y[14] + y[34] + 0.2) - 0.53 * (y[14] + y[34] - y[13] / 100000.0)) / ((y[14] + y[34] + 0.2) * (y[14] + y[34] + 0.2))
        nzval[118] = -(289119.4597543758 * (y[3] * y[20] - y[23] * y[19] / 2000.0)) / ((y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0) * (y[20] * (y[3] / 0.0667 + 1.0) / 0.00367 + (y[32] + y[2]) / 0.749 + y[19] / 0.00312 + (y[14] + y[34]) / 2.289 + 1.0))
        nzval[119] = -(72916666.66666667 * (y[23] * y[20] - y[24] * y[19] / 141.7) * (y[20] / 0.018 + 1.0)) / (((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045) * ((y[20] / 0.018 + 1.0) * (y[23] / 0.01 + (y[14] + y[34]) / 0.12 + 1.0) + (y[32] + y[2]) / 0.154 + y[19] * (y[23] / 0.058 + 1.0) / 0.0045))
        nzval[120] = 10000000.0
        nzval[121] = 10000000.0
        nzval[122] = 10000000.0 * -(y[20] / 0.0002)
        nzval[123] = 10000000.0 * -(y[19] / 1e-05)
        nzval[124] = 10000000.0
        nzval[125] = 10000000.0
        nzval[126] = 10000000.0 * -(y[20] / 1e-05)
        nzval[127] = 10000000.0 * -(y[19] / 0.0002)
        nzval[128] = 10000000.0
    end
    return G
end

function load()
    S = SparseMatrixCSC{Float64, Int}(N_STATES, N_RXNS, copy(S_COLPTR), copy(S_ROWVAL), copy(S_NZVAL))
    G_template = SparseMatrixCSC{Float64, Int}(N_RXNS, N_STATES, copy(G_COLPTR), copy(G_ROWVAL), zeros(Float64, G_NNZ))
    flux_jac = InPlaceFluxJacobian(G_template, update_G!)
    return (
        id = ID,
        name = NAME,
        S = S,
        y0 = copy(Y0),
        groups = [copy(g) for g in GROUPS],
        dependencies = copy(DEPENDENCIES),
        pools = copy(POOLS),
        flux! = flux!,
        flux_jac = flux_jac,
        default_tspan = DEFAULT_TSPAN,
        species_names = copy(SPECIES_NAMES),
    )
end

end # module _Model_BIOMD0000000070

load_BIOMD0000000070() = _Model_BIOMD0000000070.load()
