#!/usr/bin/env python3
"""Download curated BioModels SBML models and compile them to zero-allocation Julia modules.

Generates:
  - benchmarks/models/sbml/<ID>.xml
  - benchmarks/models/generated/<ID>.jl
  - benchmarks/models/manifest.json
"""

from __future__ import annotations

import argparse
import cmath
from dataclasses import dataclass
from datetime import datetime, timezone
import hashlib
import json
import math
from pathlib import Path
import urllib.request
from typing import Callable

import libsbml as sb
import numpy as np
from scipy.linalg import null_space


MODELS: list[tuple[str, str, tuple[float, float]]] = [
    ("BIOMD0000000061", "Hynne2001 Yeast Glycolysis", (0.0, 10.0)),
    ("BIOMD0000000070", "Holzhutter2004 Human Erythrocyte Metabolism", (0.0, 100.0)),
    ("BIOMD0000000335", "Hockin2002 Blood Coagulation Cascade", (0.0, 1000.0)),
    ("BIOMD0000000049", "Sasagawa2005 EGF/NGF-MAPK Signaling", (0.0, 1800.0)),
    ("BIOMD0000000667", "Hornberg2005 EGFR-MAPK Signaling", (0.0, 3600.0)),
    ("BIOMD0000000175", "Birtwistle2007 ErbB Signaling", (0.0, 1800.0)),
    ("BIOMD0000000205", "Ung2008 EGFR Endocytosis", (0.0, 3600.0)),
]

BASE_DIR = Path(__file__).resolve().parent
MODELS_DIR = BASE_DIR / "models"
SBML_DIR = MODELS_DIR / "sbml"
GENERATED_DIR = MODELS_DIR / "generated"
MANIFEST_PATH = MODELS_DIR / "manifest.json"


class UnsupportedSBML(ValueError):
    pass


# ---------------------------------------------------------------------------
# Symbolic AST and algebraic simplification
# ---------------------------------------------------------------------------

class ASTNode:
    pass


@dataclass(frozen=True)
class Num(ASTNode):
    value: float
    is_int: bool = False


@dataclass(frozen=True)
class Var(ASTNode):
    idx: int  # 1-based Julia state index


@dataclass(frozen=True)
class Time(ASTNode):
    pass


@dataclass(frozen=True)
class Neg(ASTNode):
    arg: ASTNode


@dataclass(frozen=True)
class Add(ASTNode):
    args: tuple[ASTNode, ...]


@dataclass(frozen=True)
class Sub(ASTNode):
    left: ASTNode
    right: ASTNode


@dataclass(frozen=True)
class Mul(ASTNode):
    args: tuple[ASTNode, ...]


@dataclass(frozen=True)
class Div(ASTNode):
    left: ASTNode
    right: ASTNode


@dataclass(frozen=True)
class Pow(ASTNode):
    base: ASTNode
    exp: ASTNode


@dataclass(frozen=True)
class Func(ASTNode):
    op: str
    arg: ASTNode


def is_zero(node: ASTNode) -> bool:
    return isinstance(node, Num) and node.value == 0.0


def is_one(node: ASTNode) -> bool:
    return isinstance(node, Num) and node.value == 1.0


def is_neg_one(node: ASTNode) -> bool:
    return isinstance(node, Num) and node.value == -1.0


def make_num(value: float, is_int: bool = False) -> Num:
    v = float(value)
    if not math.isfinite(v):
        raise UnsupportedSBML(f"Non-finite numeric value: {value}")
    if v == 0.0:
        v = 0.0  # normalize -0.0
    if is_int and abs(v) <= 1000 and float(int(round(v))) == v:
        return Num(float(int(round(v))), True)
    return Num(v, False)


def make_neg(arg: ASTNode) -> ASTNode:
    if isinstance(arg, Num):
        return make_num(-arg.value, arg.is_int)
    if isinstance(arg, Neg):
        return arg.arg
    return Neg(arg)


def make_add(args: list[ASTNode] | tuple[ASTNode, ...]) -> ASTNode:
    flat: list[ASTNode] = []
    const_sum = 0.0
    for a in args:
        if isinstance(a, Add):
            for sub in a.args:
                if isinstance(sub, Num):
                    const_sum += sub.value
                else:
                    flat.append(sub)
        elif isinstance(a, Num):
            const_sum += a.value
        else:
            flat.append(a)
    if const_sum != 0.0:
        flat.append(make_num(const_sum))
    if not flat:
        return Num(0.0)
    if len(flat) == 1:
        return flat[0]
    return Add(tuple(flat))


