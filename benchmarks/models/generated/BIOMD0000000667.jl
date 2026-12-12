# Auto-generated from SBML by benchmarks/download_and_codegen_sbml.py
# Model: BIOMD0000000667 (Hornberg2005 EGFR-MAPK Signaling)
# SBML SHA-256: a6facbabc925bd8d33f108cbcaf12cef8e3eb340bebb960e52d39ec0cceab9de

module _Model_BIOMD0000000667

using SparseArrays
using PersoODE: InPlaceFluxJacobian

const ID = "BIOMD0000000667"
const NAME = "Hornberg2005 EGFR-MAPK Signaling"
const DEFAULT_TSPAN = (0.0, 3600.0)
const SPECIES_NAMES = String["EGF", "EGFR", "EGF_EGFR", "_EGF_EGFR_2", "_EGF_EGFR__2", "EGFRi", "_EGF_EGFR__2_GAP_Grb2_Prot", "_EGF_EGFRi__2", "Proti", "EGF_EGFRi", "_EGF_EGFRi_2", "Prot", "EGFideg", "GAP", "_EGF_EGFR__2_GAP", "EGFi", "_EGF_EGFRi__2_GAP", "_EGF_EGFRi__2_GAP_Grb2", "_EGF_EGFRi__2_GAP_Grb2_Sos", "_EGF_EGFRi__2_GAP_Grb2_Sos_Ras_GDP", "_EGF_EGFRi__2_GAP_Grb2_Sos_Ras_GTP", "Grb2", "_EGF_EGFR__2_GAP_Grb2", "Sos", "_EGF_EGFR__2_GAP_Grb2_Sos", "Ras_GDP", "_EGF_EGFR__2_GAP_Grb2_Sos_Ras_GDP", "Ras_GTP", "_EGF_EGFR__2_GAP_Grb2_Sos_Ras_GTP", "Grb2_Sos", "Shc", "_EGF_EGFR__2_GAP_SHC", "_EGF_EGFR__2_GAP_SHC_0", "_EGF_EGFR__2_GAP_SHC__Grb2", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos_Ras_GDP", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos_Ras_GTP", "Shc__Grb2_Sos", "Shc__Grb2", "Shc_0", "Raf", "Raf_Ras_GTP", "Ras_GTP_", "Phosphatase1", "Raf_0", "Raf__phosphatase1", "MEK", "MEK_Raf", "MEK_P", "MEK_P_Raf", "MEK_PP", "MEK_PP_phosphatase2", "phosphatse2", "MEK_P_phosphatase2", "ERK", "ERK_MEK_PP", "ERK_P", "ERK_P_MEKPP", "ERK_PP", "phosphatase3", "ERK_PP_phosphatase3", "ERK_P_phosphatase3", "_EGF_EGFRi__2_GAP_SHC", "_EGF_EGFRi__2_GAP_SHC_0", "_EGF_EGFRi__2_GAP_SHC__Grb2", "_EGF_EGFRi__2_GAP_SHC__Grb2_Sos", "_EGF_EGFRi__2_GAP_SHC__Grb2_Sos_Ras_GDP", "_EGF_EGFRi__2_GAP_SHC__Grb2_Sos_Ras_GTP", "Ras_GTPi", "Raf_Ras_GTPi", "Ras_GTPi_0", "Rafi", "Rafi__phosphatase1", "MEK_Rafi", "MEKi_P", "MEK_P_Rafi", "MEKi_PP", "MEKi_PP_phosphatase2", "MEKi_P_phosphatase2", "ERKi_P", "ERKi_P_MEKi_PP", "ERKi_PP", "ERKi_PP_phosphatase3", "ERKi_P_phosphatase3", "EGFRidag", "_EGF_EGFRi___2deg", "_EGF_EGFR__2_GAP_Grb2_Sos_Prot", "_EGF_EGFR__2_GAP_Grb2_Sos_Ras_GDP_Prot", "_EGF_EGFR__2_GAP_Grb2_Sos_Ras_GTP_Prot", "_EGF_EGFR__2_GAP_Grb2_Sos_ERK_PP", "_EGF_EGFRi__2_GAP_Grb2_Sos_ERKi_PP", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos_ERK_PP", "_EGF_EGFRi__2_GAP_SHC__Grb2_Sos_ERKi_PP", "_EGF_EGFR__2_GAP_Grb2_Sos_deg", "_EGF_EGFRi__2_GAP_Grb2_Sos_deg", "Sos_ERK_PP", "Sos_ERKi_PP", "Sosi", "ERKi_MEKi_PP_0", "_EGF_EGFR__2_GAP_SHC__Grb2_Prot_0", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos_Prot_0", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos_Ras_GDP_Prot_0", "_EGF_EGFR__2_GAP_SHC__Grb2_Sos_Ras_GTP_Prot_0"]

const N_STATES = 103
const N_RXNS = 148

const S_COLPTR = Int[
    1, 3, 5, 7, 10, 13, 15, 17, 20, 22, 25, 27, 29, 30, 33, 35,
    38, 41, 44, 47, 50, 53, 56, 58, 61, 64, 67, 70, 73, 76, 79, 82,
    85, 88, 91, 94, 96, 99, 102, 105, 108, 111, 114, 117, 120, 123, 126, 129,
    132, 135, 138, 141, 144, 147, 150, 153, 156, 159, 162, 165, 167, 169, 171, 174,
    177, 180, 183, 186, 189, 192, 194, 197, 200, 203, 206, 209, 212, 215, 218, 221,
    224, 227, 230, 233, 236, 239, 242, 245, 248, 251, 254, 257, 260, 263, 266, 269,
    272, 275, 278, 281, 284, 287, 289, 291, 293, 295, 298, 301, 303, 306, 309, 311,
    314, 317, 319, 322, 325, 327, 330, 333, 335, 338, 341, 343, 346, 349, 352, 355,
    358, 361, 364, 367, 369, 371, 373, 375, 377, 379, 381, 383, 385, 387, 389, 392,
    395, 398, 401, 404, 407,
]
const S_ROWVAL = Int[
    2, 3, 3, 4, 4, 5, 7, 12, 23, 7, 9, 18, 2, 6, 5, 8,
    5, 14, 15, 18, 23, 6, 10, 16, 10, 11, 8, 11, 2, 8, 14, 17,
    9, 12, 15, 22, 23, 23, 24, 25, 25, 26, 27, 25, 27, 28, 25, 29,
    43, 25, 26, 29, 15, 31, 32, 32, 33, 22, 33, 34, 24, 34, 35, 26,
    35, 36, 28, 35, 36, 28, 41, 42, 42, 43, 45, 35, 37, 43, 26, 35,
    37, 15, 35, 38, 30, 38, 40, 15, 25, 30, 22, 24, 30, 31, 40, 15,
    33, 40, 22, 39, 40, 15, 34, 39, 24, 38, 39, 30, 33, 35, 44, 45,
    46, 41, 44, 46, 45, 47, 48, 45, 48, 49, 45, 49, 50, 45, 50, 51,
    51, 52, 53, 49, 52, 53, 49, 53, 54, 47, 53, 54, 51, 55, 56, 51,
    56, 57, 51, 57, 58, 51, 58, 59, 59, 60, 61, 57, 60, 61, 57, 60,
    62, 55, 60, 62, 6, 85, 13, 16, 8, 86, 17, 18, 22, 18, 19, 24,
    19, 20, 26, 19, 20, 69, 19, 21, 71, 19, 21, 26, 17, 31, 63, 63,
    64, 22, 64, 65, 24, 65, 66, 26, 66, 67, 66, 67, 69, 41, 69, 70,
    70, 71, 72, 66, 68, 71, 26, 66, 68, 17, 38, 66, 17, 19, 30, 17,
    40, 64, 17, 39, 65, 30, 64, 66, 44, 72, 73, 41, 44, 73, 47, 72,
    74, 72, 74, 75, 72, 75, 76, 72, 76, 77, 53, 77, 78, 53, 75, 78,
    53, 75, 79, 47, 53, 79, 55, 77, 99, 77, 80, 99, 77, 80, 81, 77,
    81, 82, 60, 82, 83, 60, 80, 83, 60, 80, 84, 55, 60, 84, 15, 17,
    32, 63, 33, 64, 19, 25, 12, 25, 87, 9, 19, 87, 20, 27, 12, 27,
    88, 9, 20, 88, 21, 29, 12, 29, 89, 9, 21, 89, 34, 65, 12, 34,
    100, 9, 65, 100, 35, 66, 12, 35, 101, 9, 66, 101, 36, 67, 12, 36,
    102, 9, 67, 102, 37, 68, 12, 37, 103, 9, 68, 103, 25, 59, 90, 19,
    82, 91, 35, 59, 92, 66, 82, 93, 24, 59, 96, 24, 82, 97, 17, 86,
    18, 86, 19, 86, 20, 86, 21, 86, 63, 86, 64, 86, 65, 86, 66, 86,
    67, 86, 68, 86, 59, 90, 94, 59, 92, 94, 59, 96, 98, 82, 91, 95,
    82, 93, 95, 82, 97, 98,
]
const S_NZVAL = Float64[
    -1.0, 1.0, -2.0, 1.0, -1.0, 1.0, 1.0, -1.0,
    -1.0, -1.0, 1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -2.0, 1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    1.0, -1.0, -1.0, -1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, -1.0, 1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, -1.0, -1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, -1.0, -1.0, 1.0,
    1.0, -1.0, -1.0, -1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, 1.0, 1.0, -1.0,
    -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, 1.0, 1.0, -1.0,
    -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
]

const Y0 = Float64[
    4.99999999999939e-08, 49999.9999999991, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 80999.9999999976, 0.0, 11999.9999999997, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 10999.9999999996, 0.0, 26299.9999999984,
    0.0, 71999.9999999998, 0.0, 0.0, 0.0, 40000.0, 100999.999999999, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    40000.0, 0.0, 0.0, 40000.0, 0.0, 0.0, 20999999.9999994, 0.0,
    0.0, 0.0, 0.0, 0.0, 40000.0, 0.0, 22099999.9999994, 0.0,
    0.0, 0.0, 0.0, 9999999.99999974, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.99999999999997, 0.999999999999972, 0.999999999999972, 0.999999999999972, 0.999999999999973,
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
    Int[39],
    Int[40],
    Int[41],
    Int[42],
    Int[43],
    Int[44],
    Int[45],
    Int[46],
    Int[47],
    Int[48],
    Int[49],
    Int[50],
    Int[51],
    Int[52],
    Int[53],
    Int[54],
    Int[55],
    Int[56],
    Int[57],
    Int[58],
    Int[59],
    Int[60],
    Int[61],
    Int[62],
    Int[63],
    Int[64],
    Int[65],
    Int[66],
    Int[67],
    Int[68],
    Int[69],
    Int[70],
    Int[71],
    Int[72],
    Int[73],
    Int[74],
    Int[75],
    Int[76],
    Int[77],
    Int[78],
    Int[79],
    Int[80],
    Int[81],
    Int[82],
    Int[83],
    Int[84],
    Int[85],
    Int[86],
    Int[87],
    Int[88],
    Int[89],
    Int[90],
    Int[91],
    Int[92],
    Int[93],
    Int[94],
    Int[95],
    Int[96],
    Int[97],
    Int[98],
    Int[99],
    Int[100],
    Int[101],
    Int[102],
    Int[103],
    Int[104],
    Int[105],
    Int[106],
    Int[107],
    Int[108],
    Int[109],
    Int[110],
    Int[111],
    Int[112],
    Int[113],
    Int[114],
    Int[115],
    Int[116],
    Int[117],
    Int[118],
    Int[119],
    Int[120],
    Int[121],
    Int[122],
    Int[123],
    Int[124],
    Int[125],
    Int[126],
    Int[127],
    Int[128],
    Int[129],
    Int[130],
    Int[131],
    Int[132],
    Int[133],
    Int[134],
    Int[135],
    Int[136],
    Int[137],
    Int[138],
    Int[139],
    Int[140],
    Int[141],
    Int[142],
    Int[143],
    Int[144],
    Int[145],
    Int[146],
    Int[147],
    Int[148],
]

const DEPENDENCIES = reshape(Bool[
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, true, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, true, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, true, false, false, true, false, false, true, false,
    false, true, false, false, true, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, true, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, true, false, true, false, false, true, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, true, true,
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, true, true, true, true, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, true, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    true, false, false, false, false, false, false, true, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, true, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, true, false, false, false, false, true, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, true, false, false, false, false, true, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, true, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, true, true, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, true, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, true, false, false, true, true, true, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, true, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, true,
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, true, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, true, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, true, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, true, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, true, false, false, false, false, false, false, false, false, false, true, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, true, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, true, false, false,
    true, true, true, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, true,
    false, true, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, true, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, true, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false,
], 148, 103)

const POOLS = reshape(Float64[
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.3882068247315724, -0.13179282274121165, -0.9288971345020364, -0.009962387609120283, 0.3859305790913306, 0.2574103278085981, 0.3025380434334491, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.38820682473157236, -0.13179282274121093, -0.9288971345020365, -0.009962387609119756, 0.38593057909133033, 0.25741032780859735, 0.3025380434334489, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.38820682473157214, -0.13179282274121118, -0.9288971345020357, -0.009962387609119801, 0.38593057909133, 0.2574103278085975, 0.3025380434334489, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.37663775534203425, 0.9999999999999973, -0.16044940960938095, 0.15986487961514478, -0.16415598267258774, -0.2476744762362234, -0.10578528732845896, 0.0,
    -0.37663775534203514, 1.0, -0.16044940960938106, 0.15986487961514498, -0.16415598267258794, -0.2476744762362237, -0.10578528732845997, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    1.0, -0.6240749716286578, -0.6238363982607522, 0.8401351203848546, -0.330951284517915, -0.4046980166442456, 0.9719626820332756, 0.0,
    -0.37663775534203386, 0.9999999999999983, -0.1604494096093806, 0.15986487961514578, -0.16415598267258796, -0.24767447623622477, -0.10578528732845949, 0.0,
    0.6233622446579645, 0.3759250283713413, -0.7842858078701322, 0.999999999999999, -0.49510726719050274, -0.6523724928804694, 0.8661773947048153, 0.0,
    -0.05051779516870235, -0.4225524957676442, -0.09137470586997558, -0.41469795720035624, -0.6685629935139609, 0.1968178458436689, 0.2600147367976307, 0.0,
    -0.42715555051073545, 0.5774475042323547, -0.2518241154793569, -0.25483307758521123, -0.832718976186549, -0.050856630392555446, 0.1542294494691713, 0.0,
    -0.050517795168701744, -0.42255249576764453, -0.0913747058699752, -0.4146979572003563, -0.668562993513961, 0.1968178458436695, 0.2600147367976314, 0.0,
    -0.42715555051073606, 0.577447504232354, -0.2518241154793561, -0.25483307758520973, -0.8327189761865492, -0.05085663039255524, 0.1542294494691712, 0.0,
    -0.05051779516870192, -0.42255249576764414, -0.09137470586997662, -0.4146979572003556, -0.6685629935139619, 0.19681784584366915, 0.2600147367976305, 0.0,
    0.04328146435600423, 0.29576037399097177, 0.7053364370352405, -0.6567262065025116, 0.3314370064860385, -0.15326064773034745, 1.0, 0.0,
    0.09379925952470602, 0.7183128697586165, 0.7967111429052162, -0.24202824930215538, 1.0, -0.35007849357401666, 0.739985263202368, 0.0,
    0.04328146435600401, 0.2957603739909722, 0.7053364370352415, -0.6567262065025112, 0.3314370064860391, -0.15326064773034728, 0.999999999999999, 0.0,
    0.4061222978869267, 0.45996887642736933, -0.20735079982224858, -0.045418964679758596, 0.17650208191672365, 0.5069060351260872, -0.1162855222506369, 0.0,
    0.3556045027182253, 0.03741638065972448, -0.2987255056922255, -0.46011692188011455, -0.4920609115972387, 0.7037238809697567, 0.1437292145469936, 0.0,
    0.40612229788692744, 0.45996887642736856, -0.20735079982224766, -0.04541896467975939, 0.17650208191672287, 0.5069060351260878, -0.11628552225063683, 0.0,
    0.3556045027182253, 0.037416380659724864, -0.29872550569222456, -0.46011692188011427, -0.4920609115972387, 0.7037238809697565, 0.1437292145469935, 0.0,
    0.40612229788692783, 0.4599688764273692, -0.20735079982224852, -0.045418964679758846, 0.17650208191672304, 0.506906035126088, -0.11628552225063728, 0.0,
    -0.6937134722714393, -0.384667561880267, 1.0, 0.7717185541647148, -0.27596159826567396, 0.49309396487391216, 0.43851340642767134, 0.0,
    -0.2875911743845119, 0.07530131454710152, 0.7926492001777516, 0.726299589484956, -0.09945951634895056, 1.0, 0.3222278841770343, 0.0,
    -0.28759117438451187, 0.07530131454710166, 0.792649200177752, 0.7262995894849553, -0.09945951634895041, 0.9999999999999997, 0.32222788417703424, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.37663775534203436, 0.9999999999999981, -0.16044940960938112, 0.15986487961514578, -0.16415598267258813, -0.2476744762362239, -0.10578528732845922, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.376637755342034, 0.9999999999999981, -0.16044940960938117, 0.15986487961514564, -0.16415598267258857, -0.2476744762362243, -0.10578528732845888, 0.0,
    0.6233622446579661, 0.3759250283713398, -0.7842858078701331, 1.0, -0.49510726719050296, -0.6523724928804693, 0.8661773947048154, 0.0,
    -0.4271555505107364, 0.5774475042323544, -0.2518241154793573, -0.25483307758521034, -0.8327189761865494, -0.05085663039255551, 0.15422944946917175, 0.0,
    -0.050517795168702626, -0.42255249576764387, -0.09137470586997577, -0.4146979572003554, -0.6685629935139605, 0.19681784584366896, 0.26001473679762993, 0.0,
    -0.4271555505107365, 0.5774475042323535, -0.2518241154793565, -0.2548330775852092, -0.832718976186549, -0.050856630392555086, 0.15422944946917086, 0.0,
    -0.05051779516870191, -0.42255249576764514, -0.0913747058699755, -0.4146979572003554, -0.6685629935139596, 0.19681784584366924, 0.26001473679763004, 0.0,
    0.04328146435600363, 0.29576037399097205, 0.7053364370352404, -0.6567262065025108, 0.3314370064860401, -0.15326064773034823, 0.9999999999999984, 0.0,
    0.04328146435600352, 0.2957603739909722, 0.7053364370352404, -0.6567262065025112, 0.3314370064860394, -0.15326064773034773, 0.9999999999999981, 0.0,
    0.4061222978869275, 0.45996887642736767, -0.2073507998222491, -0.045418964679758825, 0.1765020819167231, 0.5069060351260862, -0.1162855222506372, 0.0,
    0.3556045027182254, 0.0374163806597228, -0.2987255056922257, -0.46011692188011455, -0.492060911597237, 0.7037238809697557, 0.14372921454699308, 0.0,
    0.40612229788692755, 0.4599688764273685, -0.20735079982224947, -0.04541896467975863, 0.17650208191672276, 0.5069060351260862, -0.11628552225063687, 0.0,
    -0.2875911743845119, 0.07530131454710125, 0.7926492001777508, 0.7262995894849558, -0.09945951634895134, 0.9999999999999984, 0.32222788417703474, 0.0,
    -0.28759117438451265, 0.07530131454710144, 0.7926492001777506, 0.7262995894849562, -0.09945951634895138, 0.9999999999999984, 0.3222278841770345, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.3882068247315729, -0.13179282274121176, -0.9288971345020373, -0.009962387609119975, 0.38593057909133116, 0.2574103278085976, 0.3025380434334491, 0.0,
    -0.3882068247315722, -0.13179282274121093, -0.9288971345020368, -0.009962387609119336, 0.38593057909133016, 0.2574103278085976, 0.3025380434334486, 0.0,
    -0.38820682473157314, -0.13179282274121148, -0.9288971345020379, -0.009962387609120089, 0.3859305790913306, 0.25741032780859757, 0.3025380434334489, 0.0,
    0.4061222978869277, 0.45996887642736894, -0.20735079982224872, -0.04541896467975929, 0.17650208191672345, 0.506906035126088, -0.11628552225063732, 0.0,
    0.40612229788692755, 0.4599688764273667, -0.20735079982225024, -0.04541896467975827, 0.17650208191672304, 0.506906035126086, -0.11628552225063662, 0.0,
    0.40612229788692705, 0.4599688764273688, -0.20735079982224983, -0.04541896467975913, 0.17650208191672292, 0.5069060351260879, -0.11628552225063728, 0.0,
    0.40612229788692755, 0.45996887642736867, -0.20735079982224985, -0.04541896467975892, 0.17650208191672356, 0.5069060351260857, -0.11628552225063651, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.4061222978869269, 0.4599688764273692, -0.20735079982224824, -0.04541896467975861, 0.1765020819167224, 0.5069060351260876, -0.11628552225063755, 0.0,
    0.40612229788692733, 0.4599688764273683, -0.2073507998222493, -0.04541896467975794, 0.17650208191672298, 0.5069060351260863, -0.11628552225063699, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.35560450271822563, 0.03741638065972312, -0.29872550569222406, -0.4601169218801146, -0.49206091159723603, 0.7037238809697558, 0.14372921454699272, 0.0,
    -0.38820682473157214, -0.13179282274121099, -0.9288971345020367, -0.009962387609119815, 0.3859305790913306, 0.25741032780859696, 0.3025380434334491, 0.0,
    -0.38820682473157275, -0.1317928227412108, -0.9288971345020371, -0.009962387609119666, 0.38593057909133, 0.25741032780859746, 0.30253804343344953, 0.0,
    -0.38820682473157303, -0.13179282274121143, -0.9288971345020377, -0.009962387609120011, 0.3859305790913306, 0.2574103278085975, 0.3025380434334493, 0.0,
    -0.38820682473157253, -0.13179282274121085, -0.9288971345020376, -0.009962387609119635, 0.38593057909133, 0.2574103278085972, 0.30253804343344876, 0.0,
], 8, 103)

const G_COLPTR = Int[
    1, 2, 4, 6, 8, 11, 14, 16, 20, 21, 23, 25, 33, 33, 35, 43,
    45, 53, 56, 64, 67, 70, 76, 80, 88, 97, 105, 109, 112, 116, 122, 124,
    127, 132, 137, 147, 151, 155, 159, 163, 168, 170, 172, 175, 177, 181, 183, 185,
    187, 189, 191, 194, 196, 200, 202, 204, 206, 208, 210, 214, 218, 220, 222, 225,
    230, 234, 243, 246, 249, 252, 254, 257, 261, 263, 265, 267, 269, 272, 274, 276,
    278, 280, 284, 286, 288, 288, 288, 290, 292, 294, 296, 298, 300, 302, 302, 302,
    304, 306, 306, 308, 310, 312, 314, 316,
]
const G_ROWVAL = Int[
    1, 1, 6, 1, 2, 2, 3, 3, 7, 8, 6, 10, 60, 4, 5, 7,
    12, 14, 62, 15, 10, 11, 11, 12, 4, 106, 109, 112, 115, 118, 121, 124,
    8, 14, 8, 16, 22, 32, 34, 37, 39, 102, 10, 61, 14, 63, 69, 79,
    80, 81, 82, 132, 63, 64, 133, 64, 65, 66, 67, 68, 80, 127, 134, 65,
    66, 135, 67, 68, 136, 16, 24, 35, 38, 63, 71, 4, 9, 16, 17, 17,
    25, 35, 40, 64, 72, 130, 131, 17, 18, 19, 20, 21, 34, 105, 106, 126,
    18, 21, 26, 31, 65, 68, 73, 78, 18, 19, 108, 109, 19, 27, 28, 20,
    21, 111, 112, 33, 34, 35, 41, 80, 83, 22, 69, 22, 23, 103, 23, 24,
    37, 41, 104, 24, 25, 39, 114, 115, 25, 26, 27, 30, 31, 32, 41, 117,
    118, 128, 26, 27, 120, 121, 30, 31, 123, 124, 32, 33, 40, 79, 38, 39,
    40, 82, 33, 36, 37, 38, 81, 28, 75, 28, 29, 20, 29, 30, 42, 84,
    29, 42, 44, 46, 42, 43, 44, 86, 44, 45, 46, 50, 46, 47, 48, 52,
    54, 48, 49, 48, 50, 90, 92, 50, 51, 52, 94, 52, 53, 54, 58, 54,
    55, 56, 126, 128, 130, 56, 58, 98, 100, 56, 57, 58, 59, 69, 70, 137,
    70, 71, 81, 83, 138, 71, 72, 82, 139, 72, 73, 74, 77, 78, 79, 83,
    129, 140, 73, 74, 141, 77, 78, 142, 66, 74, 75, 75, 76, 67, 76, 77,
    76, 84, 86, 88, 84, 85, 86, 87, 88, 92, 88, 89, 90, 94, 96, 90,
    91, 92, 93, 96, 100, 96, 97, 98, 127, 129, 131, 98, 99, 100, 101, 106,
    107, 109, 110, 112, 113, 126, 143, 127, 146, 128, 144, 129, 147, 130, 145, 131,
    148, 94, 95, 115, 116, 118, 119, 121, 122, 124, 125,
]
const G_NNZ = 315

function flux!(v::AbstractVector, y::AbstractVector)
    @inbounds begin
        v[1] = 30000000.0 * y[1] * y[2] - 0.00384 * y[3]
        v[2] = 1.66e-05 * y[3]^2 - 0.1 * y[4]
        v[3] = y[4] - 0.01 * y[5]
        v[4] = 1.73e-07 * y[23] * y[12] - 0.00166 * y[7]
        v[5] = 0.0146 * y[7]
        v[6] = 0.0005 * y[2] - 0.005 * y[6]
        v[7] = 0.0005 * y[5] - 0.005 * y[8]
        v[8] = 1.66e-06 * y[5] * y[14] - 0.2 * y[15]
        v[9] = 0.0005 * y[23]
        v[10] = 0.0543 * y[6] * y[16] - 0.011 * y[10]
        v[11] = 1.66e-05 * y[10]^2 - 0.1 * y[11]
        v[12] = y[11] - 0.01 * y[8]
        v[13] = 2.17
        v[14] = 1.66e-06 * y[8] * y[14] - 0.2 * y[17]
        v[15] = 10000.0 * y[9]
        v[16] = 1.66e-05 * y[22] * y[15] - 0.275 * y[23]
        v[17] = 1.66e-05 * y[24] * y[23] - 0.06 * y[25]
        v[18] = 2.5e-05 * y[26] * y[25] - 1.3 * y[27]
        v[19] = 1.66e-07 * y[28] * y[25] - 0.5 * y[27]
        v[20] = 3.5e-06 * y[25] * y[43] - 0.4 * y[29]
        v[21] = 3.66e-07 * y[25] * y[26] - 0.023 * y[29]
        v[22] = 3.5e-05 * y[31] * y[15] - 0.1 * y[32]
        v[23] = 6.0 * y[32] - 0.06 * y[33]
        v[24] = 1.66e-05 * y[22] * y[33] - 0.55 * y[34]
        v[25] = 1.66e-05 * y[24] * y[34] - 0.0214 * y[35]
        v[26] = 2.5e-05 * y[26] * y[35] - 1.3 * y[36]
        v[27] = 1.66e-07 * y[35] * y[28] - 0.5 * y[36]
        v[28] = 1.66e-06 * y[28] * y[41] - 0.0053 * y[42]
        v[29] = 1.17e-06 * y[43] * y[45] - y[42]
        v[30] = 3.5e-06 * y[35] * y[43] - 0.4 * y[37]
        v[31] = 3.66e-07 * y[35] * y[26] - 0.023 * y[37]
        v[32] = 4e-07 * y[38] * y[15] - 0.1 * y[35]
        v[33] = 3.5e-05 * y[40] * y[30] - 0.2 * y[38]
        v[34] = 7.5e-06 * y[15] * y[30] - 0.03 * y[25]
        v[35] = 7.5e-06 * y[24] * y[22] - 0.0015 * y[30]
        v[36] = 0.005 * y[40]
        v[37] = 1.5e-06 * y[15] * y[40] - 0.3 * y[33]
        v[38] = 1.66e-05 * y[22] * y[40] - 0.55 * y[39]
        v[39] = 1.5e-06 * y[15] * y[39] - 0.3 * y[34]
        v[40] = 5e-05 * y[24] * y[39] - 0.064 * y[38]
        v[41] = 5e-05 * y[30] * y[33] - 0.0429 * y[35]
        v[42] = 0.000118 * y[44] * y[45] - 0.2 * y[46]
        v[43] = y[46]
        v[44] = 1.95e-05 * y[47] * y[45] - 0.033 * y[48]
        v[45] = 3.5 * y[48]
        v[46] = 1.95e-05 * y[49] * y[45] - 0.033 * y[50]
        v[47] = 2.9 * y[50]
        v[48] = 2.38e-05 * y[51] * y[53] - 0.8 * y[52]
        v[49] = 0.0568 * y[52]
        v[50] = 4.5e-07 * y[53] * y[49] - 0.5 * y[54]
        v[51] = 0.0568 * y[54]
        v[52] = 8.91e-05 * y[55] * y[51] - 0.0183 * y[56]
        v[53] = 16.0 * y[56]
        v[54] = 8.91e-05 * y[51] * y[57] - 0.0183 * y[58]
        v[55] = 5.7 * y[58]
        v[56] = 2.35e-05 * y[59] * y[60] - 0.6 * y[61]
        v[57] = 0.246 * y[61]
        v[58] = 8.33e-06 * y[60] * y[57] - 0.5 * y[62]
        v[59] = 0.246 * y[62]
        v[60] = 0.0055 * y[6]
        v[61] = 0.00067 * y[16]
        v[62] = 0.0055 * y[8]
        v[63] = 1.66e-05 * y[17] * y[22] - 0.275 * y[18]
        v[64] = 1.66e-05 * y[24] * y[18] - 0.06 * y[19]
        v[65] = 2.5e-05 * y[26] * y[19] - 1.3 * y[20]
        v[66] = 1.66e-07 * y[69] * y[19] - 0.5 * y[20]
        v[67] = 3.5e-06 * y[71] * y[19] - 0.4 * y[21]
        v[68] = 3.66e-07 * y[19] * y[26] - 0.023 * y[21]
        v[69] = 3.5e-05 * y[31] * y[17] - 0.1 * y[63]
        v[70] = 6.0 * y[63] - 0.06 * y[64]
        v[71] = 1.66e-05 * y[22] * y[64] - 0.55 * y[65]
        v[72] = 1.66e-05 * y[24] * y[65] - 0.0214 * y[66]
        v[73] = 2.5e-05 * y[26] * y[66] - 1.3 * y[67]
        v[74] = 1.66e-07 * y[66] * y[69] - 0.5 * y[67]
        v[75] = 1.66e-06 * y[69] * y[41] - 0.0053 * y[70]
        v[76] = 1.17e-06 * y[71] * y[72] - y[70]
        v[77] = 3.5e-06 * y[71] * y[66] - 0.4 * y[68]
        v[78] = 3.66e-07 * y[66] * y[26] - 0.023 * y[68]
        v[79] = 4e-07 * y[17] * y[38] - 0.1 * y[66]
        v[80] = 7.5e-06 * y[17] * y[30] - 0.03 * y[19]
        v[81] = 1.5e-06 * y[17] * y[40] - 0.3 * y[64]
        v[82] = 1.5e-06 * y[17] * y[39] - 0.3 * y[65]
        v[83] = 5e-05 * y[30] * y[64] - 0.0429 * y[66]
        v[84] = 0.000118 * y[44] * y[72] - 0.2 * y[73]
        v[85] = y[73]
        v[86] = 1.95e-05 * y[47] * y[72] - 0.033 * y[74]
        v[87] = 3.5 * y[74]
        v[88] = 1.95e-05 * y[72] * y[75] - 0.033 * y[76]
        v[89] = 2.9 * y[76]
        v[90] = 2.38e-05 * y[77] * y[53] - 0.8 * y[78]
        v[91] = 0.0568 * y[78]
        v[92] = 4.5e-07 * y[53] * y[75] - 0.5 * y[79]
        v[93] = 0.0568 * y[79]
        v[94] = 8.91e-05 * y[55] * y[77] - 0.0183 * y[99]
        v[95] = 16.0 * y[99]
        v[96] = 8.91e-05 * y[77] * y[80] - 0.0183 * y[81]
        v[97] = 5.7 * y[81]
        v[98] = 2.35e-05 * y[82] * y[60] - 0.6 * y[83]
        v[99] = 0.246 * y[83]
        v[100] = 8.33e-06 * y[60] * y[80] - 0.5 * y[84]
        v[101] = 0.246 * y[84]
        v[102] = 0.0005 * y[15]
        v[103] = 0.0005 * y[32]
        v[104] = 0.0005 * y[33]
        v[105] = 0.0005 * y[25]
        v[106] = 1.73e-07 * y[25] * y[12] - 0.00166 * y[87]
        v[107] = 0.0146 * y[87]
        v[108] = 0.0005 * y[27]
        v[109] = 1.73e-07 * y[27] * y[12] - 0.00166 * y[88]
        v[110] = 0.0146 * y[88]
        v[111] = 0.0005 * y[29]
        v[112] = 1.73e-07 * y[29] * y[12] - 0.00166 * y[89]
        v[113] = 0.0146 * y[89]
        v[114] = 0.0005 * y[34]
        v[115] = 1.73e-07 * y[34] * y[12] - 0.00166 * y[100]
        v[116] = 0.0146 * y[100]
        v[117] = 0.0005 * y[35]
        v[118] = 1.73e-07 * y[35] * y[12] - 0.00166 * y[101]
        v[119] = 0.0146 * y[101]
        v[120] = 0.0005 * y[36]
        v[121] = 1.73e-07 * y[36] * y[12] - 0.00166 * y[102]
        v[122] = 0.0146 * y[102]
        v[123] = 0.0005 * y[37]
        v[124] = 1.73e-07 * y[37] * y[12] - 0.00166 * y[103]
        v[125] = 0.0146 * y[103]
        v[126] = 1.66e-07 * y[59] * y[25] - 2.0 * y[90]
        v[127] = 1.66e-07 * y[82] * y[19] - 2.0 * y[91]
        v[128] = 1.66e-07 * y[59] * y[35] - 2.0 * y[92]
        v[129] = 1.66e-07 * y[82] * y[66] - 2.0 * y[93]
        v[130] = 1.66e-07 * y[59] * y[24] - 2.0 * y[96]
        v[131] = 1.66e-07 * y[82] * y[24] - 2.0 * y[97]
        v[132] = 0.0055 * y[17]
        v[133] = 0.0055 * y[18]
        v[134] = 0.0055 * y[19]
        v[135] = 0.0055 * y[20]
        v[136] = 0.0055 * y[21]
        v[137] = 0.0055 * y[63]
        v[138] = 0.0055 * y[64]
        v[139] = 0.0055 * y[65]
        v[140] = 0.0055 * y[66]
        v[141] = 0.0055 * y[67]
        v[142] = 0.0055 * y[68]
        v[143] = -(0.0001 * y[90])
        v[144] = -(0.0001 * y[92])
        v[145] = -(0.0001 * y[96])
        v[146] = -(0.0001 * y[91])
        v[147] = -(0.0001 * y[93])
        v[148] = -(0.0001 * y[97])
    end
    return v
end

function update_G!(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nzval = G.nzval
    @inbounds begin
        nzval[1] = 30000000.0 * y[2]
        nzval[2] = 30000000.0 * y[1]
        nzval[3] = 0.0005
        nzval[4] = -0.00384
        nzval[5] = 3.32e-05 * y[3]
        nzval[6] = -0.1
        nzval[7] = 1.0
        nzval[8] = -0.01
        nzval[9] = 0.0005
        nzval[10] = 1.66e-06 * y[14]
        nzval[11] = -0.005
        nzval[12] = 0.0543 * y[16]
        nzval[13] = 0.0055
        nzval[14] = -0.00166
        nzval[15] = 0.0146
        nzval[16] = -0.005
        nzval[17] = -0.01
        nzval[18] = 1.66e-06 * y[14]
        nzval[19] = 0.0055
        nzval[20] = 10000.0
        nzval[21] = -0.011
        nzval[22] = 3.32e-05 * y[10]
        nzval[23] = -0.1
        nzval[24] = 1.0
        nzval[25] = 1.73e-07 * y[23]
        nzval[26] = 1.73e-07 * y[25]
        nzval[27] = 1.73e-07 * y[27]
        nzval[28] = 1.73e-07 * y[29]
        nzval[29] = 1.73e-07 * y[34]
        nzval[30] = 1.73e-07 * y[35]
        nzval[31] = 1.73e-07 * y[36]
        nzval[32] = 1.73e-07 * y[37]
        nzval[33] = 1.66e-06 * y[5]
        nzval[34] = 1.66e-06 * y[8]
        nzval[35] = -0.2
        nzval[36] = 1.66e-05 * y[22]
        nzval[37] = 3.5e-05 * y[31]
        nzval[38] = 4e-07 * y[38]
        nzval[39] = 7.5e-06 * y[30]
        nzval[40] = 1.5e-06 * y[40]
        nzval[41] = 1.5e-06 * y[39]
        nzval[42] = 0.0005
        nzval[43] = 0.0543 * y[6]
        nzval[44] = 0.00067
        nzval[45] = -0.2
        nzval[46] = 1.66e-05 * y[22]
        nzval[47] = 3.5e-05 * y[31]
        nzval[48] = 4e-07 * y[38]
        nzval[49] = 7.5e-06 * y[30]
        nzval[50] = 1.5e-06 * y[40]
        nzval[51] = 1.5e-06 * y[39]
        nzval[52] = 0.0055
        nzval[53] = -0.275
        nzval[54] = 1.66e-05 * y[24]
        nzval[55] = 0.0055
        nzval[56] = -0.06
        nzval[57] = 2.5e-05 * y[26]
        nzval[58] = 1.66e-07 * y[69]
        nzval[59] = 3.5e-06 * y[71]
        nzval[60] = 3.66e-07 * y[26]
        nzval[61] = -0.03
        nzval[62] = 1.66e-07 * y[82]
        nzval[63] = 0.0055
        nzval[64] = -1.3
        nzval[65] = -0.5
        nzval[66] = 0.0055
        nzval[67] = -0.4
        nzval[68] = -0.023
        nzval[69] = 0.0055
        nzval[70] = 1.66e-05 * y[15]
        nzval[71] = 1.66e-05 * y[33]
        nzval[72] = 7.5e-06 * y[24]
        nzval[73] = 1.66e-05 * y[40]
        nzval[74] = 1.66e-05 * y[17]
        nzval[75] = 1.66e-05 * y[64]
        nzval[76] = 1.73e-07 * y[12]
        nzval[77] = 0.0005
        nzval[78] = -0.275
        nzval[79] = 1.66e-05 * y[24]
        nzval[80] = 1.66e-05 * y[23]
        nzval[81] = 1.66e-05 * y[34]
        nzval[82] = 7.5e-06 * y[22]
        nzval[83] = 5e-05 * y[39]
        nzval[84] = 1.66e-05 * y[18]
        nzval[85] = 1.66e-05 * y[65]
        nzval[86] = 1.66e-07 * y[59]
        nzval[87] = 1.66e-07 * y[82]
        nzval[88] = -0.06
        nzval[89] = 2.5e-05 * y[26]
        nzval[90] = 1.66e-07 * y[28]
        nzval[91] = 3.5e-06 * y[43]
        nzval[92] = 3.66e-07 * y[26]
        nzval[93] = -0.03
        nzval[94] = 0.0005
        nzval[95] = 1.73e-07 * y[12]
        nzval[96] = 1.66e-07 * y[59]
        nzval[97] = 2.5e-05 * y[25]
        nzval[98] = 3.66e-07 * y[25]
        nzval[99] = 2.5e-05 * y[35]
        nzval[100] = 3.66e-07 * y[35]
        nzval[101] = 2.5e-05 * y[19]
        nzval[102] = 3.66e-07 * y[19]
        nzval[103] = 2.5e-05 * y[66]
        nzval[104] = 3.66e-07 * y[66]
        nzval[105] = -1.3
        nzval[106] = -0.5
        nzval[107] = 0.0005
        nzval[108] = 1.73e-07 * y[12]
        nzval[109] = 1.66e-07 * y[25]
        nzval[110] = 1.66e-07 * y[35]
        nzval[111] = 1.66e-06 * y[41]
        nzval[112] = -0.4
        nzval[113] = -0.023
        nzval[114] = 0.0005
        nzval[115] = 1.73e-07 * y[12]
        nzval[116] = 3.5e-05 * y[40]
        nzval[117] = 7.5e-06 * y[15]
        nzval[118] = -0.0015
        nzval[119] = 5e-05 * y[33]
        nzval[120] = 7.5e-06 * y[17]
        nzval[121] = 5e-05 * y[64]
        nzval[122] = 3.5e-05 * y[15]
        nzval[123] = 3.5e-05 * y[17]
        nzval[124] = -0.1
        nzval[125] = 6.0
        nzval[126] = 0.0005
        nzval[127] = -0.06
        nzval[128] = 1.66e-05 * y[22]
        nzval[129] = -0.3
        nzval[130] = 5e-05 * y[30]
        nzval[131] = 0.0005
        nzval[132] = -0.55
        nzval[133] = 1.66e-05 * y[24]
        nzval[134] = -0.3
        nzval[135] = 0.0005
        nzval[136] = 1.73e-07 * y[12]
        nzval[137] = -0.0214
        nzval[138] = 2.5e-05 * y[26]
        nzval[139] = 1.66e-07 * y[28]
        nzval[140] = 3.5e-06 * y[43]
        nzval[141] = 3.66e-07 * y[26]
        nzval[142] = -0.1
        nzval[143] = -0.0429
        nzval[144] = 0.0005
        nzval[145] = 1.73e-07 * y[12]
        nzval[146] = 1.66e-07 * y[59]
        nzval[147] = -1.3
        nzval[148] = -0.5
        nzval[149] = 0.0005
        nzval[150] = 1.73e-07 * y[12]
        nzval[151] = -0.4
        nzval[152] = -0.023
        nzval[153] = 0.0005
        nzval[154] = 1.73e-07 * y[12]
        nzval[155] = 4e-07 * y[15]
        nzval[156] = -0.2
        nzval[157] = -0.064
        nzval[158] = 4e-07 * y[17]
        nzval[159] = -0.55
        nzval[160] = 1.5e-06 * y[15]
        nzval[161] = 5e-05 * y[24]
        nzval[162] = 1.5e-06 * y[17]
        nzval[163] = 3.5e-05 * y[30]
        nzval[164] = 0.005
        nzval[165] = 1.5e-06 * y[15]
        nzval[166] = 1.66e-05 * y[22]
        nzval[167] = 1.5e-06 * y[17]
        nzval[168] = 1.66e-06 * y[28]
        nzval[169] = 1.66e-06 * y[69]
        nzval[170] = -0.0053
        nzval[171] = -1.0
        nzval[172] = 3.5e-06 * y[25]
        nzval[173] = 1.17e-06 * y[45]
        nzval[174] = 3.5e-06 * y[35]
        nzval[175] = 0.000118 * y[45]
        nzval[176] = 0.000118 * y[72]
        nzval[177] = 1.17e-06 * y[43]
        nzval[178] = 0.000118 * y[44]
        nzval[179] = 1.95e-05 * y[47]
        nzval[180] = 1.95e-05 * y[49]
        nzval[181] = -0.2
        nzval[182] = 1.0
        nzval[183] = 1.95e-05 * y[45]
        nzval[184] = 1.95e-05 * y[72]
        nzval[185] = -0.033
        nzval[186] = 3.5
        nzval[187] = 1.95e-05 * y[45]
        nzval[188] = 4.5e-07 * y[53]
        nzval[189] = -0.033
        nzval[190] = 2.9
        nzval[191] = 2.38e-05 * y[53]
        nzval[192] = 8.91e-05 * y[55]
        nzval[193] = 8.91e-05 * y[57]
        nzval[194] = -0.8
        nzval[195] = 0.0568
        nzval[196] = 2.38e-05 * y[51]
        nzval[197] = 4.5e-07 * y[49]
        nzval[198] = 2.38e-05 * y[77]
        nzval[199] = 4.5e-07 * y[75]
        nzval[200] = -0.5
        nzval[201] = 0.0568
        nzval[202] = 8.91e-05 * y[51]
        nzval[203] = 8.91e-05 * y[77]
        nzval[204] = -0.0183
        nzval[205] = 16.0
        nzval[206] = 8.91e-05 * y[51]
        nzval[207] = 8.33e-06 * y[60]
        nzval[208] = -0.0183
        nzval[209] = 5.7
        nzval[210] = 2.35e-05 * y[60]
        nzval[211] = 1.66e-07 * y[25]
        nzval[212] = 1.66e-07 * y[35]
        nzval[213] = 1.66e-07 * y[24]
        nzval[214] = 2.35e-05 * y[59]
        nzval[215] = 8.33e-06 * y[57]
        nzval[216] = 2.35e-05 * y[82]
        nzval[217] = 8.33e-06 * y[80]
        nzval[218] = -0.6
        nzval[219] = 0.246
        nzval[220] = -0.5
        nzval[221] = 0.246
        nzval[222] = -0.1
        nzval[223] = 6.0
        nzval[224] = 0.0055
        nzval[225] = -0.06
        nzval[226] = 1.66e-05 * y[22]
        nzval[227] = -0.3
        nzval[228] = 5e-05 * y[30]
        nzval[229] = 0.0055
        nzval[230] = -0.55
        nzval[231] = 1.66e-05 * y[24]
        nzval[232] = -0.3
        nzval[233] = 0.0055
        nzval[234] = -0.0214
        nzval[235] = 2.5e-05 * y[26]
        nzval[236] = 1.66e-07 * y[69]
        nzval[237] = 3.5e-06 * y[71]
        nzval[238] = 3.66e-07 * y[26]
        nzval[239] = -0.1
        nzval[240] = -0.0429
        nzval[241] = 1.66e-07 * y[82]
        nzval[242] = 0.0055
        nzval[243] = -1.3
        nzval[244] = -0.5
        nzval[245] = 0.0055
        nzval[246] = -0.4
        nzval[247] = -0.023
        nzval[248] = 0.0055
        nzval[249] = 1.66e-07 * y[19]
        nzval[250] = 1.66e-07 * y[66]
        nzval[251] = 1.66e-06 * y[41]
        nzval[252] = -0.0053
        nzval[253] = -1.0
        nzval[254] = 3.5e-06 * y[19]
        nzval[255] = 1.17e-06 * y[72]
        nzval[256] = 3.5e-06 * y[66]
        nzval[257] = 1.17e-06 * y[71]
        nzval[258] = 0.000118 * y[44]
        nzval[259] = 1.95e-05 * y[47]
        nzval[260] = 1.95e-05 * y[75]
        nzval[261] = -0.2
        nzval[262] = 1.0
        nzval[263] = -0.033
        nzval[264] = 3.5
        nzval[265] = 1.95e-05 * y[72]
        nzval[266] = 4.5e-07 * y[53]
        nzval[267] = -0.033
        nzval[268] = 2.9
        nzval[269] = 2.38e-05 * y[53]
        nzval[270] = 8.91e-05 * y[55]
        nzval[271] = 8.91e-05 * y[80]
        nzval[272] = -0.8
        nzval[273] = 0.0568
        nzval[274] = -0.5
        nzval[275] = 0.0568
        nzval[276] = 8.91e-05 * y[77]
        nzval[277] = 8.33e-06 * y[60]
        nzval[278] = -0.0183
        nzval[279] = 5.7
        nzval[280] = 2.35e-05 * y[60]
        nzval[281] = 1.66e-07 * y[19]
        nzval[282] = 1.66e-07 * y[66]
        nzval[283] = 1.66e-07 * y[24]
        nzval[284] = -0.6
        nzval[285] = 0.246
        nzval[286] = -0.5
        nzval[287] = 0.246
        nzval[288] = -0.00166
        nzval[289] = 0.0146
        nzval[290] = -0.00166
        nzval[291] = 0.0146
        nzval[292] = -0.00166
        nzval[293] = 0.0146
        nzval[294] = -2.0
        nzval[295] = -0.0001
        nzval[296] = -2.0
        nzval[297] = -0.0001
        nzval[298] = -2.0
        nzval[299] = -0.0001
        nzval[300] = -2.0
        nzval[301] = -0.0001
        nzval[302] = -2.0
        nzval[303] = -0.0001
        nzval[304] = -2.0
        nzval[305] = -0.0001
        nzval[306] = -0.0183
        nzval[307] = 16.0
        nzval[308] = -0.00166
        nzval[309] = 0.0146
        nzval[310] = -0.00166
        nzval[311] = 0.0146
        nzval[312] = -0.00166
        nzval[313] = 0.0146
        nzval[314] = -0.00166
        nzval[315] = 0.0146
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

end # module _Model_BIOMD0000000667

load_BIOMD0000000667() = _Model_BIOMD0000000667.load()
