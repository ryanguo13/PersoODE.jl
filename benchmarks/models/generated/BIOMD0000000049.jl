# Auto-generated from SBML by benchmarks/download_and_codegen_sbml.py
# Model: BIOMD0000000049 (Sasagawa2005 EGF/NGF-MAPK Signaling)
# SBML SHA-256: 746aaefe22c346f7853387e7768b1ea1dca2077c00e5aece7f7f3a9b5551e92e

module _Model_BIOMD0000000049

using SparseArrays
using PersoODE: InPlaceFluxJacobian

const ID = "BIOMD0000000049"
const NAME = "Sasagawa2005 EGF/NGF-MAPK Signaling"
const DEFAULT_TSPAN = (0.0, 1800.0)
const SPECIES_NAMES = String["EGFR", "L_EGFR", "L_EGFR_dimer", "SOS", "L_dpEGFR", "pSOS", "SOS_Grb2", "Grb2", "Dok", "pDok", "Crk", "FRS2", "Shc", "pSOS_Grb2", "Rap1_GDP", "MEK", "MKP3", "pShc_dpEGFR", "dpEGFR_c_Cbl", "B_Raf_Rap1_GTP", "pShc_dpEGFR_c_Cbl", "pFRS2_dpEGFR_c_Cbl", "Shc_dpEGFR", "c_Cbl", "RasGAP", "c_Raf", "B_Raf", "ERK", "PP2A", "Ras_GDP", "Rap1GAP", "C3G", "NGFR", "pShc", "pFRS2_dpEGFR", "pTrkA_endo", "MEK_ERK", "pMEK_ERK", "FRS2_dpEGFR_c_Cbl_ubiq", "Crk_C3G_pFRS2_dpEGFR_c_Cbl", "pShc_dpEGFR_c_Cbl_ubiq", "Crk_C3G_pFRS2_dpEGFR", "Grb2_SOS_pShc_dpEGFR_c_Cbl_ubiq", "Grb2_SOS_pShc_dpEGFR_c_Cbl", "Shc_dpEGFR_c_Cbl_ubiq", "dpEGFR_c_Cbl_ubiq", "proteosome", "Grb2_SOS_pShc", "Shc_dpEGFR_c_Cbl", "Grb2_SOS_pShc_dpEGFR", "pFRS2", "FRS2_dpEGFR", "pDok_RasGAP", "pMEK", "FRS2_dpEGFR_c_Cbl", "pFRS2_dpEGFR_c_Cbl_ubiq", "Ras_GTP", "Crk_C3G_pFRS2_dpEGFR_c_Cbl_ubiq", "c_Raf_Ras_GTP", "B_Raf_Ras_GTP", "ppMEK", "ppERK", "pTrkA", "Crk_C3G", "Rap1_GTP", "L_NGFR", "ppMEK_ERK", "dppERK", "Shc_pTrkA", "Shc_pTrkA_endo", "pShc_pTrkA", "pFRS2_pTrkA", "FRS2_pTrkA", "pShc_pTrkA_endo", "FRS2_pTrkA_endo", "pFRS2_pTrkA_endo", "Crk_C3G_pFRS2_pTrkA_endo", "Grb2_SOS_pShc_pTrkA", "Crk_C3G_pFRS2_pTrkA", "Grb2_SOS_pShc_pTrkA_endo", "c_Raf_Ras_GTP_MEK", "c_Raf_Ras_GTP_pMEK", "c_Raf_Ras_GTP_MEK_ERK", "c_Raf_Ras_GTP_pMEK_ERK", "B_Raf_Ras_GTP_MEK", "B_Raf_Ras_GTP_pMEK", "B_Raf_Ras_GTP_MEK_ERK", "B_Raf_Ras_GTP_pMEK_ERK", "B_Raf_Rap1_GTP_MEK", "B_Raf_Rap1_GTP_pMEK", "B_Raf_Rap1_GTP_MEK_ERK", "B_Raf_Rap1_GTP_pMEK_ERK", "ppERK_MKP3", "dppERK_MKP3"]

const N_STATES = 94
const N_RXNS = 150

const S_COLPTR = Int[
    1, 2, 4, 6, 9, 12, 14, 17, 20, 22, 25, 27, 29, 32, 34, 36,
    39, 42, 44, 48, 50, 54, 56, 59, 62, 65, 68, 71, 73, 77, 80, 82,
    84, 86, 89, 92, 95, 97, 100, 103, 106, 108, 110, 112, 115, 117, 121, 125,
    128, 130, 132, 135, 138, 141, 143, 145, 147, 149, 151, 153, 155, 157, 159, 161,
    163, 165, 166, 167, 170, 173, 176, 179, 182, 185, 187, 189, 191, 194, 197, 199,
    201, 203, 205, 207, 209, 211, 213, 216, 219, 221, 223, 225, 227, 229, 231, 234,
    237, 240, 243, 246, 249, 251, 253, 255, 256, 259, 262, 265, 268, 271, 274, 276,
    278, 280, 283, 286, 289, 292, 295, 298, 301, 304, 307, 310, 313, 316, 319, 322,
    325, 328, 331, 334, 337, 340, 343, 346, 349, 352, 355, 358, 361, 364, 367, 370,
    373, 376, 380, 383, 386, 389, 393,
]
const S_ROWVAL = Int[
    1, 1, 2, 2, 3, 4, 7, 8, 6, 8, 14, 3, 5, 5, 19, 24,
    5, 18, 34, 9, 10, 18, 21, 24, 4, 6, 7, 14, 5, 13, 23, 18,
    23, 19, 46, 24, 46, 47, 23, 24, 49, 45, 49, 13, 24, 45, 47, 21,
    41, 24, 34, 41, 47, 21, 49, 7, 34, 48, 5, 48, 50, 7, 18, 50,
    24, 44, 50, 19, 44, 48, 43, 44, 24, 43, 47, 48, 7, 13, 48, 9,
    10, 13, 34, 12, 51, 11, 32, 64, 5, 12, 52, 5, 35, 51, 35, 52,
    35, 42, 64, 24, 52, 55, 22, 24, 35, 22, 56, 39, 55, 22, 55, 22,
    40, 64, 40, 58, 12, 24, 39, 47, 24, 47, 51, 56, 10, 25, 53, 7,
    14, 4, 6, 26, 57, 59, 20, 27, 65, 27, 57, 60, 54, 61, 16, 54,
    38, 67, 37, 38, 62, 68, 30, 57, 15, 65, 15, 65, 30, 57, 33, 66,
    63, 66, 36, 63, 36, 63, 13, 63, 69, 34, 63, 71, 12, 63, 73, 51,
    63, 72, 13, 36, 70, 34, 36, 74, 70, 74, 69, 71, 72, 73, 12, 36,
    75, 36, 51, 76, 75, 76, 12, 73, 51, 72, 13, 69, 34, 71, 12, 75,
    13, 70, 34, 74, 7, 74, 80, 7, 71, 78, 78, 80, 77, 79, 72, 76,
    73, 75, 71, 74, 69, 70, 64, 72, 79, 64, 76, 77, 48, 63, 78, 36,
    48, 80, 51, 64, 79, 51, 64, 77, 48, 78, 48, 80, 51, 76, 33, 13,
    19, 49, 19, 21, 34, 7, 21, 44, 24, 40, 42, 12, 19, 55, 19, 22,
    51, 30, 57, 15, 65, 9, 10, 14, 34, 48, 16, 28, 37, 28, 38, 54,
    28, 61, 67, 61, 62, 67, 26, 30, 59, 27, 30, 60, 15, 20, 27, 16,
    59, 81, 54, 59, 82, 37, 59, 83, 38, 59, 84, 16, 60, 85, 54, 60,
    86, 37, 60, 87, 38, 60, 88, 16, 20, 89, 20, 54, 90, 20, 37, 91,
    20, 38, 92, 54, 59, 81, 59, 61, 82, 38, 59, 83, 59, 67, 84, 54,
    60, 85, 60, 61, 86, 38, 60, 87, 60, 67, 88, 20, 54, 89, 20, 61,
    90, 20, 38, 91, 20, 67, 92, 24, 51, 58, 64, 17, 68, 94, 17, 62,
    93, 17, 28, 93, 17, 28, 62, 94,
]
const S_NZVAL = Float64[
    1.0, -1.0, 1.0, -2.0, 1.0, -1.0, 1.0, -1.0,
    -1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, -1.0, -1.0, 1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, -1.0, 1.0, 1.0, -1.0, 1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, 1.0, 1.0, -1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, 1.0, 1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, -1.0, 1.0, -1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, -1.0, 1.0, 1.0, -1.0,
    -1.0, -1.0, 1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, 1.0,
    1.0, 1.0, 1.0, -1.0, -1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0,
    -1.0, -1.0, -1.0, 1.0, 1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, -2.0, 1.0, 1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
    1.0, -1.0, 1.0, -1.0, -1.0, -1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, 1.0, -1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, 1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, 1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, 1.0, 1.0, -1.0, 1.0, 1.0, -1.0,
    1.0, -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, -1.0, -1.0, 1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0, 1.0,
    1.0, -1.0, -1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, 1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, 1.0, -1.0, 1.0, 1.0, -1.0, 1.0,
    1.0, -1.0, 1.0, 1.0, -1.0, 1.0, 1.0, -1.0,
    1.0, 1.0, -1.0, 1.0, 1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, 1.0, -1.0, 1.0, 1.0, -1.0, 1.0,
    1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, 1.0, 1.0, -1.0, 1.0, 1.0, 1.0, -1.0,
]