def make_sub(left: ASTNode, right: ASTNode) -> ASTNode:
    if is_zero(right):
        return left
    if is_zero(left):
        return make_neg(right)
    if isinstance(left, Num) and isinstance(right, Num):
        return make_num(left.value - right.value)
    if isinstance(right, Num) and right.value < 0.0:
        return make_add([left, make_num(-right.value)])
    if isinstance(right, Neg):
        return make_add([left, right.arg])
    return Sub(left, right)


def make_mul(args: list[ASTNode] | tuple[ASTNode, ...]) -> ASTNode:
    flat: list[ASTNode] = []
    const_prod = 1.0
    for a in args:
        if isinstance(a, Mul):
            for sub in a.args:
                if isinstance(sub, Num):
                    if sub.value == 0.0:
                        return Num(0.0)
                    const_prod *= sub.value
                else:
                    flat.append(sub)
        elif isinstance(a, Num):
            if a.value == 0.0:
                return Num(0.0)
            const_prod *= a.value
        else:
            flat.append(a)
    if not flat:
        return make_num(const_prod)
    if const_prod == -1.0 and len(flat) == 1:
        return make_neg(flat[0])
    if const_prod != 1.0:
        flat.insert(0, make_num(const_prod))
    if len(flat) == 1:
        return flat[0]
    return Mul(tuple(flat))


def make_div(left: ASTNode, right: ASTNode) -> ASTNode:
    if is_zero(left):
        return Num(0.0)
    if is_one(right):
        return left
    if is_neg_one(right):
        return make_neg(left)
    if isinstance(left, Num) and isinstance(right, Num):
        return make_num(left.value / right.value)
    return Div(left, right)


def make_pow(base: ASTNode, exp: ASTNode) -> ASTNode:
    if is_zero(exp):
        return Num(1.0)
    if is_one(exp):
        return base
    if is_zero(base) and isinstance(exp, Num) and exp.value > 0.0:
        return Num(0.0)
    if isinstance(base, Num) and isinstance(exp, Num):
        return make_num(base.value ** exp.value)
    if isinstance(exp, Num) and abs(exp.value) <= 100 and float(int(round(exp.value))) == exp.value:
        exp = Num(float(int(round(exp.value))), True)
    return Pow(base, exp)


def make_func(op: str, arg: ASTNode) -> ASTNode:
    if isinstance(arg, Num):
        v = arg.value
        if op == "exp":
            return make_num(math.exp(v))
        if op == "log":
            return make_num(math.log(v))
        if op == "log10":
            return make_num(math.log10(v))
        if op == "sqrt":
            return make_num(math.sqrt(v))
        if op == "abs":
            return make_num(abs(v))
        if op == "sign":
            return make_num(1.0 if v > 0 else (-1.0 if v < 0 else 0.0))
    return Func(op, arg)


def free_vars(node: ASTNode) -> set[int]:
    if isinstance(node, Var):
        return {node.idx}
    if isinstance(node, (Num, Time)):
        return set()
    if isinstance(node, (Neg, Func)):
        return free_vars(node.arg)
    if isinstance(node, (Add, Mul)):
        out: set[int] = set()
        for a in node.args:
            out |= free_vars(a)
        return out
    if isinstance(node, (Sub, Div)):
        return free_vars(node.left) | free_vars(node.right)
    if isinstance(node, Pow):
        return free_vars(node.base) | free_vars(node.exp)
    raise TypeError(f"Unknown ASTNode: {type(node)}")


# ---------------------------------------------------------------------------
# Forward-mode symbolic differentiation
# ---------------------------------------------------------------------------

