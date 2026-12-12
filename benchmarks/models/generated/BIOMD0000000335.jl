# Auto-generated from SBML by benchmarks/download_and_codegen_sbml.py
# Model: BIOMD0000000335 (Hockin2002 Blood Coagulation Cascade)
# SBML SHA-256: 1b58e1ad025a93f91898f14928747e1382d5fcca694307855e6207280b47517f

module _Model_BIOMD0000000335

using SparseArrays
using PersoODE: InPlaceFluxJacobian

const ID = "BIOMD0000000335"
const NAME = "Hockin2002 Blood Coagulation Cascade"
const DEFAULT_TSPAN = (0.0, 1000.0)
const SPECIES_NAMES = String["TF", "TF_VII", "VII", "TF_VIIa", "VIIa", "Xa", "IIa", "TF_VIIa_X", "X", "TF_VIIa_Xa", "IX", "TF_VIIa_IX", "IXa", "II", "VIII", "VIIIa", "IXa_VIIIa", "IXa_VIIIa_X", "VIIIa1_L", "VIIIa2", "V", "Va", "Xa_Va", "Xa_Va_II", "mIIa", "TFPI", "Xa_TFPI", "TF_VIIa_Xa_TFPI", "ATIII", "Xa_ATIII", "mIIa_ATIII", "IXa_ATIII", "IIa_ATIII", "TF_VIIa_ATIII"]

const N_STATES = 34
const N_RXNS = 31

const S_COLPTR = Int[
    1, 4, 7, 9, 11, 13, 16, 19, 22, 24, 26, 29, 32, 35, 40, 44,
    46, 49, 52, 54, 57, 60, 63, 66, 69, 72, 75, 78, 80, 83, 86, 89,
]
const S_ROWVAL = Int[
    1, 2, 3, 1, 4, 5, 3, 5, 3, 5, 3, 5, 4, 8, 9, 4,
    6, 10, 4, 11, 12, 7, 14, 15, 16, 13, 16, 17, 9, 17, 18, 16,
    19, 20, 9, 13, 18, 19, 20, 13, 17, 19, 20, 21, 22, 6, 22, 23,
    14, 23, 24, 7, 25, 6, 26, 27, 10, 26, 28, 4, 27, 28, 6, 29,
    30, 25, 29, 31, 13, 29, 32, 7, 29, 33, 4, 29, 34, 8, 10, 4,
    12, 13, 6, 17, 18, 23, 24, 25,
]
const S_NZVAL = Float64[
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    1.0, 1.0, 1.0, 1.0, -1.0, 1.0, 1.0, 1.0,
    -1.0, 1.0, 1.0, -1.0, 1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, 1.0, -1.0, -1.0, -1.0, 1.0,
    -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0,
    1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -1.0,
    -1.0, 1.0, -1.0, -1.0, 1.0, -1.0, 1.0, 1.0,
    -1.0, 1.0, 1.0, 1.0, -1.0, 1.0, -1.0, 1.0,
]

const Y0 = Float64[
    2.5e-11, 0.0, 1e-08, 0.0, 1e-10, 0.0, 0.0, 0.0,
    1.6e-07, 0.0, 9e-08, 0.0, 0.0, 1.4e-06, 7e-10, 0.0,
    0.0, 0.0, 0.0, 0.0, 2e-08, 0.0, 0.0, 0.0,
    0.0, 2.5e-09, 0.0, 0.0, 3.4e-06, 0.0, 0.0, 0.0,
    0.0, 0.0,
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
]

const DEPENDENCIES = reshape(Bool[
    true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    true, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true,
    false, false, true, true, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, true, false, false, false, false, true, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, true, false, true, false, false, false, false, false, false, false, true, false, false, true, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, true, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, true, false, false, false, false, false, false, false, false, false, false, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, true, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, false, false, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, true, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, false,
    false, false, false, false, false, false, false, true, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, false, false, false, false, true,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, true, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, true, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, true, true, true, true, true, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false,
    false, false, false, false, false, false, false, false, false, false, false, false, false, false,
], 31, 34)