const Y0 = Float64[
    0.3, 0.0, 0.0, 0.1, 0.0, 0.0, 0.0, 1.0,
    0.3, 0.0, 1.0, 1.0, 1.0, 0.0, 0.2, 0.68,
    0.018, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.5,
    0.1, 0.5, 0.2, 0.26, 0.24, 0.1, 0.012, 0.5,
    0.061894, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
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
    Int[9, 31],
    Int[10],
    Int[11, 50],
    Int[12, 49],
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
    Int[51],
    Int[52],
    Int[53],
    Int[54],
    Int[55],
    Int[56],
    Int[57],
    Int[58],
    Int[59, 62],
    Int[60, 61],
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
    Int[149],
    Int[150],
]

const DEPENDENCIES = reshape(Bool[
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, true,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, true, false, false, false, true, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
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
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, true, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, true, false, false, false, true, false, false, false, true, false, false, false, false,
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
    false, false, true, true, false, false, false, false, false, false, false, false, false, true, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, true, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, true, true, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, true, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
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
    false, false, false, false, true, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, true,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, true, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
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
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, true,
    false, true, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, true, false, false, false, false, false, true, true, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, true, false, false, false, true, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, true, false, false, false, true, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, true, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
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
    true, true, false, false, true, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, false, false, false, true, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, true,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, true, false, true, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, true, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, true, false, false, false, true, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, true, false, false, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, true, false, false, false, false, false, true, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, true, true, true, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, true,
    true, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, true, true, true, true, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, true,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, true, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, true, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, true, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, true, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, true, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, true, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, true, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, true, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, true, false, false, false, false, true,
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
    false, true, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, true, false, false, false, false, false, false, false, true, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, true, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, true, false, false, false, true,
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
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, true, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, true, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, true, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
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
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    true, false, false, true,
], 150, 94)