def deriv(node: ASTNode, var_idx: int) -> ASTNode:
    if var_idx not in free_vars(node):
        return Num(0.0)
    if isinstance(node, Var):
        return Num(1.0) if node.idx == var_idx else Num(0.0)
    if isinstance(node, (Num, Time)):
        return Num(0.0)
    if isinstance(node, Neg):
        return make_neg(deriv(node.arg, var_idx))
    if isinstance(node, Add):
        return make_add([deriv(a, var_idx) for a in node.args])
    if isinstance(node, Sub):
        return make_sub(deriv(node.left, var_idx), deriv(node.right, var_idx))
    if isinstance(node, Mul):
        terms: list[ASTNode] = []
        for k, ak in enumerate(node.args):
            dak = deriv(ak, var_idx)
            if not is_zero(dak):
                factors = [node.args[i] for i in range(len(node.args)) if i != k] + [dak]
                terms.append(make_mul(factors))
        return make_add(terms)
    if isinstance(node, Div):
        da = deriv(node.left, var_idx)
        db = deriv(node.right, var_idx)
        if is_zero(da) and is_zero(db):
            return Num(0.0)
        if is_zero(db):
            return make_div(da, node.right)
        if is_zero(da):
            return make_div(
                make_neg(make_mul([node.left, db])),
                make_mul([node.right, node.right]),
            )
        return make_div(
            make_sub(make_mul([da, node.right]), make_mul([node.left, db])),
            make_mul([node.right, node.right]),
        )
    if isinstance(node, Pow):
        dbase = deriv(node.base, var_idx)
        dexp = deriv(node.exp, var_idx)
        if is_zero(dbase) and is_zero(dexp):
            return Num(0.0)
        if is_zero(dexp):
            if isinstance(node.exp, Num):
                if node.exp.value == 0.0:
                    return Num(0.0)
                if node.exp.value == 1.0:
                    return dbase
                new_exp = make_num(node.exp.value - 1.0, is_int=node.exp.is_int)
                return make_mul([node.exp, make_pow(node.base, new_exp), dbase])
            new_exp = make_sub(node.exp, Num(1.0))
            return make_mul([node.exp, make_pow(node.base, new_exp), dbase])
        if is_zero(dbase):
            return make_mul([node, make_func("log", node.base), dexp])
        return make_mul([
            node,
            make_add([
                make_mul([dexp, make_func("log", node.base)]),
                make_div(make_mul([node.exp, dbase]), node.base),
            ]),
        ])
    if isinstance(node, Func):
        da = deriv(node.arg, var_idx)
        if is_zero(da):
            return Num(0.0)
        if node.op == "exp":
            return make_mul([node, da])
        if node.op == "log":
            return make_div(da, node.arg)
        if node.op == "log10":
            return make_div(da, make_mul([node.arg, make_num(math.log(10.0))]))
        if node.op == "sqrt":
            return make_div(da, make_mul([make_num(2.0), node]))
        if node.op == "abs":
            return make_mul([make_func("sign", node.arg), da])
        raise UnsupportedSBML(f"Unsupported function derivative: {node.op}")
    raise TypeError(f"Unknown ASTNode: {type(node)}")


# ---------------------------------------------------------------------------
# Code emission & Python evaluation
# ---------------------------------------------------------------------------

def _prec(node: ASTNode) -> int:
    if isinstance(node, Num):
        return 30 if node.value < 0.0 else 100
    if isinstance(node, (Var, Time, Func)):
        return 100
    if isinstance(node, Pow):
        return 40
    if isinstance(node, Neg):
        return 30
    if isinstance(node, (Mul, Div)):
        return 20
    if isinstance(node, (Add, Sub)):
        return 10
    raise TypeError(f"Unknown ASTNode: {type(node)}")


def to_julia(node: ASTNode) -> str:
    if isinstance(node, Num):
        if node.is_int:
            return str(int(round(node.value)))
        return repr(float(node.value))
    if isinstance(node, Var):
        return f"y[{node.idx}]"
    if isinstance(node, Time):
        return "t"
    if isinstance(node, Func):
        return f"{node.op}({to_julia(node.arg)})"
    if isinstance(node, Neg):
        inner = to_julia(node.arg)
        if _prec(node.arg) < 30 or (isinstance(node.arg, Num) and node.arg.value < 0.0):
            return f"-({inner})"
        return f"-{inner}"
    if isinstance(node, Pow):
        b_str = to_julia(node.base)
        if _prec(node.base) <= 40:
            b_str = f"({b_str})"
        e_str = to_julia(node.exp)
        if _prec(node.exp) <= 40:
            e_str = f"({e_str})"
        return f"{b_str}^{e_str}"
    if isinstance(node, Mul):
        parts: list[str] = []
        for a in node.args:
            s = to_julia(a)
            if _prec(a) < 20 or isinstance(a, Div):
                s = f"({s})"
            parts.append(s)
        return " * ".join(parts)
    if isinstance(node, Div):
        l_str = to_julia(node.left)
        if _prec(node.left) < 20:
            l_str = f"({l_str})"
        r_str = to_julia(node.right)
        if _prec(node.right) <= 20:
            r_str = f"({r_str})"
        return f"{l_str} / {r_str}"
    if isinstance(node, Add):
        parts = []
        for idx, a in enumerate(node.args):
            s = to_julia(a)
            if idx > 0 and (_prec(a) < 10 or isinstance(a, Neg) or (isinstance(a, Num) and a.value < 0.0)):
                s = f"({s})"
            parts.append(s)
        return " + ".join(parts)
    if isinstance(node, Sub):
        l_str = to_julia(node.left)
        if _prec(node.left) < 10:
            l_str = f"({l_str})"
        r_str = to_julia(node.right)
        if _prec(node.right) <= 10 or isinstance(node.right, Neg) or (isinstance(node.right, Num) and node.right.value < 0.0):
            r_str = f"({r_str})"
        return f"{l_str} - {r_str}"
    raise TypeError(f"Unknown ASTNode: {type(node)}")