const POOLS = reshape(Float64[
    0.2766278914314477, 0.5088805582084238, -0.6681830014685006, -0.7943615808923469, -0.004127814148354645, 0.06419201955617106, -0.9639125558814008, -0.12656128845488898,
    0.1988886606048574, -0.5897672245935955, 0.49053942978168846, 0.5644249298876517, 0.06398837961799354, 0.12275573154082177, 0.10687470075025059, -0.28801847317688833,
    0.036087444118598974, -0.03969605526211663, 0.16020524521867618, -0.40282845715687954, 0.2139115383502406, 0.05554437167922781, 0.7321713810864943, 0.9171173124331686,
    0.11100251489860523, -0.3522104927330594, 0.9999999999999997, 0.08686523319277238, -0.03868341538618126, 0.18693876743671617, 0.49053942978168874, 0.5644249298876519,
    0.0639883796179932, 0.12275573154082187, 0.10687470075025059, -0.2880184731768882, 0.03608744411859874, -0.039696055262116635, 0.1602052452186765, -0.40282845715687954,
    0.2139115383502404, 0.055544371679227635, 0.7321713810864944, 0.9171173124331689, 0.11100251489860523, -0.35221049273305943, 1.0, 0.08686523319277242,
    -0.03868341538618143, 0.1869387674367164, -0.1251238193221213, 0.08339460605483907, -0.1602666161981656, -0.3690538016711289, -0.2411985294408225, -0.6810323539344215,
    0.03911130492544762, 0.1316414397708098, -0.2544955767755929, 0.5528659586376787, 0.00428723594882619, -0.28240121513491456, -0.36497041543623004, 0.13943382098661591,
    1.0, -0.5285627979859381, 0.026970313746775755, 0.0685328041254637, 0.23726328124112894, 0.01813978423464535, 0.36541561045956683, 0.6478195359424909,
    -0.09627823658017232, -0.2462980701303073, -0.13432382869057202, -0.9690508271113102, 0.07519874904404647, 0.0919453845086931, -0.09429033155691688, 0.15003750148079936,
    -0.12512381932212135, 0.08339460605483867, -0.1602666161981657, -0.3690538016711286, -0.24119852944082285, -0.6810323539344212, 0.039111304925447545, 0.13164143977080997,
    -0.2544955767755929, 0.5528659586376791, 0.36541561045956716, 0.6478195359424906, -0.09627823658017194, -0.24629807013030755, -0.13432382869057147, -0.9690508271113099,
    0.0751987490440461, 0.09194538450869322, -0.09429033155691667, 0.15003750148079917, -0.5739217936274903, 0.43557507011234864, 0.44717903477864185, -0.2604646935602206,
    0.6380235253255546, 0.1388489766575786, -0.0685440551138782, -0.19983178434575005, 0.02646139975481099, 0.09104382355377234, -0.08338236384580186, 1.0,
    0.5111674143966353, -0.1377089620193987, 0.7448982260758046, -0.1491694965193095, -0.03245661099527974, -0.23952783960786672, 0.1866666449734873, -0.3117846336031071,
    -0.5739217936274907, 0.4355750701123474, 0.44717903477864174, -0.26046469356022073, 0.6380235253255546, 0.13884897665757884, -0.06854405511387847, -0.19983178434574994,
    0.026461399754811037, 0.09104382355377225, 0.004287235948826329, -0.2824012151349145, -0.36497041543622943, 0.1394338209866163, 0.9999999999999996, -0.5285627979859379,
    0.026970313746775325, 0.06853280412546374, 0.23726328124112855, 0.018139784234645264, 0.3549810762793251, -0.5576761935491488, 0.5528209652213587, 0.1986578332416952,
    -0.3356435117880356, -0.4200935503487765, -0.7348635975951537, 0.2635963971959819, 0.16827013148464992, -0.2074577508839783, 0.35498107627932535, -0.5576761935491487,
    0.5528209652213586, 0.19865783324169528, -0.33564351178803625, -0.42009355034877705, -0.7348635975951537, 0.2635963971959815, 0.16827013148464992, -0.2074577508839785,
    -0.21894071734816486, -0.12210112343680117, 1.0, -0.06180686031852565, 0.3023800135375177, -0.2812445736911983, -0.803407652709032, 0.06376461285023152,
    0.1947315312394611, -0.11641392733020609, -0.3440645366702864, -0.03870651738196243, 0.8397333838018346, -0.43086066198965456, 0.06118148409669495, -0.9622769276256192,
    -0.7642963477835848, 0.19540605262104138, -0.059764045536131905, 0.43645203130747257, -0.028001392852249857, 0.10860977095734249, 0.11447356964483457, 0.30026884820068866,
    -0.7045331890401578, 0.07666462554636327, -0.3479253288868932, 0.640332936116157, 1.0, 0.6098974597331539, 0.38298246913157524, -0.6662859645064911,
    0.43834739557652425, -0.1016110149589938, 0.368889677252121, -0.4967581758951404, -0.38693826870826087, -0.3767365389201758, -0.8317298685153504, -0.8173552106171328,
    0.1663123795842866, 0.21736183711659082, -0.0010579391044171374, 0.999999999999999, -0.0741736845254505, 0.5487741208309599, -0.646636132631036, -0.5706161582485062,
    -0.0487991263670083, 0.25404183449359, 0.16631237958428668, 0.21736183711659054, -0.0010579391044167965, 1.0, -0.07417368452545024, 0.5487741208309594,
    -0.6466361326310364, -0.5706161582485062, -0.04879912636700809, 0.25404183449359047, 0.04118856026216546, 0.3007564431714298, -0.16132455530258233, 0.6309461983288708,
    -0.3153722139662732, -0.13225823310346219, -0.6075248277055882, -0.4389747184776965, -0.30329470314260126, 0.8069077931312695, 0.04547579621099137, 0.01835522803651543,
    -0.5262949707388126, 0.7703800193154862, 0.6846277860337265, -0.6608210310893997, -0.580554513958813, -0.370441914352233, -0.06603142190147297, 0.8250475773659147,
    0.004287235948826449, -0.28240121513491445, -0.3649704154362299, 0.13943382098661533, 0.9999999999999997, -0.5285627979859379, 0.026970313746775665, 0.06853280412546366,
    0.23726328124112822, 0.01813978423464528, -0.0961662753704552, 0.0848087473404361, -0.017957251928616216, 0.6253802256168612, 0.523367000442784, 1.0,
    -0.3692556404654076, 0.8683585602291906, -0.26914395122142504, -0.2967244627953629, -0.22129009469257635, 0.16820335339527506, -0.17822386812678215, 0.2563264239457327,
    0.28216847100196096, 0.3189676460655787, -0.33014433553996064, 1.0, -0.5236395279970177, 0.25614149584231555, 0.2692493350891121, 0.732628283282927,
    -0.11423548850878866, 0.3790821554865544, 0.38904317175221187, 0.03094917288869043, -0.29405689142136193, 0.960303944737884, -0.3634342827783418, -0.1466869613145641,
    0.5094605702183117, -0.16991261279611106, 0.27035334586870846, -0.45258910963352866, -0.053639998869261386, 0.8114566381362011, 0.018094398261403646, -0.005131903288432942,
    -0.07527166835791942, 0.4471340413623213, 0.3843367508961907, -0.08651800674127223, 0.11008672967054252, -0.8216429113046578, -0.2948385283100835, 0.13042428420177918,
    0.057205703186850566, 0.12650953648237698, -0.32976724513351235, 1.0, 0.5137478061671384, -0.45231382793102554, -0.09461706956752106, -0.3131552886469133,
    0.9463600011307387, 0.28289384015026325, 0.045064712008179415, 0.0634009008370307, 0.16199161288320912, 0.4652738255969665, -0.06446122340917909, 0.2656624573162355,
    0.71753238064735, -0.7130538031937491, 0.584383526456293, 0.95030561479378, -0.050449656852475384, -0.2049636876341828, -0.04881026860310834, 0.5381778649160935,
    0.5137478061671378, -0.45231382793102515, -0.0946170695675212, -0.31315528864691256, 0.946360001130739, 0.28289384015026275, 0.04506471200817931, 0.0634009008370308,
    0.16199161288320918, 0.4652738255969669, 1.0, 0.39451231709154044, 0.33434172548670227, -0.32983337809270646, 0.053234701880989235, 0.523438164959313,
    0.054181842380003196, -0.04482795855054977, 0.08493357686075693, 0.04430558420544175,
], 10, 34)