const POOLS = reshape(Float64[
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.5018296979039019, -0.8517984309711867,
    0.4208320883718106, -0.8055580809665284, -0.2579052290159584, -0.5585001961605336, -0.25956597241315404, 0.07003589376656907, -0.2385528880239325, -0.026782832395406738,
    -0.15801691762541265, -0.7966281210770807, 0.4145768716752392, 0.1900681981385104, -0.2882687554617724, -0.006035206730020544, 0.38683108333313865, 0.16126264105966803,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.5018296979039016, -0.851798430971187, 0.42083208837181046, -0.8055580809665284, -0.25790522901595836, -0.5585001961605329,
    -0.25956597241315366, 0.0700358937665688, -0.23855288802393282, -0.026782832395406558, -0.15801691762541262, -0.7966281210770799, 0.41457687167523904, 0.19006819813851017,
    -0.2882687554617725, -0.006035206730020559, 0.38683108333313904, 0.16126264105966795, 0.6483656352931447, 0.008008297902970087, -0.17412343095232263, 0.1944419190334712,
    -0.17391171728878374, 0.44149980383946646, -0.09869708315141645, 0.28470780358578307, 0.12187336286532972, -0.10153549571731423, -0.013785803046218225, -0.3420573277222595,
    0.23811437986865672, 0.016777106911121522, -0.18705120113802706, -0.10564691822244743, -0.06884181789043531, -0.06270878886565127, 0.14653593738924356, 0.8598067288741571,
    -0.5949555193241329, 1.0, 0.0839935117271751, 1.0, 0.16086888926173767, 0.21467190981921452, 0.3604262508892626, -0.07475266332190829,
    0.14423111457919463, 0.45457079335482176, -0.17646249180658213, -0.17329109122738814, 0.10121755432374614, -0.09961171149242665, -0.45567290122357446, -0.22397142992531882,
    0.10243932660933569, -0.46798737380412253, -0.577022710776159, 0.43056859934290825, -0.5959673058679306, -0.5138775682410383, -0.4876767613885632, -0.005853055517081731,
    -0.056165004569597526, 0.17084644837028196, -0.21456048885316645, 0.901150477152964, -0.3877521931926084, -0.42798776161897434, -0.5825719594880212, 0.46028736044115337,
    0.24583255154490247, -0.19973232023771473, 0.10243932660933616, -0.4679873738041228, -0.577022710776158, 0.43056859934290836, -0.5959673058679305, -0.5138775682410389,
    -0.48767676138856303, -0.005853055517081845, -0.056165004569596985, 0.1708464483702816, -0.2145604888531667, 0.9011504771529634, -0.3877521931926073, -0.42798776161897445,
    -0.582571959488021, 0.4602873604411534, 0.24583255154490258, -0.19973232023771476, 0.5907956796978353, 0.044922963330875, -0.6250135929778042, -0.010992223456370765,
    1.0, 0.01417008748508963, -0.970027735544241, -0.24558241340684242, -0.19236676336713737, -0.050400242109360706, -0.3461277449957067, 0.3948169117210166,
    0.05178604664162762, 0.009908961317910404, 0.005944967158648744, 0.45339871196996473, 0.3400675998817576, -0.05579998888137382, 0.13251896883208378, 0.23184097032266693,
    1.0, 0.2094100552761012, 0.055746926799077764, -0.2992864865366011, 0.12823700393188095, 0.11605679868672213, 0.14699535984370635, 0.07756268378435394,
    0.08981716209545496, 0.044280225141400446, -0.05241315256201284, -0.07023654108905714, -0.18613580227422957, 0.04178792272498645, 0.010495434702781605, -0.021067943224365154,
    -0.19825296079179186, 0.9919917020970288, 0.21699409124082245, -0.20347557866456922, -0.05822044625096759, -0.15782562216419743, -0.16705397779119388, -0.14549084189981468,
    -0.0829923317575555, 0.00038783383588867314, -0.016848763244672726, 0.09170052400294197, -0.03927743444790376, -0.03944105877969223, 0.04855800124727796, 0.12164586693143718,
    0.12428253100668618, 0.05359286600236608, 0.6483656352931447, 0.008008297902970788, -0.1741234309523227, 0.19444191903347083, -0.1739117172887833, 0.4414998038394668,
    -0.09869708315141582, 0.2847078035857833, 0.12187336286533006, -0.1015354957173149, -0.0137858030462184, -0.3420573277222597, 0.2381143798686568, 0.016777106911122407,
    -0.18705120113802637, -0.10564691822244718, -0.06884181789043504, -0.06270878886565079, 0.05542364196756153, 0.27223116534751873, -0.4493881864714436, 0.16359650438738801,
    0.0009861024165539333, -0.8005475380240108, -0.19551589828059177, 0.016438244130526237, 0.13407275950211156, -0.17606567252660438, -0.0008429854792071411, 0.7111119020713852,
    0.6474237964481955, 0.19678468535475582, 0.24115710502118545, -0.5089229169113202, -0.40445746720259473, -0.1003407898578481, -0.0024083843548954984, -0.001832018417510184,
    -0.07616729668371777, -0.13678538602854876, -0.0008286581717319754, 0.022120139740407403, -0.2055730928878139, -0.24443521424926287, 0.4918301261825665, 0.6387659483291084,
    0.044628673667430216, -0.4807032289086323, -0.047950888475652924, -0.032524432363045135, -0.08967293513888698, 0.038538382719447296, -0.23267655673755058, -0.2752437694366664,
    0.23064167805745261, 0.09712491165400532, -0.2564835023659482, -0.18153587371594646, -0.004476049005207407, 0.24251816378949903, 1.0, -0.30058002208754,
    0.5058579037233916, 1.0, -0.06977380902139178, 0.7796386000306982, 0.6075950047901704, -0.24210269931990783, -0.11850010794607711, 0.13302914723257267,
    0.48302716307918897, 0.2984324154586522, -0.19825296079179117, 0.9919917020970295, 0.21699409124082278, -0.203475578664569, -0.05822044625096727, -0.1578256221641969,
    -0.1670539777911942, -0.14549084189981443, -0.08299233175755565, 0.0003878338358880466, -0.016848763244673028, 0.0917005240029423, -0.03927743444790389, -0.03944105877969144,
    0.04855800124727833, 0.1216458669314371, 0.12428253100668582, 0.0535928660023661, -0.17567553080362336, -0.28530330849751423, -0.8246279637878342, -0.050339309777313414,
    0.13951795469162326, -0.07955144466946777, 0.24027621576125918, 0.20267919971059675, -0.09321808510600445, 0.0100079487724996, 0.0421850520871405, -0.28967305266066556,
    0.044433819653680595, -0.20153419601836212, -0.4415833515511916, -0.07385787667086963, -0.018618631676478897, -0.02381897263222901, -0.03181991392646154, 0.07461650459245997,
    -0.03961862768257501, 0.051116027018460235, 0.0005878656037182123, -0.2094209871371224, 0.26796423323089547, -0.11548731705892223, 0.2692159214109567, -0.9186731824733104,
    -0.2026621817568178, 0.6356246057617652, 0.3281614225695502, 0.2513155170839726, -0.4982883784811904, -0.09769233170981455, -0.33564212065460214, 0.20706102824688521,
    -0.3739284915954144, 0.7066883935995144, -0.6076338725470112, -0.25381488844188244, 0.08129750844065536, -0.237377066833665, 0.07322223797006469, 0.05718835781078227,
    -0.17621041686356007, 0.010395782608387923, 0.025336288842467424, -0.19797252865772355, 0.005156385205776793, -0.24097525479805368, -0.39302535030391306, 0.04778799026056778,
    0.1056638993302068, 0.029773893370136934, -0.04315656197153908, -0.053462338174846136, 0.17537203621216474, 0.1590707454987874, 0.19526488149070143, -0.37883793120606885,
    0.3685132196931401, 0.3187359983973189, 0.05377727473770186, 0.0875706325568536, 0.1320022141825952, -0.24539282751926508, -0.007979332908332413, -0.27177073710741895,
    -0.6277191538254204, -0.032069953945883, -0.008123196973697405, -0.04488691585659413, -0.1982529607917914, 0.9919917020970298, 0.21699409124082247, -0.20347557866457014,
    -0.058220446250967006, -0.15782562216419768, -0.16705397779119432, -0.14549084189981468, -0.08299233175755569, 0.0003878338358883333, -0.01684876324467298, 0.09170052400294192,
    -0.03927743444790326, -0.03944105877969175, 0.04855800124727786, 0.12164586693143707, 0.12428253100668618, 0.05359286600236615, -0.1756755308036231, -0.28530330849751384,
    -0.8246279637878345, -0.05033930977731349, 0.1395179546916226, -0.0795514446694679, 0.24027621576125865, 0.20267919971059672, -0.09321808510600449, 0.010007948772499631,
    0.04218505208714028, -0.2896730526606651, 0.04443381965368053, -0.20153419601836206, -0.44158335155119127, -0.07385787667086972, -0.0186186316764787, -0.02381897263222931,
    -0.4804170911215814, -0.2010976766833409, 0.7166186309162303, -0.6694382470819087, 0.2979907851406021, 0.6304730374378281, -0.23548810378343016, 0.6173103179356758,
    0.3186774569355726, -0.26048916110319764, 0.3186018347474352, 0.09884952284703673, 1.0, -0.14165385877441702, 0.6084284054716669, 0.5397126395588463,
    -0.57892382082277, -0.11358685669900657, -0.21543564760404718, -0.18288551703626957, 0.009191068059723865, 0.04287969484142785, -0.0001511367664838872, 0.39417624538321716,
    -0.14739514052784192, 0.038017656409399386, 0.46813733633658255, -0.5437858105067043, 0.2733774444568172, 0.23919962134018527, -0.1360531907039222, 0.7333474128485309,
    -0.7650746320779793, 0.17730545335284278, 1.0, 0.25034773117337045, -0.08724355589402298, -0.19761466075506104, 0.4097695587888693, -0.11248047736892602,
    -0.00039823681283533956, 0.5911265508868886, 0.4634801315114867, -0.13192556118944906, 0.13514316190884595, -0.7426075099467054, -0.20181919627761088, -0.07548729630961959,
    -0.3192623738786455, 0.054530831729216876, -0.7394454835023758, 0.4112305852015053, 0.06881534654799255, 0.3074018181047334, -0.05084630843229973, -0.10402362918316535,
    0.09108435554277083, 0.14296065144570397, 0.0009471411772688798, -0.002290306460917602, -0.4774725955526523, 0.11200257206024261, -0.26841113337181627, -0.13473699841871561,
    0.09276036281429911, -0.044848997440820645, -0.10775554742974391, -0.15278373172589876, 0.013444278464747673, -0.10548597999303036, -0.19419473536971668, 0.35078379227067397,
    -0.01789172253810161, 0.45641876537296483, -0.8724639227017232, 0.1323882601277287, -1.1289407646952912e-07, -0.7036508263330121, 0.3037002804254939, 1.0,
    1.0, 0.45911503796216613, -0.5248152936107469, -0.5530962983765049, -0.5761716159965556, 1.0, 1.0, 0.5982980785912131,
    -0.4151951363074731, 0.6568816110968264, 0.1719764837196952, 0.2603135519976049, -0.1011305514905744, -0.0028414121567028176, 0.00046563412042417354, -0.32766105060237694,
    0.20591265245145482, 0.21513049156253128, -0.8983608543097211, 0.45510958483981956, -0.05519008576023649, 0.5417395459291274, 0.23793946520819367, 0.18872871532497076,
    0.32684777193399883, -0.1726968641751559, -0.5851400836591408, -0.19308628343244286, 1.0, 0.09540393042185015, -0.9868636763450017, -0.8937844665891402,
    5.417373913709254e-09, -0.5162288531457091, 0.5822190334039927, -0.2362342823650604, 0.2479654488483309, -0.6128821563064956, 1.0, 0.6462747849176991,
    -0.8391350567047738, -0.23105248213534685, 0.4729241051809434, 0.38440278250466353, -0.6370344319159752, 0.10109150986642611, -0.5622373132063635, -0.1309726435961676,
    -0.13234514401261088, 0.33601924304016656, -0.9853980334918263, 0.036286428670082894, 0.8292130551349709, -0.20891955268410847, -0.1487097987145901, -0.097511376356287,
    0.3728317343638267, -0.8556130523282711, 0.330139898062066, 0.24884126631493772, 0.3736679303210346, 0.0036400960554924078, -0.3500086307978545, 0.1304470576520919,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, -0.19825296079179164, 0.9919917020970289, 0.21699409124082306, -0.20347557866456892, -0.05822044625096776, -0.1578256221641975,
    -0.16705397779119405, -0.14549084189981443, -0.08299233175755559, 0.000387833835887813, -0.0168487632446731, 0.09170052400294214, -0.039277434447903874, -0.0394410587796913,
    0.04855800124727803, 0.12164586693143703, 0.124282531006686, 0.053592866002366096, 0.13251896883208394, 0.23184097032266732, 0.9999999999999996, 0.2094100552761009,
    0.0557469267990787, -0.2992864865366012, 0.12823700393188106, 0.11605679868672215, 0.14699535984370635, 0.07756268378435383, 0.08981716209545473, 0.044280225141400065,
    -0.052413152562012726, -0.0702365410890572, -0.186135802274229, 0.041787922724986874, 0.010495434702781267, -0.021067943224364977, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    -0.05325469278719501, -0.10585564760067505, 0.014917058859054403, 0.006175265417155359, 0.00011848300553683645, 0.01982983327948991, -0.6830456884404663, -0.13243264218902065,
    0.22341899281074976, 0.5040289499103928, 0.1373890364817289, -0.5255522263494529, -0.15570643590539704, -0.18530816408894446, -0.07622865667413951, -0.0669475972735823,
    -0.4268712921072674, 0.07554002283400742, -0.05325469278719452, -0.10585564760067503, 0.014917058859053901, 0.0061752654171546885, 0.00011848300553727933, 0.019829833279490002,
    -0.6830456884404662, -0.1324326421890205, 0.22341899281075003, 0.5040289499103925, 0.13738903648172918, -0.5255522263494534, -0.1557064359053968, -0.1853081640889442,
    -0.0762286566741392, -0.06694759727358295, -0.4268712921072672, 0.07554002283400758, -0.04315656197153875, -0.053462338174846843, 0.17537203621216524, 0.15907074549878714,
    0.1952648814907015, -0.3788379312060687, 0.3685132196931402, 0.31873599839731925, 0.053777274737701816, 0.0875706325568536, 0.13200221418259522, -0.24539282751926536,
    -0.007979332908332222, -0.27177073710741906, -0.6277191538254208, -0.03206995394588294, -0.008123196973697167, -0.044886915856594156, -0.014598195480066729, -0.1395120184401402,
    -0.5819867007782501, 0.4840977650825832, 0.20986684799887512, -0.32838141505089574, 0.22769853928386996, -0.13576596769363183, -0.2872992873440254, -0.060340985908794414,
    0.15870620355071566, -0.7061889681265189, 0.3739466117953616, -0.013020509474570495, -0.24810625634573719, 0.42496885407957413, -0.018064227889794754, 0.029760152914123778,
    -0.3739284915954137, 0.7066883935995144, -0.6076338725470123, -0.25381488844188277, 0.08129750844065545, -0.23737706683366516, 0.07322223797006486, 0.057188357810782325,
    -0.1762104168635603, 0.010395782608387402, 0.025336288842467157, -0.19797252865772322, 0.005156385205776697, -0.24097525479805326, -0.3930253503039135, 0.0477879902605676,
    0.10566389933020741, 0.029773893370136945, 0.1610773353235556, 0.14579129005737448, 0.24264126300958397, 0.5344370748598972, 0.07034889330725286, -0.2488299703814279,
    -0.012577676477388406, -0.3384451674042288, -0.1940812022380209, -0.070348934681294, 0.11652115146357551, -0.41651591546585387, 0.32951279214168133, 0.18851368654379164,
    0.19347709520545428, 0.4988267307504443, 0.0005544037866839176, 0.05357912554635297, 0.27443714369773015, 0.7146966915024862, -0.7817573034993337, -0.059372969408412274,
    -0.09261420884812795, 0.20412273700580116, -0.025474845181351662, 0.341896161396566, -0.054337053998230314, -0.09113971310892603, 0.011550485796249406, -0.5400298563799835,
    0.24327076507443351, -0.22419814788693182, -0.5800765514419404, -0.057858927961879525, 0.03682208143977211, -0.0329348954955138, 0.2744371436977303, 0.7146966915024857,
    -0.7817573034993345, -0.05937296940841164, -0.09261420884812821, 0.20412273700580147, -0.025474845181351638, 0.3418961613965656, -0.054337053998230266, -0.09113971310892649,
    0.01155048579624955, -0.5400298563799829, 0.24327076507443302, -0.22419814788693165, -0.5800765514419398, -0.05785892796187967, 0.03682208143977173, -0.03293489549551418,
    -0.37392849159541447, 0.7066883935995144, -0.6076338725470126, -0.25381488844188266, 0.08129750844065566, -0.2373770668336653, 0.07322223797006394, 0.05718835781078217,
    -0.17621041686356004, 0.010395782608388209, 0.0253362888424674, -0.19797252865772333, 0.005156385205776079, -0.24097525479805376, -0.3930253503039138, 0.047787990260567584,
    0.10566389933020692, 0.029773893370136754, -0.17567553080362305, -0.2853033084975141, -0.8246279637878344, -0.050339309777313414, 0.1395179546916233, -0.07955144466946777,
    0.24027621576125913, 0.20267919971059684, -0.09321808510600431, 0.010007948772499758, 0.0421850520871405, -0.2896730526606652, 0.04443381965368021, -0.20153419601836203,
    -0.44158335155119127, -0.0738578766708697, -0.018618631676478967, -0.023818972632229065, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.4501126745013538, 1.0,
    0.042870660288500104, -0.009033659631098806, -0.2321321635397513, 0.2836741816752696, -0.2657510609426105, 0.1392169616859689, 0.03888103110777405, -0.10114766188142647,
    -0.030634566290891143, -0.2503568037193169, 0.1988369454207527, -0.02266395186856963, -0.13849319989074846, 0.01599894870898962, 0.055440713116250574, -0.009115922863284845,
    -0.37392849159541475, 0.7066883935995143, -0.6076338725470114, -0.25381488844188305, 0.08129750844065542, -0.23737706683366566, 0.0732222379700644, 0.057188357810782714,
    -0.17621041686356015, 0.010395782608387784, 0.02533628884246728, -0.19797252865772372, 0.005156385205776543, -0.24097525479805376, -0.39302535030391333, 0.04778799026056719,
    0.10566389933020733, 0.029773893370137007, 0.4501126745013538, 0.9999999999999991, 0.04287066028850131, -0.009033659631097951, -0.23213216353975033, 0.2836741816752693,
    -0.26575106094261086, 0.1392169616859685, 0.03888103110777386, -0.10114766188142611, -0.0306345662908909, -0.25035680371931773, 0.19883694542075256, -0.02266395186856947,
    -0.13849319989074826, 0.015998948708989696, 0.0554407131162507, -0.009115922863284972, 0.13251896883208397, 0.23184097032266726, 0.9999999999999989, 0.2094100552761012,
    0.055746926799078285, -0.2992864865366007, 0.1282370039318813, 0.11605679868672232, 0.14699535984370635, 0.07756268378435414, 0.08981716209545479, 0.04428022514140001,
    -0.05241315256201269, -0.07023654108905703, -0.18613580227422863, 0.04178792272498676, 0.010495434702781267, -0.021067943224365063, 0.13251896883208403, 0.23184097032266765,
    0.9999999999999991, 0.20941005527610085, 0.055746926799078764, -0.29928648653660106, 0.12823700393188128, 0.11605679868672225, 0.14699535984370632, 0.077562683784354,
    0.08981716209545486, 0.04428022514140075, -0.052413152562012434, -0.07023654108905726, -0.18613580227422943, 0.041787922724986624, 0.010495434702781449, -0.021067943224364987,
    -0.37797776451224535, -0.6690850504874629, 0.13959592014007124, -0.2388696477389993, -0.29797652072732866, 0.11659546919679019, -0.7231648651719929, 0.6114572624185952,
    0.2625124523659752, -0.0896427127329163, 0.10404134589426904, 1.0, 0.6122478068073923, -0.5696416203933901, 0.02585644598364398, 1.0,
    -0.33309126927786675, -0.31331917693672107, -0.0024083843548959533, -0.0018320184175105734, -0.07616729668371833, -0.1367853860285488, -0.0008286581717320804, 0.022120139740408006,
    -0.20557309288781406, -0.24443521424926337, 0.49183012618256605, 0.6387659483291082, 0.04462867366743005, -0.48070322890863215, -0.04795088847565305, -0.03252443236304514,
    -0.0896729351388869, 0.03853838271944764, -0.23267655673755067, -0.2752437694366666, -0.043156561971539116, -0.05346233817484697, 0.17537203621216504, 0.15907074549878727,
    0.19526488149070123, -0.378837931206069, 0.3685132196931398, 0.318735998397319, 0.05377727473770192, 0.08757063255685352, 0.13200221418259522, -0.24539282751926503,
    -0.007979332908332122, -0.2717707371074191, -0.6277191538254208, -0.032069953945883, -0.00812319697369727, -0.04488691585659413, -0.04315656197153895, -0.05346233817484697,
    0.1753720362121645, 0.15907074549878747, 0.19526488149070131, -0.37883793120606873, 0.36851321969314005, 0.31873599839731903, 0.053777274737701754, 0.08757063255685436,
    0.13200221418259517, -0.24539282751926528, -0.00797933290833234, -0.271770737107419, -0.6277191538254207, -0.032069953945883, -0.008123196973697502, -0.044886915856594295,
    0.17197648371969496, 0.2603135519976047, -0.10113055149057457, -0.0028414121567025504, 0.00046563412042409743, -0.32766105060237677, 0.20591265245145499, 0.21513049156253145,
    -0.8983608543097199, 0.45510958483981967, -0.05519008576023659, 0.5417395459291275, 0.23793946520819326, 0.18872871532497126, 0.32684777193399833, -0.1726968641751557,
    -0.5851400836591404, -0.1930862834324429, -0.014598195480066965, -0.13951201844013988, -0.5819867007782509, 0.4840977650825834, 0.20986684799887453, -0.32838141505089624,
    0.22769853928386982, -0.13576596769363197, -0.2872992873440254, -0.06034098590879392, 0.15870620355071566, -0.7061889681265192, 0.37394661179536137, -0.013020509474570407,
    -0.24810625634573746, 0.42496885407957424, -0.018064227889794844, 0.02976015291412382, -0.04345916388435213, 0.07742803496133495, -0.09193948343085004, 0.04003828268472524,
    0.00031449735394001543, 0.06651519478084011, 0.05851751192361269, 0.2531481479719306, -0.43022351797313874, -0.08867622566688303, 0.21818735869658074, 0.7809391672693126,
    0.10188627450427203, 0.9220761281735025, -0.4382268601439817, 0.004608589177686423, 0.4148599163408597, 0.057261447740927535, 0.08473292782567195, 0.06269889124254362,
    0.3086390072982947, -0.1153218895256294, 6.739730758923431e-05, 0.2634655002845115, 0.6693927839629413, 0.08320493037308242, -0.7632176924008746, -0.28749792510688627,
    -0.25700928203784706, 0.4662522496195076, -0.08132290867045215, 0.24325954705418815, -0.4125977115683779, 0.23853372102634962, -0.5163247371111478, 0.11431553467229039,
    -0.0024083843548957954, -0.0018320184175100783, -0.07616729668371773, -0.13678538602854914, -0.00082865817173205, 0.022120139740407937, -0.20557309288781433, -0.24443521424926312,
    0.491830126182566, 0.6387659483291082, 0.044628673667430195, -0.48070322890863265, -0.04795088847565285, -0.032524432363045204, -0.08967293513888643, 0.03853838271944711,
    -0.23267655673755025, -0.2752437694366663, -0.05084630843229973, -0.10402362918316475, 0.09108435554277107, 0.1429606514457039, 0.0009471411772686401, -0.002290306460917691,
    -0.4774725955526523, 0.11200257206024292, -0.2684111333718166, -0.13473699841871567, 0.09276036281429924, -0.044848997440820534, -0.10775554742974418, -0.15278373172589882,
    0.013444278464747498, -0.10548597999303057, -0.19419473536971657, 0.350783792270674, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.028558366491471983, -0.08604968026529315,
    -0.7573587369904149, 0.3250270195837956, 0.014601966508173725, 0.0504565161551724, -0.14081468040927003, -0.4545019660909508, -0.34107656208172726, -0.1479116184656478,
    0.02670398936812069, -0.46079614060725393, 0.38192594470369384, 0.2587502276328481, 0.379612897479683, 0.4570388080254574, -0.009941030916097394, 0.07464706877071797,
    0.05542364196756121, 0.27223116534751907, -0.44938818647144374, 0.16359650438738674, 0.0009861024165540454, -0.8005475380240118, -0.1955158982805916, 0.01643824413052637,
    0.13407275950211053, -0.1760656725266044, -0.0008429854792073583, 0.7111119020713844, 0.647423796448197, 0.19678468535475555, 0.24115710502118531, -0.5089229169113205,
    -0.40445746720259484, -0.10034078985784843, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0, -0.053254692787194774, -0.1058556476006753, 0.014917058859053207, 0.0061752654171549895,
    0.0001184830055368427, 0.01982983327949016, -0.683045688440467, -0.1324326421890209, 0.2234189928107495, 0.5040289499103923, 0.1373890364817292, -0.5255522263494534,
    -0.15570643590539648, -0.1853081640889447, -0.07622865667413856, -0.06694759727358338, -0.42687129210726693, 0.07554002283400757, -0.10169261686459963, -0.20804725836632992,
    0.18216871108554272, 0.2859213028914078, 0.0018942823545375074, -0.004580612921835026, -0.9549451911053045, 0.22400514412048514, -0.5368222667436328, -0.26947399683743123,
    0.18552072562859814, -0.08969799488164205, -0.21551109485948808, -0.305567463451798, 0.026888556929495853, -0.21097195998606127, -0.3883894707394335, 0.701567584541348,
    -0.19825296079179178, 0.9919917020970288, 0.21699409124082228, -0.20347557866456922, -0.058220446250967714, -0.15782562216419677, -0.167053977791194, -0.14549084189981445,
    -0.08299233175755522, 0.00038783383588832267, -0.016848763244672813, 0.09170052400294205, -0.03927743444790391, -0.03944105877969183, 0.048558001247277736, 0.1216458669314371,
    0.12428253100668601, 0.05359286600236602, -0.19825296079179172, 0.9919917020970285, 0.21699409124082233, -0.20347557866456878, -0.05822044625096781, -0.15782562216419696,
    -0.16705397779119407, -0.14549084189981462, -0.0829923317575559, 0.0003878338358880254, -0.016848763244672865, 0.0917005240029421, -0.03927743444790362, -0.039441058779691875,
    0.048558001247277736, 0.12164586693143745, 0.12428253100668632, 0.053592866002365944, -0.19825296079179164, 0.9919917020970297, 0.21699409124082286, -0.2034755786645694,
    -0.058220446250967714, -0.157825622164198, -0.16705397779119455, -0.14549084189981437, -0.08299233175755558, 0.00038783383588836517, -0.016848763244673003, 0.09170052400294192,
    -0.039277434447903145, -0.039441058779691576, 0.048558001247277834, 0.12164586693143718, 0.12428253100668572, 0.05359286600236605, 0.13251896883208406, 0.2318409703226674,
    0.999999999999999, 0.2094100552761011, 0.055746926799078236, -0.2992864865366008, 0.12823700393188137, 0.11605679868672213, 0.14699535984370632, 0.07756268378435438,
    0.08981716209545479, 0.04428022514140023, -0.05241315256201289, -0.07023654108905694, -0.1861358022742291, 0.041787922724986465, 0.010495434702781402, -0.021067943224365126,
    0.13251896883208394, 0.23184097032266696, 0.999999999999999, 0.2094100552761012, 0.055746926799078236, -0.2992864865366008, 0.12823700393188137, 0.11605679868672225,
    0.14699535984370624, 0.07756268378435396, 0.08981716209545483, 0.04428022514140056, -0.0524131525620128, -0.070236541089057, -0.18613580227422952, 0.04178792272498644,
    0.010495434702781177, -0.021067943224365105, -0.19825296079179164, 0.9919917020970288, 0.21699409124082278, -0.203475578664569, -0.058220446250967804, -0.15782562216419738,
    -0.16705397779119407, -0.1454908418998147, -0.08299233175755524, 0.0003878338358881953, -0.016848763244673076, 0.09170052400294294, -0.039277434447904554, -0.039441058779691174,
    0.048558001247278125, 0.1216458669314371, 0.12428253100668575, 0.05359286600236618, 0.1325189688320838, 0.23184097032266812, 0.9999999999999992, 0.20941005527610113,
    0.05574692679907808, -0.29928648653660117, 0.12823700393188137, 0.11605679868672238, 0.14699535984370615, 0.07756268378435369, 0.0898171620954549, 0.04428022514140023,
    -0.052413152562012816, -0.07023654108905694, -0.18613580227422932, 0.041787922724986576, 0.010495434702781584, -0.021067943224365063, 0.13251896883208394, 0.23184097032266685,
    0.9999999999999991, 0.2094100552761013, 0.05574692679907818, -0.2992864865366008, 0.12823700393188137, 0.11605679868672242, 0.14699535984370607, 0.07756268378435432,
    0.0898171620954548, 0.044280225141400335, -0.05241315256201302, -0.0702365410890571, -0.18613580227422905, 0.04178792272498648, 0.010495434702781165, -0.021067943224365063,
    0.16107733532355606, 0.14579129005737443, 0.24264126300958408, 0.5344370748598971, 0.07034889330725203, -0.24882997038142862, -0.012577676477388703, -0.33844516740422864,
    -0.19408120223802106, -0.07034893468129387, 0.11652115146357545, -0.4165159154658541, 0.3295127921416812, 0.1885136865437913, 0.19347709520545384, 0.4988267307504442,
    0.0005544037866838269, 0.05357912554635294, 0.4501126745013532, 0.9999999999999997, 0.04287066028850096, -0.009033659631097915, -0.2321321635397513, 0.2836741816752693,
    -0.26575106094261, 0.1392169616859687, 0.038881031107773856, -0.10114766188142627, -0.030634566290890883, -0.2503568037193171, 0.19883694542075211, -0.0226639518685698,
    -0.13849319989074818, 0.015998948708989935, 0.055440713116250366, -0.009115922863284831, 0.1610773353235562, 0.14579129005737426, 0.24264126300958472, 0.5344370748598968,
    0.07034889330725196, -0.24882997038142815, -0.012577676477388914, -0.33844516740422836, -0.19408120223802114, -0.07034893468129351, 0.1165211514635755, -0.4165159154658538,
    0.3295127921416812, 0.1885136865437912, 0.19347709520545378, 0.49882673075044365, 0.0005544037866840538, 0.05357912554635279, 0.4501126745013535, 1.0,
    0.04287066028850061, -0.00903365963109862, -0.2321321635397513, 0.2836741816752687, -0.26575106094261064, 0.13921696168596878, 0.03888103110777413, -0.10114766188142663,
    -0.03063456629089089, -0.2503568037193177, 0.19883694542075267, -0.022663951868569975, -0.13849319989074843, 0.015998948708989644, 0.055440713116250304, -0.009115922863284803,
    -0.045867548239247796, 0.07559601654382558, -0.16810678011456784, -0.09674710334382418, -0.0005141608177915758, 0.08863533452124776, -0.14705558096420024, 0.008712933722667796,
    0.061606608209427746, 0.5500897226622246, 0.2628160323640109, 0.3002359383606799, 0.05393538602861938, 0.8895516958104572, -0.5278997952828687, 0.04314697189713358,
    0.1821833596033093, -0.21798232169573872, -0.04586754823924779, 0.07559601654382461, -0.16810678011456867, -0.09674710334382358, -0.0005141608177917485, 0.0886353345212477,
    -0.14705558096420077, 0.008712933722667671, 0.06160660820942738, 0.5500897226622248, 0.26281603236401063, 0.3002359383606787, 0.05393538602861934, 0.8895516958104562,
    -0.5278997952828683, 0.043146971897133894, 0.1821833596033088, -0.21798232169573872, -0.09671385667154657, -0.028427612639339878, -0.07702242457179627, 0.046213548101880164,
    0.000432980359477244, 0.08634502806033018, -0.6245281765168529, 0.1207155057829098, -0.20680452516238845, 0.4153527242435092, 0.3555763951783097, 0.25538694091986,
    -0.05382016140112465, 0.7367679640845582, -0.5144555168181207, -0.062339008095896986, -0.01201137576640738, 0.13280147057493488, -0.09671385667154687, -0.028427612639340755,
    -0.07702242457179656, 0.04621354810187965, 0.0004329803594770309, 0.08634502806033034, -0.624528176516853, 0.12071550578290972, -0.20680452516238862, 0.41535272424350966,
    0.35557639517830975, 0.25538694091985953, -0.05382016140112461, 0.7367679640845579, -0.5144555168181204, -0.06233900809589676, -0.012011375766407692, 0.13280147057493505,
    0.0823245434707764, 0.060866872825034335, 0.23247171061457725, -0.25210727555417806, -0.0007612608641432252, 0.2855856400249192, 0.4638196910751272, -0.16123028387618116,
    -0.27138756621830795, 0.35126802322222195, -0.2123806083704172, -0.014450979289123924, -0.12927379714610485, 0.21073511469114242, -0.5022706467072636, 0.27707210374579655,
    -0.7490012938486984, -0.16092823476437618, 0.08232454347077625, 0.06086687282503385, 0.23247171061457683, -0.25210727555417867, -0.000761260864143189, 0.28558564002491993,
    0.46381969107512777, -0.16123028387618116, -0.27138756621830795, 0.3512680232222227, -0.21238060837041717, -0.014450979289124383, -0.12927379714610499, 0.2107351146911426,
    -0.502270646707264, 0.2770721037457964, -0.7490012938486983, -0.160928234764376, 0.03147823503847703, -0.043156756358130585, 0.3235560661573485, -0.109146624108474,
    0.00018588031312555503, 0.28329533356400083, -0.013652904477525221, -0.04922771181593851, -0.5397986995901247, 0.21653102480350708, -0.11962024555611803, -0.05929997672994593,
    -0.23702934457584898, 0.05795138296524268, -0.48882636824251663, 0.1715861237527663, -0.9431960292184149, 0.18985555750629787, 0.031478235038476826, -0.043156756358131446,
    0.3235560661573487, -0.10914662410847392, 0.00018588031312542726, 0.28329533356400255, -0.013652904477525799, -0.0492277118159388, -0.539798699590124, 0.21653102480350678,
    -0.11962024555611858, -0.05929997672994508, -0.23702934457585015, 0.057951382965243985, -0.48882636824251624, 0.17158612375276655, -0.9431960292184158, 0.18985555750629815,
    -0.03422829828135647, 0.07278448617494947, -0.11578592436629269, -0.08566935901008914, -0.00024079256801314353, -0.18730084739671388, 0.06239114034308106, -0.3599225313081857,
    0.7610460475935228, -0.2799072341442017, -0.158033508089388, 0.1549213768531326, 0.2802105340938966, 0.21879108472092712, -0.587961313620077, -0.05915394899036761,
    -0.5683186773921529, -0.06818274118978136, -0.03422829828135715, 0.07278448617494997, -0.1157859243662924, -0.08566935901008856, -0.00024079256801314477, -0.18730084739671454,
    0.06239114034308099, -0.3599225313081858, 0.7610460475935231, -0.2799072341442017, -0.1580335080893879, 0.15492137685313354, 0.28021053409389685, 0.2187910847209272,
    -0.5879613136200769, -0.05915394899036763, -0.5683186773921529, -0.06818274118978143, -0.08507460671365635, -0.031239143008215692, -0.02470156882352143, 0.05729129243561558,
    0.0007063486092555606, -0.1895911538576319, -0.41508145520957096, -0.24791995924794316, 0.49263491422170674, -0.4146442325629182, -0.06527314527508887, 0.11007237941231252,
    0.17245498666415404, 0.06600735299502855, -0.574517035155329, -0.16463992898339772, -0.7625134127618696, 0.2826010510808927, -0.08507460671365705, -0.03123914300821625,
    -0.02470156882352086, 0.05729129243561528, 0.0007063486092553974, -0.18959115385763245, -0.41508145520957157, -0.2479199592479436, 0.49263491422170624, -0.4146442325629177,
    -0.06527314527508875, 0.1100723794123132, 0.1724549866641541, 0.06600735299502719, -0.5745170351553297, -0.16463992898339813, -0.7625134127618695, 0.2826010510808927,
    0.17979536962515233, -0.006898717529158666, -0.16539914682317688, -0.03857522227024176, -0.003528907827938607, 0.24022785732858185, 0.5225274044473472, -0.18857745002729767,
    0.23744677035157494, 0.8652630015812846, 0.02298655379290718, 0.7347896025898766, 0.49983945736042656, -0.3948864310458063, -0.1050558294813293, 0.027543167239542043,
    0.28883242770947276, 0.6492162077293258, 0.12894906119285302, -0.11092234671232572, -0.07431479128040497, 0.10438542917546115, -0.002581766650669922, 0.23793755086766377,
    0.04505480889469444, -0.07657487796705471, -0.030964363020241803, 0.7305260031625685, 0.11574691660720665, 0.6899406051490558, 0.3920839099306821, -0.5476701627717054,
    -0.0916115510165821, -0.07794281275348822, 0.09463769233975597, 1.0,
], 18, 94)