def eval_ast(node: ASTNode, y: np.ndarray | list, t: float = 0.0):
    if isinstance(node, Num):
        return int(round(node.value)) if node.is_int else float(node.value)
    if isinstance(node, Var):
        return y[node.idx - 1]
    if isinstance(node, Time):
        return t
    if isinstance(node, Neg):
        return -eval_ast(node.arg, y, t)
    if isinstance(node, Add):
        acc = eval_ast(node.args[0], y, t)
        for a in node.args[1:]:
            acc = acc + eval_ast(a, y, t)
        return acc
    if isinstance(node, Sub):
        return eval_ast(node.left, y, t) - eval_ast(node.right, y, t)
    if isinstance(node, Mul):
        acc = eval_ast(node.args[0], y, t)
        for a in node.args[1:]:
            acc = acc * eval_ast(a, y, t)
        return acc
    if isinstance(node, Div):
        return eval_ast(node.left, y, t) / eval_ast(node.right, y, t)
    if isinstance(node, Pow):
        return eval_ast(node.base, y, t) ** eval_ast(node.exp, y, t)
    if isinstance(node, Func):
        val = eval_ast(node.arg, y, t)
        is_c = isinstance(val, complex)
        mod = cmath if is_c else math
        if node.op == "exp":
            return mod.exp(val)
        if node.op == "log":
            return mod.log(val)
        if node.op == "log10":
            return mod.log10(val)
        if node.op == "sqrt":
            return mod.sqrt(val)
        if node.op == "abs":
            if is_c:
                raise UnsupportedSBML("abs is not holomorphic for complex-step evaluation")
            return abs(val)
        if node.op == "sign":
            if is_c:
                raise UnsupportedSBML("sign is not holomorphic for complex-step evaluation")
            return 1.0 if val > 0 else (-1.0 if val < 0 else 0.0)
        raise UnsupportedSBML(f"Unsupported function: {node.op}")
    raise TypeError(f"Unknown ASTNode: {type(node)}")


# ---------------------------------------------------------------------------
# SBML Parser
# ---------------------------------------------------------------------------

def _initial_concentration(m: sb.Model, s: sb.Species) -> float:
    if s.isSetInitialConcentration():
        val = float(s.getInitialConcentration())
    elif s.isSetInitialAmount():
        comp = m.getCompartment(s.getCompartment())
        val = float(s.getInitialAmount()) / float(comp.getSize())
    else:
        raise UnsupportedSBML(f"Missing initial value for species {s.id}")
    if not math.isfinite(val) or val < 0.0:
        raise UnsupportedSBML(f"Invalid initial value {val} for species {s.id}")
    return val