const G_COLPTR = Int[
    1, 3, 4, 8, 15, 16, 22, 26, 28, 30, 32, 33, 35, 37, 39, 40,
    42, 45, 48, 49, 50, 51, 52, 55, 57, 59, 61, 63, 64, 69, 69, 69,
    69, 69, 69,
]
const G_ROWVAL = Int[
    1, 2, 1, 1, 3, 4, 5, 2, 3, 6, 7, 8, 22, 27, 2, 4,
    7, 9, 17, 20, 23, 5, 10, 16, 26, 6, 28, 6, 12, 7, 21, 8,
    8, 29, 11, 25, 9, 18, 10, 11, 13, 11, 12, 15, 12, 14, 30, 13,
    13, 16, 17, 17, 18, 19, 18, 31, 19, 24, 20, 21, 20, 22, 21, 23,
    24, 25, 26, 27,
]
const G_NNZ = 68

function flux!(v::AbstractVector, y::AbstractVector)
    @inbounds begin
        v[1] = 3200000.0 * y[1] * y[3] - 0.0031 * y[2]
        v[2] = 23000000.0 * y[1] * y[5] - 0.0031 * y[4]
        v[3] = 440000.0 * y[4] * y[3]
        v[4] = 13000000.0 * y[6] * y[3]
        v[5] = 23000.0 * y[7] * y[3]
        v[6] = 25000000.0 * y[4] * y[9] - 1.05 * y[8]
        v[7] = 22000000.0 * y[4] * y[6] - 19.0 * y[10]
        v[8] = 10000000.0 * y[4] * y[11] - 2.4 * y[12]
        v[9] = 7500.0 * y[6] * y[14]
        v[10] = 20000000.0 * y[7] * y[15]
        v[11] = 10000000.0 * y[13] * y[16] - 0.005 * y[17]
        v[12] = 100000000.0 * y[17] * y[9] - 0.001 * y[18]
        v[13] = 0.006 * y[16] - 22000.0 * y[19] * y[20]
        v[14] = 0.001 * y[18]
        v[15] = 0.001 * y[17]
        v[16] = 20000000.0 * y[7] * y[21]
        v[17] = 400000000.0 * y[6] * y[22] - 0.2 * y[23]
        v[18] = 100000000.0 * y[23] * y[14] - 103.0 * y[24]
        v[19] = 15000000.0 * y[25] * y[23]
        v[20] = 900000.0 * y[6] * y[26] - 0.00036 * y[27]
        v[21] = 320000000.0 * y[10] * y[26] - 0.00011 * y[28]
        v[22] = 50000000.0 * y[4] * y[27]
        v[23] = 1500.0 * y[6] * y[29]
        v[24] = 7100.0 * y[25] * y[29]
        v[25] = 490.0 * y[13] * y[29]
        v[26] = 7100.0 * y[7] * y[29]
        v[27] = 230.0 * y[4] * y[29]
        v[28] = 6.0 * y[8]
        v[29] = 1.8 * y[12]
        v[30] = 8.2 * y[18]
        v[31] = 63.5 * y[24]
    end
    return v