const G_COLPTR = Int[
    1, 3, 5, 7, 9, 17, 19, 26, 28, 31, 33, 34, 38, 42, 44, 45,
    49, 51, 55, 63, 69, 74, 78, 82, 89, 90, 91, 93, 96, 100, 101, 103,
    104, 105, 111, 115, 121, 125, 130, 131, 136, 137, 141, 142, 148, 149, 150, 150,
    157, 162, 167, 172, 176, 180, 185, 190, 191, 195, 196, 202, 208, 210, 212, 220,
    225, 228, 230, 233, 238, 243, 246, 251, 256, 261, 264, 267, 270, 273, 279, 283,
    286, 288, 290, 292, 294, 296, 298, 300, 302, 304, 306, 308, 310, 312, 314,
]
const G_ROWVAL = Int[
    1, 2, 2, 3, 3, 6, 4, 50, 6, 7, 8, 13, 24, 31, 35, 36,
    5, 11, 4, 23, 25, 49, 87, 88, 107, 4, 5, 9, 31, 113, 9, 48,
    34, 35, 70, 77, 109, 13, 68, 72, 105, 5, 12, 61, 115, 122, 126, 130,
    147, 148, 8, 10, 25, 31, 7, 15, 27, 31, 105, 106, 109, 110, 52, 121,
    130, 131, 132, 133, 10, 20, 31, 106, 107, 40, 41, 44, 110, 13, 14, 17,
    31, 7, 10, 17, 26, 39, 40, 108, 48, 51, 52, 53, 115, 116, 117, 54,
    55, 56, 57, 62, 112, 121, 34, 104, 8, 23, 32, 69, 73, 106, 31, 36,
    38, 40, 66, 72, 73, 77, 78, 98, 115, 124, 128, 132, 57, 116, 125, 129,
    133, 46, 31, 44, 45, 61, 108, 21, 31, 38, 61, 108, 29, 26, 27, 28,
    31, 62, 107, 19, 16, 23, 24, 27, 30, 97, 98, 114, 17, 18, 22, 31,
    105, 24, 25, 26, 31, 62, 33, 36, 71, 78, 110, 31, 35, 37, 39, 48,
    111, 119, 120, 55, 116, 123, 127, 131, 31, 39, 42, 43, 109, 47, 51, 53,
    59, 111, 146, 51, 119, 122, 123, 124, 125, 53, 120, 126, 127, 128, 129, 54,
    117, 58, 148, 65, 67, 68, 69, 70, 71, 97, 113, 34, 38, 44, 95, 96,
    52, 60, 112, 63, 64, 56, 117, 118, 49, 50, 58, 114, 147, 68, 75, 82,
    94, 113, 72, 74, 85, 69, 83, 88, 93, 113, 71, 81, 91, 95, 113, 70,
    76, 80, 92, 113, 73, 86, 87, 77, 79, 84, 78, 96, 103, 61, 96, 100,
    62, 88, 89, 97, 101, 113, 90, 95, 99, 113, 87, 98, 102, 122, 134, 123,
    135, 124, 136, 125, 137, 126, 138, 127, 139, 128, 140, 129, 141, 130, 142, 131,
    143, 132, 144, 133, 145, 148, 149, 147, 150,
]
const G_NNZ = 313