def parse_sbml_to_ir(xml_path: Path, model_id: str, curated_name: str, default_tspan: tuple[float, float]):
    doc = sb.readSBML(str(xml_path))
    errors = [
        doc.getError(i).getMessage()
        for i in range(doc.getNumErrors())
        if doc.getError(i).getSeverity() >= sb.LIBSBML_SEV_ERROR
    ]
    if errors:
        raise UnsupportedSBML("; ".join(errors))
    m = doc.getModel()
    if m is None:
        raise UnsupportedSBML(f"Missing model in {xml_path}")

    for i in range(m.getNumPlugins()):
        pkg = m.getPlugin(i).getPackageName()
        if pkg not in {"layout", "render"}:
            raise UnsupportedSBML(f"Unsupported SBML package: {pkg}")
    if m.getNumEvents() or m.getNumInitialAssignments() or m.isSetConversionFactor():
        raise UnsupportedSBML("Events, initial assignments, or model conversion factors not supported")

    rules = {r.getVariable(): r.getMath() for r in m.getListOfRules() if r.isAssignment()}
    if len(rules) != m.getNumRules():
        raise UnsupportedSBML("Rate or algebraic rules are not supported")

    for c in m.getListOfCompartments():
        if not c.getConstant() or c.id in rules or not (c.getSize() > 0.0):
            raise UnsupportedSBML(f"Non-constant or non-positive compartment: {c.id}")

    for s in m.getListOfSpecies():
        if s.isSetConversionFactor():
            raise UnsupportedSBML(f"Species conversion factor not supported: {s.id}")

    species_objs = [
        s for s in m.getListOfSpecies()
        if not s.getBoundaryCondition() and not s.getConstant() and s.id not in rules
    ]
    species_ids = [s.id for s in species_objs]
    species_idx = {sid: i for i, sid in enumerate(species_ids)}
    n_states = len(species_ids)

    y0 = np.array([_initial_concentration(m, s) for s in species_objs], dtype=np.float64)
    volumes = np.array(
        [float(m.getCompartment(s.getCompartment()).getSize()) for s in species_objs],
        dtype=np.float64,
    )

    constants: dict[str, float] = {}
    for p in m.getListOfParameters():
        if p.id not in rules:
            constants[p.id] = float(p.getValue())
    for c in m.getListOfCompartments():
        if c.id not in rules:
            constants[c.id] = float(c.getSize())
    for s in m.getListOfSpecies():
        if s.id not in rules and s.id not in species_idx:
            constants[s.id] = _initial_concentration(m, s)

    global_symbols: dict[str, ASTNode] = {k: make_num(v) for k, v in constants.items()}
    for i, sid in enumerate(species_ids):
        global_symbols[sid] = Var(i + 1)

    functions = {f.id: f for f in m.getListOfFunctionDefinitions()}
    rule_cache: dict[str, ASTNode] = {}
    time_dependent = False

    def ast_from_sbml(node: sb.ASTNode, resolve: Callable[[str], ASTNode], depth: int = 0) -> ASTNode:
        nonlocal time_dependent
        if depth > 120:
            raise UnsupportedSBML("AST recursion depth exceeded")
        kind = node.getType()
        if node.isNumber():
            if node.isInteger():
                return make_num(float(node.getInteger()), is_int=True)
            return make_num(float(node.getValue()), is_int=False)
        if kind == sb.AST_CONSTANT_E:
            return make_num(math.e)
        if kind == sb.AST_CONSTANT_PI:
            return make_num(math.pi)
        if kind == sb.AST_NAME_TIME:
            time_dependent = True
            return Time()
        if kind == sb.AST_NAME:
            return resolve(node.getName())

        n_ch = node.getNumChildren()
        args = [ast_from_sbml(node.getChild(i), resolve, depth + 1) for i in range(n_ch)]

        if kind == sb.AST_PLUS:
            if len(args) == 1:
                return args[0]
            return make_add(args)
        if kind == sb.AST_MINUS:
            if len(args) == 1:
                return make_neg(args[0])
            if len(args) == 2:
                return make_sub(args[0], args[1])
            raise UnsupportedSBML(f"Unexpected AST_MINUS arity {len(args)}")
        if kind == sb.AST_TIMES:
            if len(args) == 1:
                return args[0]
            return make_mul(args)
        if kind == sb.AST_DIVIDE:
            if len(args) != 2:
                raise UnsupportedSBML("AST_DIVIDE requires 2 args")
            return make_div(args[0], args[1])
        if kind in (sb.AST_POWER, sb.AST_FUNCTION_POWER):
            if len(args) != 2:
                raise UnsupportedSBML("Power requires 2 args")
            return make_pow(args[0], args[1])
        if kind == sb.AST_FUNCTION_EXP and len(args) == 1:
            return make_func("exp", args[0])
        if kind == sb.AST_FUNCTION_LN and len(args) == 1:
            return make_func("log", args[0])
        if kind == sb.AST_FUNCTION_LOG:
            if len(args) == 1:
                return make_func("log10", args[0])
            if len(args) == 2:
                return make_div(make_func("log", args[1]), make_func("log", args[0]))
        if kind == sb.AST_FUNCTION_ROOT:
            if len(args) == 1:
                return make_func("sqrt", args[0])
            if len(args) == 2:
                if isinstance(args[0], Num) and args[0].value == 2.0:
                    return make_func("sqrt", args[1])
                return make_pow(args[1], make_div(Num(1.0), args[0]))
        if kind == sb.AST_FUNCTION_ABS and len(args) == 1:
            return make_func("abs", args[0])
        if kind == sb.AST_FUNCTION and node.getName() in functions:
            fn = functions[node.getName()]
            n_fn_args = fn.getNumArguments()
            if n_fn_args != len(args):
                raise UnsupportedSBML(f"Function {fn.id} arity mismatch: {n_fn_args} vs {len(args)}")
            bindings = {fn.getArgument(i).getName(): args[i] for i in range(n_fn_args)}

            def fn_resolve(sym: str) -> ASTNode:
                if sym in bindings:
                    return bindings[sym]
                raise UnsupportedSBML(f"Unknown symbol '{sym}' inside FunctionDefinition '{fn.id}'")

            return ast_from_sbml(fn.getBody(), fn_resolve, depth + 1)
        raise UnsupportedSBML(f"Unsupported MathML node ({kind}): {sb.formulaToL3String(node)}")

    def resolve_global(name: str, stack: tuple[str, ...] = ()) -> ASTNode:
        if name in global_symbols:
            return global_symbols[name]
        if name in rule_cache:
            return rule_cache[name]
        if name not in rules or name in stack:
            raise UnsupportedSBML(f"Unknown or cyclic symbol: {name}")
        expr = ast_from_sbml(rules[name], lambda k: resolve_global(k, (*stack, name)))
        rule_cache[name] = expr
        return expr

    rxns = m.getListOfReactions()
    n_rxns = len(rxns)
    S_eff = np.zeros((n_states, n_rxns), dtype=np.float64)
    flux_asts: list[ASTNode] = []

    for j, r in enumerate(rxns):
        law = r.getKineticLaw()
        if law is None:
            raise UnsupportedSBML(f"Missing kinetic law for reaction {r.id}")
        local: dict[str, ASTNode] = {}
        for p in law.getListOfParameters():
            local[p.id] = make_num(float(p.getValue()))
        for p in law.getListOfLocalParameters():
            local[p.id] = make_num(float(p.getValue()))

        expr = ast_from_sbml(law.getMath(), lambda k, loc=local: loc[k] if k in loc else resolve_global(k))
        flux_asts.append(expr)

        for sign, refs in [(-1.0, r.getListOfReactants()), (1.0, r.getListOfProducts())]:
            for ref in refs:
                if ref.isSetStoichiometryMath() or ref.id in rules:
                    raise UnsupportedSBML(f"Variable stoichiometry in reaction {r.id}")
                sid = ref.getSpecies()
                if sid in species_idx:
                    i = species_idx[sid]
                    sp_obj = m.getSpecies(sid)
                    coeff = sign * float(ref.getStoichiometry())
                    if not sp_obj.getHasOnlySubstanceUnits():
                        coeff /= volumes[i]
                    S_eff[i, j] += coeff

    if time_dependent:
        raise UnsupportedSBML(f"Model {model_id} is explicitly time-dependent")

    # Normalize -0.0 in S_eff
    S_eff[S_eff == 0.0] = 0.0

    # Pair exact opposite-stoichiometry columns (greedy 1-to-1 matching)
    used = [False] * n_rxns
    groups: list[list[int]] = []
    for j1 in range(n_rxns):
        if used[j1]:
            continue
        col1 = S_eff[:, j1]
        paired = False
        if np.any(col1 != 0.0):
            for j2 in range(j1 + 1, n_rxns):
                if not used[j2] and np.array_equal(col1, -S_eff[:, j2]):
                    groups.append([j1 + 1, j2 + 1])
                    used[j1] = True
                    used[j2] = True
                    paired = True
                    break
        if not paired:
            groups.append([j1 + 1])
            used[j1] = True

    seen_rxns = sorted(r for g in groups for r in g)
    if seen_rxns != list(range(1, n_rxns + 1)):
        raise ValueError(f"{model_id}: groups do not partition 1:{n_rxns}")

    # Dependencies (n_rxns x n_states) from reaction AST variables
    dependencies = np.zeros((n_rxns, n_states), dtype=bool)
    for j, expr in enumerate(flux_asts):
        for v_idx in free_vars(expr):
            dependencies[j, v_idx - 1] = True

    # Conservation pool basis L = null_space(S_eff.T).T
    L = null_space(S_eff.T).T
    n_pools = L.shape[0]
    if n_pools > 0:
        L[np.abs(L) < 1e-12] = 0.0
        for row_i in range(n_pools):
            abs_row = np.abs(L[row_i, :])
            max_idx = int(np.argmax(abs_row))
            mx = abs_row[max_idx]
            if mx == 0.0:
                raise ValueError(f"{model_id}: zero pool row {row_i}")
            L[row_i, :] /= mx
            if L[row_i, max_idx] < 0.0:
                L[row_i, :] *= -1.0
        L[L == 0.0] = 0.0
        pool_err = float(np.max(np.abs(L @ S_eff)))
        if pool_err >= 1e-11:
            raise ValueError(f"{model_id}: max|L @ S_eff| = {pool_err:.3e} >= 1e-11")

    # Analytical forward-mode AD for flux Jacobian G (n_rxns x n_states) in canonical CSC order
    # Column-major order: col c in 0..n_states-1, row r in 0..n_rxns-1 ascending
    g_colptr = [1]
    g_rowval: list[int] = []
    g_derivs: list[ASTNode] = []
    for col in range(n_states):
        for row in range(n_rxns):
            if dependencies[row, col]:
                d_expr = deriv(flux_asts[row], col + 1)
                if not is_zero(d_expr):
                    g_rowval.append(row + 1)
                    g_derivs.append(d_expr)
        g_colptr.append(len(g_rowval) + 1)

    # Self-check in Python: analytical Jacobian vs complex-step on y_pert = max(y0, 1e-3)
    y_pert = np.maximum(y0, 1e-3)
    G_ana = np.zeros((n_rxns, n_states), dtype=np.float64)
    for col in range(n_states):
        for k in range(g_colptr[col] - 1, g_colptr[col + 1] - 1):
            row = g_rowval[k] - 1
            G_ana[row, col] = float(eval_ast(g_derivs[k], y_pert))

    G_cs = np.zeros((n_rxns, n_states), dtype=np.float64)
    eps = 1e-24
    for col in range(n_states):
        zc = [complex(float(v), 0.0) for v in y_pert]
        zc[col] += 1j * eps
        for row in range(n_rxns):
            if dependencies[row, col]:
                G_cs[row, col] = complex(eval_ast(flux_asts[row], zc)).imag / eps

    denom = max(1.0, float(np.max(np.abs(G_cs))))
    jac_rel_err = float(np.max(np.abs(G_ana - G_cs))) / denom
    if jac_rel_err >= 1e-10:
        raise ValueError(f"{model_id}: Python AD vs complex-step Jacobian rel_err={jac_rel_err:.3e}")

    v0_py = np.array([float(eval_ast(expr, y0)) for expr in flux_asts], dtype=np.float64)

    return {
        "model_id": model_id,
        "name": curated_name,
        "sbml_name": m.getName() or model_id,
        "n_states": n_states,
        "n_rxns": n_rxns,
        "n_groups": len(groups),
        "n_pools": n_pools,
        "default_tspan": list(default_tspan),
        "species_ids": species_ids,
        "y0": y0,
        "S_eff": S_eff,
        "groups": groups,
        "dependencies": dependencies,
        "pools": L,
        "flux_asts": flux_asts,
        "g_colptr": g_colptr,
        "g_rowval": g_rowval,
        "g_derivs": g_derivs,
        "v0_py": v0_py,
        "py_jac_rel_err": jac_rel_err,
    }