end

function update_G!(G::SparseMatrixCSC{Float64, Int}, y::AbstractVector)
    nzval = G.nzval
    @inbounds begin
        nzval[1] = 3200000.0 * y[3]
        nzval[2] = 23000000.0 * y[5]
        nzval[3] = -0.0031
        nzval[4] = 3200000.0 * y[1]
        nzval[5] = 440000.0 * y[4]
        nzval[6] = 13000000.0 * y[6]
        nzval[7] = 23000.0 * y[7]
        nzval[8] = -0.0031
        nzval[9] = 440000.0 * y[3]
        nzval[10] = 25000000.0 * y[9]
        nzval[11] = 22000000.0 * y[6]
        nzval[12] = 10000000.0 * y[11]
        nzval[13] = 50000000.0 * y[27]
        nzval[14] = 230.0 * y[29]
        nzval[15] = 23000000.0 * y[1]
        nzval[16] = 13000000.0 * y[3]
        nzval[17] = 22000000.0 * y[4]
        nzval[18] = 7500.0 * y[14]
        nzval[19] = 400000000.0 * y[22]
        nzval[20] = 900000.0 * y[26]
        nzval[21] = 1500.0 * y[29]
        nzval[22] = 23000.0 * y[3]
        nzval[23] = 20000000.0 * y[15]
        nzval[24] = 20000000.0 * y[21]
        nzval[25] = 7100.0 * y[29]
        nzval[26] = -1.05
        nzval[27] = 6.0
        nzval[28] = 25000000.0 * y[4]
        nzval[29] = 100000000.0 * y[17]
        nzval[30] = -19.0
        nzval[31] = 320000000.0 * y[26]
        nzval[32] = 10000000.0 * y[4]
        nzval[33] = -2.4
        nzval[34] = 1.8
        nzval[35] = 10000000.0 * y[16]
        nzval[36] = 490.0 * y[29]
        nzval[37] = 7500.0 * y[6]
        nzval[38] = 100000000.0 * y[23]
        nzval[39] = 20000000.0 * y[7]
        nzval[40] = 10000000.0 * y[13]
        nzval[41] = 0.006
        nzval[42] = -0.005
        nzval[43] = 100000000.0 * y[9]
        nzval[44] = 0.001
        nzval[45] = -0.001
        nzval[46] = 0.001
        nzval[47] = 8.2
        nzval[48] = -(22000.0 * y[20])
        nzval[49] = -(22000.0 * y[19])
        nzval[50] = 20000000.0 * y[7]
        nzval[51] = 400000000.0 * y[6]
        nzval[52] = -0.2
        nzval[53] = 100000000.0 * y[14]
        nzval[54] = 15000000.0 * y[25]
        nzval[55] = -103.0
        nzval[56] = 63.5
        nzval[57] = 15000000.0 * y[23]
        nzval[58] = 7100.0 * y[29]
        nzval[59] = 900000.0 * y[6]
        nzval[60] = 320000000.0 * y[10]
        nzval[61] = -0.00036
        nzval[62] = 50000000.0 * y[4]
        nzval[63] = -0.00011
        nzval[64] = 1500.0 * y[6]
        nzval[65] = 7100.0 * y[25]
        nzval[66] = 490.0 * y[13]
        nzval[67] = 7100.0 * y[7]
        nzval[68] = 230.0 * y[4]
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

end # module _Model_BIOMD0000000335

load_BIOMD0000000335() = _Model_BIOMD0000000335.load()