function flux!(v::AbstractVector, y::AbstractVector)
    @inbounds begin
        v[1] = 3e-05 - 0.0001 * y[1]
        v[2] = 0.0036829629000000004 * y[1] - 0.0029666 * y[2]
        v[3] = 10.0 * y[2] * y[2] - 0.02 * y[3]
        v[4] = 0.03 * y[4] * y[8] - 0.0168 * y[7]
        v[5] = 0.03 * y[8] * y[6] - 0.0168 * y[14]
        v[6] = 4.0 * y[3] - 0.001 * y[5]
        v[7] = 0.5 * y[5] * y[24] - 0.2 * y[19]
        v[8] = 10.0 * y[5] * y[34] - 0.2 * y[18]
        v[9] = 0.002 * y[10] - 1e-05 * y[9]
        v[10] = 0.5 * y[24] * y[18] - 0.2 * y[21]
        v[11] = 0.002 * y[6]
        v[12] = 0.002 * y[14]
        v[13] = 10.0 * y[5] * y[13] - 0.2 * y[23]
        v[14] = y[23]
        v[15] = 0.05 * y[19]
        v[16] = 0.001 * y[46]
        v[17] = 0.5 * y[24] * y[23] - 0.2 * y[49]
        v[18] = 0.05 * y[49]
        v[19] = 0.001 * y[45]
        v[20] = 0.05 * y[21]
        v[21] = 0.001 * y[41]
        v[22] = y[49]
        v[23] = 10.0 * y[34] * y[7] - 0.2 * y[48]
        v[24] = 10.0 * y[5] * y[48] - 0.2 * y[50]
        v[25] = 10.0 * y[18] * y[7] - 0.2 * y[50]
        v[26] = 0.5 * y[24] * y[50] - 0.2 * y[44]
        v[27] = 10.0 * y[19] * y[48] - 0.2 * y[44]
        v[28] = 0.05 * y[44]
        v[29] = 0.001 * y[43]
        v[30] = 0.005 * y[48]
        v[31] = 0.2 * y[9] * (y[5] + y[23] + y[18] + y[50] + y[19] + y[49] + y[21] + y[44] + y[52] + y[35] + y[42] + y[55] + y[40]) / (y[9] + 0.1)
        v[32] = 0.005 * y[34]
        v[33] = 0.005 * y[51]
        v[34] = y[11] * y[32] - 0.002 * y[64]
        v[35] = y[5] * y[12] - 0.2 * y[52]
        v[36] = y[5] * y[51] - 0.2 * y[35]
        v[37] = y[52]
        v[38] = y[35] * y[64] - 0.2 * y[42]
        v[39] = 0.5 * y[52] * y[24] - 0.2 * y[55]
        v[40] = 0.5 * y[24] * y[35] - 0.2 * y[22]
        v[41] = 0.05 * y[22]
        v[42] = 0.05 * y[55]
        v[43] = y[55]
        v[44] = y[22] * y[64] - 0.2 * y[40]
        v[45] = 0.05 * y[40]
        v[46] = 0.001 * y[39]
        v[47] = 0.001 * y[56]
        v[48] = 0.12 * y[10] * y[25] - 0.01 * y[53]
        v[49] = y[7] * y[68] / (y[7] + 25.641)
        v[50] = y[4] * y[68] / (y[4] + 25.641)
        v[51] = 60.0 * y[26] * y[57] - 0.5 * y[59]
        v[52] = 60.0 * y[65] * y[27] - 0.5 * y[20]
        v[53] = 60.0 * y[57] * y[27] - 0.5 * y[60]
        v[54] = 3.0 * y[61] * y[29] / (y[61] + 15.657)
        v[55] = 3.0 * y[54] * y[29] / (y[54] + 15.657)
        v[56] = 3.0 * y[67] * y[29] / (y[67] + 15.657)
        v[57] = 3.0 * y[38] * y[29] / (y[38] + 15.657)
        v[58] = 10.0 * y[62] * y[62] - 0.075 * y[68]
        v[59] = 0.0001667 * y[57]
        v[60] = 0.0001166 * y[65]
        v[61] = 0.024 * y[15] * (y[42] + y[40] + y[77]) / (y[15] + 0.01)
        v[62] = 2.0 * y[30] * (y[50] + y[44] + y[78]) / (y[30] + 0.02)
        v[63] = -(6.4e-05 * y[66])
        v[64] = y[66]
        v[65] = 0.00063 * y[63]
        v[66] = 0.00042 * y[36]
        v[67] = 0.0022 * y[63]
        v[68] = 10.0 * y[13] * y[63] - 0.2 * y[69]
        v[69] = 10.0 * y[34] * y[63] - 0.2 * y[71]
        v[70] = 5.0 * y[12] * y[63] - 0.1 * y[73]
        v[71] = 5.0 * y[51] * y[63] - 0.1 * y[72]
        v[72] = 10.0 * y[36] * y[13] - 0.2 * y[70]
        v[73] = 10.0 * y[36] * y[34] - 0.2 * y[74]
        v[74] = 0.1 * y[70]
        v[75] = 0.1 * y[69]
        v[76] = 2.0 * y[73]
        v[77] = 5.0 * y[36] * y[12] - 0.1 * y[75]
        v[78] = 5.0 * y[36] * y[51] - 0.1 * y[76]
        v[79] = 2.0 * y[75]
        v[80] = 0.0022 * y[73]
        v[81] = 0.0022 * y[72]
        v[82] = 0.0022 * y[69]
        v[83] = 0.0022 * y[71]
        v[84] = 0.00042 * y[75]
        v[85] = 0.00042 * y[70]
        v[86] = 0.00042 * y[74]
        v[87] = 10.0 * y[7] * y[74] - 0.2 * y[80]
        v[88] = 10.0 * y[7] * y[71] - 0.2 * y[78]
        v[89] = 0.00063 * y[78]
        v[90] = 0.00063 * y[79]
        v[91] = 0.00063 * y[72]
        v[92] = 0.00063 * y[73]
        v[93] = 0.00063 * y[71]
        v[94] = 0.00063 * y[69]
        v[95] = y[64] * y[72] - 0.2 * y[79]
        v[96] = y[64] * y[76] - 0.2 * y[77]
        v[97] = 10.0 * y[48] * y[63] - 0.2 * y[78]
        v[98] = 10.0 * y[48] * y[36] - 0.2 * y[80]
        v[99] = 0.0022 * y[79]
        v[100] = 0.00042 * y[77]
        v[101] = 0.0022 * y[78]
        v[102] = 0.00042 * y[80]
        v[103] = 0.00042 * y[76]
        v[104] = 1.71918123e-05 - 0.00027778 * y[33]
        v[105] = 10.0 * y[13] * y[19] - 0.2 * y[49]
        v[106] = 10.0 * y[19] * y[34] - 0.2 * y[21]
        v[107] = 10.0 * y[21] * y[7] - 0.2 * y[44]
        v[108] = 0.5 * y[24] * y[42] - 0.2 * y[40]
        v[109] = y[19] * y[12] - 0.2 * y[55]
        v[110] = y[19] * y[51] - 0.2 * y[22]
        v[111] = 10.0 * y[57] * y[53] / (y[57] + 1.0)
        v[112] = 2.0 * y[65] * y[31] / (y[65] + 1.0)
        v[113] = 0.02 * y[9] * (y[63] + y[69] + y[71] + y[78] + y[73] + y[72] + y[79]) / (y[9] + 0.1)
        v[114] = y[48] * y[68] / (y[48] + 25.641)
        v[115] = 16.304 * y[28] * y[16] - 0.6 * y[37]
        v[116] = 16.304 * y[28] * y[54] - 0.6 * y[38]
        v[117] = 16.304 * y[28] * y[61] - 0.6 * y[67]
        v[118] = 0.15 * y[67]
        v[119] = 10.0 * y[59] * y[53] / (y[59] + 1.0)
        v[120] = 10.0 * y[60] * y[53] / (y[60] + 1.0)
        v[121] = 2.0 * y[20] * y[31] / (y[20] + 1.0)
        v[122] = 15.625 * y[59] * y[16] - 2.0 * y[81]
        v[123] = 15.625 * y[59] * y[54] - 2.0 * y[82]
        v[124] = 15.625 * y[59] * y[37] - 2.0 * y[83]
        v[125] = 15.625 * y[59] * y[38] - 2.0 * y[84]
        v[126] = 6.25 * y[60] * y[16] - 0.8 * y[85]
        v[127] = 6.25 * y[60] * y[54] - 0.8 * y[86]
        v[128] = 6.25 * y[60] * y[37] - 0.8 * y[87]
        v[129] = 6.25 * y[60] * y[38] - 0.8 * y[88]
        v[130] = 9.375 * y[20] * y[16] - 1.2 * y[89]
        v[131] = 9.375 * y[20] * y[54] - 1.2 * y[90]
        v[132] = 9.375 * y[20] * y[37] - 1.2 * y[91]
        v[133] = 9.375 * y[20] * y[38] - 1.2 * y[92]
        v[134] = 0.5 * y[81]
        v[135] = 0.5 * y[82]
        v[136] = 0.5 * y[83]
        v[137] = 0.5 * y[84]
        v[138] = 0.2 * y[85]
        v[139] = 0.2 * y[86]
        v[140] = 0.2 * y[87]
        v[141] = 0.2 * y[88]
        v[142] = 0.3 * y[89]
        v[143] = 0.3 * y[90]
        v[144] = 0.3 * y[91]
        v[145] = 0.3 * y[92]
        v[146] = 0.001 * y[58]
        v[147] = 15.0 * y[17] * y[68] - 0.24 * y[94]
        v[148] = 15.0 * y[17] * y[62] - 0.24 * y[93]
        v[149] = 0.06 * y[93]
        v[150] = 0.06 * y[94]
    end
    return v