# ---------------------------------------------------------------------------
# Julia Codegen
# ---------------------------------------------------------------------------

def _csc_arrays(mat: np.ndarray) -> tuple[list[int], list[int], list[float]]:
    nrows, ncols = mat.shape
    colptr = [1]
    rowval: list[int] = []
    nzval: list[float] = []
    for col in range(ncols):
        for row in range(nrows):
            val = float(mat[row, col])
            if val != 0.0:
                rowval.append(row + 1)
                nzval.append(val)
        colptr.append(len(rowval) + 1)
    return colptr, rowval, nzval


def _format_int_vec(vals: list[int], indent: str = "    ") -> str:
    if not vals:
        return "Int[]"
    lines = ["Int["]
    chunk = 16
    for i in range(0, len(vals), chunk):
        lines.append(indent + ", ".join(str(x) for x in vals[i:i + chunk]) + ",")
    lines.append("]")
    return "\n".join(lines)


def _format_float_vec(vals: list[float], indent: str = "    ") -> str:
    if not vals:
        return "Float64[]"
    lines = ["Float64["]
    chunk = 8
    for i in range(0, len(vals), chunk):
        lines.append(indent + ", ".join(repr(float(x)) for x in vals[i:i + chunk]) + ",")
    lines.append("]")
    return "\n".join(lines)