end

function update_G!(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nzval = G.nzval
    @inbounds begin
        nzval[1] = -0.0001
        nzval[2] = 0.0036829629000000004
        nzval[3] = -0.0029666
        nzval[4] = 10.0 * y[2] + 10.0 * y[2]
        nzval[5] = -0.02
        nzval[6] = 4.0
        nzval[7] = 0.03 * y[8]
        nzval[8] = (y[68] * (y[4] + 25.641) - y[4] * y[68]) / ((y[4] + 25.641) * (y[4] + 25.641))
        nzval[9] = -0.001
        nzval[10] = 0.5 * y[24]
        nzval[11] = 10.0 * y[34]
        nzval[12] = 10.0 * y[13]
        nzval[13] = 10.0 * y[48]
        nzval[14] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[15] = y[12]
        nzval[16] = y[51]
        nzval[17] = 0.03 * y[8]
        nzval[18] = 0.002
        nzval[19] = -0.0168
        nzval[20] = 10.0 * y[34]
        nzval[21] = 10.0 * y[18]
        nzval[22] = (y[68] * (y[7] + 25.641) - y[7] * y[68]) / ((y[7] + 25.641) * (y[7] + 25.641))
        nzval[23] = 10.0 * y[74]
        nzval[24] = 10.0 * y[71]
        nzval[25] = 10.0 * y[21]
        nzval[26] = 0.03 * y[4]
        nzval[27] = 0.03 * y[6]
        nzval[28] = -1e-05
        nzval[29] = (0.2 * (y[5] + y[23] + y[18] + y[50] + y[19] + y[49] + y[21] + y[44] + y[52] + y[35] + y[42] + y[55] + y[40]) * (y[9] + 0.1) - 0.2 * y[9] * (y[5] + y[23] + y[18] + y[50] + y[19] + y[49] + y[21] + y[44] + y[52] + y[35] + y[42] + y[55] + y[40])) / ((y[9] + 0.1) * (y[9] + 0.1))
        nzval[30] = (0.02 * (y[63] + y[69] + y[71] + y[78] + y[73] + y[72] + y[79]) * (y[9] + 0.1) - 0.02 * y[9] * (y[63] + y[69] + y[71] + y[78] + y[73] + y[72] + y[79])) / ((y[9] + 0.1) * (y[9] + 0.1))
        nzval[31] = 0.002
        nzval[32] = 0.12 * y[25]
        nzval[33] = y[32]
        nzval[34] = y[5]
        nzval[35] = 5.0 * y[63]
        nzval[36] = 5.0 * y[36]
        nzval[37] = y[19]
        nzval[38] = 10.0 * y[5]
        nzval[39] = 10.0 * y[63]
        nzval[40] = 10.0 * y[36]
        nzval[41] = 10.0 * y[19]
        nzval[42] = -0.0168
        nzval[43] = 0.002
        nzval[44] = (0.024 * (y[42] + y[40] + y[77]) * (y[15] + 0.01) - 0.024 * y[15] * (y[42] + y[40] + y[77])) / ((y[15] + 0.01) * (y[15] + 0.01))
        nzval[45] = 16.304 * y[28]
        nzval[46] = 15.625 * y[59]
        nzval[47] = 6.25 * y[60]
        nzval[48] = 9.375 * y[20]
        nzval[49] = 15.0 * y[68]
        nzval[50] = 15.0 * y[62]
        nzval[51] = -0.2
        nzval[52] = 0.5 * y[24]
        nzval[53] = 10.0 * y[7]
        nzval[54] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[55] = -0.2
        nzval[56] = 0.05
        nzval[57] = 10.0 * y[48]
        nzval[58] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[59] = 10.0 * y[13]
        nzval[60] = 10.0 * y[34]
        nzval[61] = y[12]
        nzval[62] = y[51]
        nzval[63] = -0.5
        nzval[64] = (2.0 * y[31] * (y[20] + 1.0) - 2.0 * y[20] * y[31]) / ((y[20] + 1.0) * (y[20] + 1.0))
        nzval[65] = 9.375 * y[16]
        nzval[66] = 9.375 * y[54]
        nzval[67] = 9.375 * y[37]
        nzval[68] = 9.375 * y[38]
        nzval[69] = -0.2
        nzval[70] = 0.05
        nzval[71] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[72] = -0.2
        nzval[73] = 10.0 * y[7]
        nzval[74] = -0.2
        nzval[75] = 0.05
        nzval[76] = y[64]
        nzval[77] = -0.2
        nzval[78] = -0.2
        nzval[79] = 1.0
        nzval[80] = 0.5 * y[24]
        nzval[81] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[82] = 0.5 * y[5]
        nzval[83] = 0.5 * y[18]
        nzval[84] = 0.5 * y[23]
        nzval[85] = 0.5 * y[50]
        nzval[86] = 0.5 * y[52]
        nzval[87] = 0.5 * y[35]
        nzval[88] = 0.5 * y[42]
        nzval[89] = 0.12 * y[10]
        nzval[90] = 60.0 * y[57]
        nzval[91] = 60.0 * y[65]
        nzval[92] = 60.0 * y[57]
        nzval[93] = 16.304 * y[16]
        nzval[94] = 16.304 * y[54]
        nzval[95] = 16.304 * y[61]
        nzval[96] = 3.0 * y[61] / (y[61] + 15.657)
        nzval[97] = 3.0 * y[54] / (y[54] + 15.657)
        nzval[98] = 3.0 * y[67] / (y[67] + 15.657)
        nzval[99] = 3.0 * y[38] / (y[38] + 15.657)
        nzval[100] = (2.0 * (y[50] + y[44] + y[78]) * (y[30] + 0.02) - 2.0 * y[30] * (y[50] + y[44] + y[78])) / ((y[30] + 0.02) * (y[30] + 0.02))
        nzval[101] = 2.0 * y[65] / (y[65] + 1.0)
        nzval[102] = 2.0 * y[20] / (y[20] + 1.0)
        nzval[103] = y[11]
        nzval[104] = -0.00027778
        nzval[105] = 10.0 * y[5]
        nzval[106] = 10.0 * y[7]
        nzval[107] = 0.005
        nzval[108] = 10.0 * y[63]
        nzval[109] = 10.0 * y[36]
        nzval[110] = 10.0 * y[19]
        nzval[111] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[112] = -0.2
        nzval[113] = y[64]
        nzval[114] = 0.5 * y[24]
        nzval[115] = 0.00042
        nzval[116] = 10.0 * y[13]
        nzval[117] = 10.0 * y[34]
        nzval[118] = 5.0 * y[12]
        nzval[119] = 5.0 * y[51]
        nzval[120] = 10.0 * y[48]
        nzval[121] = -0.6
        nzval[122] = 15.625 * y[59]
        nzval[123] = 6.25 * y[60]
        nzval[124] = 9.375 * y[20]
        nzval[125] = (3.0 * y[29] * (y[38] + 15.657) - 3.0 * y[38] * y[29]) / ((y[38] + 15.657) * (y[38] + 15.657))
        nzval[126] = -0.6
        nzval[127] = 15.625 * y[59]
        nzval[128] = 6.25 * y[60]
        nzval[129] = 9.375 * y[20]
        nzval[130] = 0.001
        nzval[131] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[132] = -0.2
        nzval[133] = 0.05
        nzval[134] = 0.024 * y[15] / (y[15] + 0.01)
        nzval[135] = -0.2
        nzval[136] = 0.001
        nzval[137] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[138] = -0.2
        nzval[139] = 0.024 * y[15] / (y[15] + 0.01)
        nzval[140] = 0.5 * y[24]
        nzval[141] = 0.001
        nzval[142] = -0.2
        nzval[143] = -0.2
        nzval[144] = 0.05
        nzval[145] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[146] = 2.0 * y[30] / (y[30] + 0.02)
        nzval[147] = -0.2
        nzval[148] = 0.001
        nzval[149] = 0.001
        nzval[150] = -0.2
        nzval[151] = 10.0 * y[5]
        nzval[152] = 10.0 * y[19]
        nzval[153] = 0.005
        nzval[154] = 10.0 * y[63]
        nzval[155] = 10.0 * y[36]
        nzval[156] = (y[68] * (y[48] + 25.641) - y[48] * y[68]) / ((y[48] + 25.641) * (y[48] + 25.641))
        nzval[157] = -0.2
        nzval[158] = 0.05
        nzval[159] = 1.0
        nzval[160] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[161] = -0.2
        nzval[162] = -0.2
        nzval[163] = -0.2
        nzval[164] = 0.5 * y[24]
        nzval[165] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[166] = 2.0 * y[30] / (y[30] + 0.02)
        nzval[167] = 0.005
        nzval[168] = y[5]
        nzval[169] = 5.0 * y[63]
        nzval[170] = 5.0 * y[36]
        nzval[171] = y[19]
        nzval[172] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[173] = -0.2
        nzval[174] = 1.0
        nzval[175] = 0.5 * y[24]
        nzval[176] = -0.01
        nzval[177] = 10.0 * y[57] / (y[57] + 1.0)
        nzval[178] = 10.0 * y[59] / (y[59] + 1.0)
        nzval[179] = 10.0 * y[60] / (y[60] + 1.0)
        nzval[180] = (3.0 * y[29] * (y[54] + 15.657) - 3.0 * y[54] * y[29]) / ((y[54] + 15.657) * (y[54] + 15.657))
        nzval[181] = 16.304 * y[28]
        nzval[182] = 15.625 * y[59]
        nzval[183] = 6.25 * y[60]
        nzval[184] = 9.375 * y[20]
        nzval[185] = 0.2 * y[9] / (y[9] + 0.1)
        nzval[186] = -0.2
        nzval[187] = 0.05
        nzval[188] = 1.0
        nzval[189] = -0.2
        nzval[190] = 0.001
        nzval[191] = 60.0 * y[26]
        nzval[192] = 60.0 * y[27]
        nzval[193] = 0.0001667
        nzval[194] = (10.0 * y[53] * (y[57] + 1.0) - 10.0 * y[57] * y[53]) / ((y[57] + 1.0) * (y[57] + 1.0))
        nzval[195] = 0.001
        nzval[196] = -0.5
        nzval[197] = (10.0 * y[53] * (y[59] + 1.0) - 10.0 * y[59] * y[53]) / ((y[59] + 1.0) * (y[59] + 1.0))
        nzval[198] = 15.625 * y[16]
        nzval[199] = 15.625 * y[54]
        nzval[200] = 15.625 * y[37]
        nzval[201] = 15.625 * y[38]
        nzval[202] = -0.5
        nzval[203] = (10.0 * y[53] * (y[60] + 1.0) - 10.0 * y[60] * y[53]) / ((y[60] + 1.0) * (y[60] + 1.0))
        nzval[204] = 6.25 * y[16]
        nzval[205] = 6.25 * y[54]
        nzval[206] = 6.25 * y[37]
        nzval[207] = 6.25 * y[38]
        nzval[208] = (3.0 * y[29] * (y[61] + 15.657) - 3.0 * y[61] * y[29]) / ((y[61] + 15.657) * (y[61] + 15.657))
        nzval[209] = 16.304 * y[28]
        nzval[210] = 10.0 * y[62] + 10.0 * y[62]
        nzval[211] = 15.0 * y[17]
        nzval[212] = 0.00063
        nzval[213] = 0.0022
        nzval[214] = 10.0 * y[13]
        nzval[215] = 10.0 * y[34]
        nzval[216] = 5.0 * y[12]
        nzval[217] = 5.0 * y[51]
        nzval[218] = 10.0 * y[48]
        nzval[219] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[220] = -0.002
        nzval[221] = y[35]
        nzval[222] = y[22]
        nzval[223] = y[72]
        nzval[224] = y[76]
        nzval[225] = 60.0 * y[27]
        nzval[226] = 0.0001166
        nzval[227] = (2.0 * y[31] * (y[65] + 1.0) - 2.0 * y[65] * y[31]) / ((y[65] + 1.0) * (y[65] + 1.0))
        nzval[228] = -6.4e-05
        nzval[229] = 1.0
        nzval[230] = (3.0 * y[29] * (y[67] + 15.657) - 3.0 * y[67] * y[29]) / ((y[67] + 15.657) * (y[67] + 15.657))
        nzval[231] = -0.6
        nzval[232] = 0.15
        nzval[233] = y[7] / (y[7] + 25.641)
        nzval[234] = y[4] / (y[4] + 25.641)
        nzval[235] = -0.075
        nzval[236] = y[48] / (y[48] + 25.641)
        nzval[237] = 15.0 * y[17]
        nzval[238] = -0.2
        nzval[239] = 0.1
        nzval[240] = 0.0022
        nzval[241] = 0.00063
        nzval[242] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[243] = -0.2
        nzval[244] = 0.1
        nzval[245] = 0.00042
        nzval[246] = -0.2
        nzval[247] = 0.0022
        nzval[248] = 10.0 * y[7]
        nzval[249] = 0.00063
        nzval[250] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[251] = -0.1
        nzval[252] = 0.0022
        nzval[253] = 0.00063
        nzval[254] = y[64]
        nzval[255] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[256] = -0.1
        nzval[257] = 2.0
        nzval[258] = 0.0022
        nzval[259] = 0.00063
        nzval[260] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[261] = -0.2
        nzval[262] = 0.00042
        nzval[263] = 10.0 * y[7]
        nzval[264] = -0.1
        nzval[265] = 2.0
        nzval[266] = 0.00042
        nzval[267] = -0.1
        nzval[268] = y[64]
        nzval[269] = 0.00042
        nzval[270] = 0.024 * y[15] / (y[15] + 0.01)
        nzval[271] = -0.2
        nzval[272] = 0.00042
        nzval[273] = 2.0 * y[30] / (y[30] + 0.02)
        nzval[274] = -0.2
        nzval[275] = 0.00063
        nzval[276] = -0.2
        nzval[277] = 0.0022
        nzval[278] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[279] = 0.00063
        nzval[280] = -0.2
        nzval[281] = 0.0022
        nzval[282] = 0.02 * y[9] / (y[9] + 0.1)
        nzval[283] = -0.2
        nzval[284] = -0.2
        nzval[285] = 0.00042
        nzval[286] = -2.0
        nzval[287] = 0.5
        nzval[288] = -2.0
        nzval[289] = 0.5
        nzval[290] = -2.0
        nzval[291] = 0.5
        nzval[292] = -2.0
        nzval[293] = 0.5
        nzval[294] = -0.8
        nzval[295] = 0.2
        nzval[296] = -0.8
        nzval[297] = 0.2
        nzval[298] = -0.8
        nzval[299] = 0.2
        nzval[300] = -0.8
        nzval[301] = 0.2
        nzval[302] = -1.2
        nzval[303] = 0.3
        nzval[304] = -1.2
        nzval[305] = 0.3
        nzval[306] = -1.2
        nzval[307] = 0.3
        nzval[308] = -1.2
        nzval[309] = 0.3
        nzval[310] = -0.24
        nzval[311] = 0.06
        nzval[312] = -0.24
        nzval[313] = 0.06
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

end # module _Model_BIOMD0000000049

load_BIOMD0000000049() = _Model_BIOMD0000000049.load()