def _format_bool_colmajor(mat: np.ndarray, indent: str = "    ") -> str:
    nrows, ncols = mat.shape
    flat = ["true" if bool(mat[r, c]) else "false" for c in range(ncols) for r in range(nrows)]
    lines = [f"reshape(Bool["]
    chunk = 16
    for i in range(0, len(flat), chunk):
        lines.append(indent + ", ".join(flat[i:i + chunk]) + ",")
    lines.append(f"], {nrows}, {ncols})")
    return "\n".join(lines)


def _format_float_mat_colmajor(mat: np.ndarray, indent: str = "    ") -> str:
    nrows, ncols = mat.shape
    if nrows == 0:
        return f"zeros(Float64, 0, {ncols})"
    flat = [repr(float(mat[r, c])) for c in range(ncols) for r in range(nrows)]
    lines = ["reshape(Float64["]
    chunk = 8
    for i in range(0, len(flat), chunk):
        lines.append(indent + ", ".join(flat[i:i + chunk]) + ",")
    lines.append(f"], {nrows}, {ncols})")
    return "\n".join(lines)


def emit_julia_module(ir: dict, sha256: str, out_path: Path) -> None:
    mid = ir["model_id"]
    name = ir["name"]
    n_states = ir["n_states"]
    n_rxns = ir["n_rxns"]
    t0, t1 = ir["default_tspan"]

    s_colptr, s_rowval, s_nzval = _csc_arrays(ir["S_eff"])
    y0_list = [float(x) for x in ir["y0"]]
    sp_literals = ", ".join(json.dumps(s) for s in ir["species_ids"])
    groups_lines = "\n".join(
        "    Int[" + ", ".join(str(x) for x in g) + "],"
        for g in ir["groups"]
    )
    flux_lines = "\n".join(
        f"        v[{j + 1}] = {to_julia(expr)}"
        for j, expr in enumerate(ir["flux_asts"])
    )
    jac_lines = "\n".join(
        f"        nzval[{k + 1}] = {to_julia(d_expr)}"
        for k, d_expr in enumerate(ir["g_derivs"])
    )

    content = f'''# Auto-generated from SBML by benchmarks/download_and_codegen_sbml.py
# Model: {mid} ({name})
# SBML SHA-256: {sha256}

module _Model_{mid}

using SparseArrays
using PersoODE: InPlaceFluxJacobian

const ID = {json.dumps(mid)}
const NAME = {json.dumps(name)}
const DEFAULT_TSPAN = ({repr(float(t0))}, {repr(float(t1))})
const SPECIES_NAMES = String[{sp_literals}]

const N_STATES = {n_states}
const N_RXNS = {n_rxns}

const S_COLPTR = {_format_int_vec(s_colptr)}
const S_ROWVAL = {_format_int_vec(s_rowval)}
const S_NZVAL = {_format_float_vec(s_nzval)}

const Y0 = {_format_float_vec(y0_list)}

const GROUPS = Vector{{Int}}[
{groups_lines}
]

const DEPENDENCIES = {_format_bool_colmajor(ir["dependencies"])}

const POOLS = {_format_float_mat_colmajor(ir["pools"])}

const G_COLPTR = {_format_int_vec(ir["g_colptr"])}
const G_ROWVAL = {_format_int_vec(ir["g_rowval"])}
const G_NNZ = {len(ir["g_derivs"])}

function flux!(v::AbstractVector, y::AbstractVector)
    @inbounds begin
{flux_lines}
    end
    return v
end

function update_G!(G::SparseMatrixCSC{{Float64, Int}}, y::AbstractVector)
    nzval = G.nzval
    @inbounds begin
{jac_lines}
    end
    return G
end

function load()
    S = SparseMatrixCSC{{Float64, Int}}(N_STATES, N_RXNS, copy(S_COLPTR), copy(S_ROWVAL), copy(S_NZVAL))
    G_template = SparseMatrixCSC{{Float64, Int}}(N_RXNS, N_STATES, copy(G_COLPTR), copy(G_ROWVAL), zeros(Float64, G_NNZ))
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

end # module _Model_{mid}

load_{mid}() = _Model_{mid}.load()
'''
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(content, encoding="utf-8")


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def download_model(model_id: str, out_path: Path, skip_existing: bool = False) -> tuple[str, str, str]:
    url = f"https://www.ebi.ac.uk/biomodels/model/download/{model_id}?filename={model_id}_url.xml"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if not (skip_existing and out_path.exists()):
        urllib.request.urlretrieve(url, out_path)
    raw_bytes = out_path.read_bytes()
    sha256 = hashlib.sha256(raw_bytes).hexdigest()
    dl_date = datetime.now(timezone.utc).isoformat()
    return url, dl_date, sha256


def main() -> None:
    parser = argparse.ArgumentParser(description="Download BioModels SBML files and generate Julia modules.")
    parser.add_argument("--skip-download", action="store_true", help="Reuse existing XML files if present.")
    args = parser.parse_args()

    SBML_DIR.mkdir(parents=True, exist_ok=True)
    GENERATED_DIR.mkdir(parents=True, exist_ok=True)

    manifest_entries: list[dict] = []
    for model_id, curated_name, tspan in MODELS:
        xml_path = SBML_DIR / f"{model_id}.xml"
        url, dl_date, sha256 = download_model(model_id, xml_path, skip_existing=args.skip_download)
        ir = parse_sbml_to_ir(xml_path, model_id, curated_name, tspan)
        jl_path = GENERATED_DIR / f"{model_id}.jl"
        emit_julia_module(ir, sha256, jl_path)

        entry = {
            "model_id": model_id,
            "name": curated_name,
            "download_url": url,
            "download_date": dl_date,
            "sha256": sha256,
            "n_states": ir["n_states"],
            "n_rxns": ir["n_rxns"],
            "n_groups": ir["n_groups"],
            "n_pools": ir["n_pools"],
            "default_tspan": [float(tspan[0]), float(tspan[1])],
        }
        manifest_entries.append(entry)
        print(
            f"{model_id}: n_states={ir['n_states']}, n_rxns={ir['n_rxns']}, "
            f"n_groups={ir['n_groups']}, n_pools={ir['n_pools']}, "
            f"nnz_G={len(ir['g_derivs'])}, py_jac_err={ir['py_jac_rel_err']:.2e}"
        )

    MANIFEST_PATH.write_text(json.dumps(manifest_entries, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote manifest to {MANIFEST_PATH}")


if __name__ == "__main__":
    main()
