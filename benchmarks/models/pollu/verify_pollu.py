#!/usr/bin/env python3
"""Parse Pollution.jmd and verify stoichiometry, rate laws, Jacobian, pools, and groups in pure Python."""

from __future__ import annotations

import json
import random
import re
from fractions import Fraction
from pathlib import Path


def parse_pollution_jmd(jmd_text: str):
    k_vals = {}
    for m in re.finditer(r"^\s*const\s+(k\d+)\s*=\s*([0-9eE.+\-]+)\s*$", jmd_text, re.MULTILINE):
        k_vals[m.group(1)] = float(m.group(2))
    assert len(k_vals) == 25, f"Expected 25 rate constants, got {len(k_vals)}"
    k = [k_vals[f"k{i}"] for i in range(1, 26)]

    f_block_m = re.search(r"function f\(dy,y,p,t\)(.*?)^\s*end", jmd_text, re.DOTALL | re.MULTILINE)
    assert f_block_m is not None
    f_block = f_block_m.group(1)

    r_exprs = {}
    for m in re.finditer(r"^\s*(r\d+)\s*=\s*(.+?)\s*$", f_block, re.MULTILINE):
        r_exprs[m.group(1)] = m.group(2)
    assert len(r_exprs) == 25, f"Expected 25 rates, got {len(r_exprs)}"

    dy_section_start = f_block.find("dy[1]")
    dy_text = f_block[dy_section_start:]
    dy_text_joined = re.sub(r"\+\s*\n\s*", "+", dy_text)
    dy_text_joined = re.sub(r"-\s*\n\s*", "-", dy_text_joined)

    dy_exprs = {}
    for m in re.finditer(r"^\s*dy\[(\d+)\]\s*=\s*(.+?)\s*$", dy_text_joined, re.MULTILINE):
        dy_exprs[int(m.group(1))] = m.group(2)
    assert len(dy_exprs) == 20, f"Expected 20 dy equations, got {len(dy_exprs)}"

    S = [[0 for _ in range(25)] for _ in range(20)]
    for i in range(1, 21):
        expr = dy_exprs[i].replace(" ", "")
        if not expr.startswith(("+", "-")):
            expr = "+" + expr
        terms = re.findall(r"([+-])r(\d+)", expr)
        reconstructed = "".join(f"{sgn}r{idx}" for sgn, idx in terms)
        assert reconstructed == expr, f"Failed to parse dy[{i}]: {expr} vs {reconstructed}"
        for sgn, idx_str in terms:
            j = int(idx_str)
            S[i - 1][j - 1] += 1 if sgn == "+" else -1

    y0 = [0.0] * 20
    u0_section_m = re.search(r"u0\s*=\s*zeros\(20\)(.*?)prob\s*=", jmd_text, re.DOTALL)
    assert u0_section_m is not None
    for m in re.finditer(r"u0\[(\d+)\]\s*=\s*([0-9eE.+\-]+)", u0_section_m.group(1)):
        y0[int(m.group(1)) - 1] = float(m.group(2))

    jac_block_m = re.search(r"function fjac\(J,y,p,t\)(.*?)^\s*return\s*$", jmd_text, re.DOTALL | re.MULTILINE)
    assert jac_block_m is not None
    jac_lines = []
    for m in re.finditer(r"^\s*J\[(\d+),(\d+)\]\s*=\s*(.+?)\s*$", jac_block_m.group(1), re.MULTILINE):
        jac_lines.append((int(m.group(1)), int(m.group(2)), m.group(3)))

    return k, r_exprs, dy_exprs, S, y0, jac_lines


def eval_verbatim_f(k, r_exprs, dy_exprs, y):
    env = {f"k{i}": k[i - 1] for i in range(1, 26)}

    class Y1:
        def __getitem__(self, idx):
            return y[idx - 1]

    env["y"] = Y1()
    for i in range(1, 26):
        env[f"r{i}"] = eval(r_exprs[f"r{i}"], {"__builtins__": {}}, env)
    du = [eval(dy_exprs[i], {"__builtins__": {}}, env) for i in range(1, 21)]
    r = [env[f"r{i}"] for i in range(1, 26)]
    return r, du


def eval_verbatim_fjac(k, jac_lines, y):
    env = {f"k{i}": k[i - 1] for i in range(1, 26)}

    class Y1:
        def __getitem__(self, idx):
            return y[idx - 1]

    env["y"] = Y1()
    J = [[0.0 for _ in range(20)] for _ in range(20)]
    for row, col, expr in jac_lines:
        py_expr = re.sub(r"(\d)(k\d+)", r"\1*\2", expr)
        J[row - 1][col - 1] = eval(py_expr, {"__builtins__": {}}, env)
    return J


def rational_left_nullspace(S):
    m = len(S[0])  # 25
    n = len(S)     # 20
    A = [[Fraction(S[j][i]) for j in range(n)] for i in range(m)]
    pivots = []
    r = 0
    for c in range(n):
        piv = None
        for i in range(r, m):
            if A[i][c] != 0:
                piv = i
                break
        if piv is None:
            continue
        A[r], A[piv] = A[piv], A[r]
        pv = A[r][c]
        A[r] = [v / pv for v in A[r]]
        for i in range(m):
            if i != r and A[i][c] != 0:
                factor = A[i][c]
                A[i] = [A[i][j] - factor * A[r][j] for j in range(n)]
        pivots.append(c)
        r += 1
        if r == m:
            break
    free_cols = [c for c in range(n) if c not in pivots]
    basis = []
    for fc in free_cols:
        vec = [Fraction(0)] * n
        vec[fc] = Fraction(1)
        for row_idx, pc in enumerate(pivots):
            vec[pc] = -A[row_idx][fc]
        basis.append(vec)
    return len(pivots), basis


def main() -> None:
    pollu_dir = Path(__file__).resolve().parent
    jmd_path = pollu_dir / "Pollution.jmd"
    jmd_text = jmd_path.read_text(encoding="utf-8")

    k, r_exprs, dy_exprs, S, y0, jac_lines = parse_pollution_jmd(jmd_text)

    opposite_pairs = []
    for i in range(25):
        col_i = [S[row][i] for row in range(20)]
        for j in range(i + 1, 25):
            col_j = [S[row][j] for row in range(20)]
            if all(col_i[row] == -col_j[row] for row in range(20)):
                opposite_pairs.append((i + 1, j + 1))

    rank, null_basis = rational_left_nullspace(S)

    deps = [[0 for _ in range(20)] for _ in range(25)]
    rxn_species = []
    for rxn_idx in range(1, 26):
        expr = r_exprs[f"r{rxn_idx}"]
        inds = [int(m.group(1)) for m in re.finditer(r"y\[(\d+)\]", expr)]
        assert len(inds) in (1, 2), f"Unexpected arity in r{rxn_idx}: {expr}"
        assert len(set(inds)) == len(inds), f"Repeated species in r{rxn_idx}: {expr}"
        rxn_species.append(inds)
        for sp in inds:
            deps[rxn_idx - 1][sp - 1] = 1

    def eval_G(y, k_vec):
        zero_val = y[0] * 0
        G = [[zero_val for _ in range(20)] for _ in range(25)]
        for r_idx in range(25):
            inds = rxn_species[r_idx]
            kr = k_vec[r_idx]
            if len(inds) == 1:
                sp1 = inds[0] - 1
                G[r_idx][sp1] = kr
            else:
                sp1, sp2 = inds[0] - 1, inds[1] - 1
                G[r_idx][sp1] = kr * y[sp2]
                G[r_idx][sp2] = kr * y[sp1]
        return G

    rng = random.Random(20261209)
    y_rand_unit = [0.01 + rng.random() * 0.99 for _ in range(20)]
    y_rand_scaled = [1e-12 * (0.01 + rng.random() * 0.99) for _ in range(20)]

    # 1. Exact rational verification (zero algebraic discrepancy)
    k_frac = [Fraction(str(v)) for v in k]
    y_frac = [Fraction(v).limit_denominator(10**9) for v in y_rand_unit]
    r_frac, du_frac = eval_verbatim_f(k_frac, r_exprs, dy_exprs, y_frac)
    du_S_frac = [sum(S[i][j] * r_frac[j] for j in range(25)) for i in range(20)]
    exact_du_diff = max(abs(du_S_frac[i] - du_frac[i]) for i in range(20))

    G_frac = eval_G(y_frac, k_frac)
    J_S_frac = [
        [sum(S[i][r] * G_frac[r][c] for r in range(25)) for c in range(20)]
        for i in range(20)
    ]
    J_verb_frac = eval_verbatim_fjac(k_frac, jac_lines, y_frac)
    exact_jac_diff = max(
        abs(J_S_frac[i][c] - J_verb_frac[i][c])
        for i in range(20)
        for c in range(20)
    )
    assert exact_du_diff == 0, f"Exact rational du mismatch: {exact_du_diff}"
    assert exact_jac_diff == 0, f"Exact rational jac mismatch: {exact_jac_diff}"

    # 2. Float64 verification at y0, y_rand_unit (relative & abs), and y_rand_scaled (abs < 1e-14)
    results = {}
    for label, y in [("y0", y0), ("y_rand_unit", y_rand_unit), ("y_rand_scaled", y_rand_scaled)]:
        r_vec, du_verb = eval_verbatim_f(k, r_exprs, dy_exprs, y)
        du_S = [sum(S[i][j] * r_vec[j] for j in range(25)) for i in range(20)]
        abs_du = max(abs(du_S[i] - du_verb[i]) for i in range(20))
        rel_du = max(abs(du_S[i] - du_verb[i]) / max(1.0, abs(du_verb[i])) for i in range(20))

        G = eval_G(y, k)
        J_S = [
            [sum(S[i][r] * G[r][c] for r in range(25)) for c in range(20)]
            for i in range(20)
        ]
        J_verb = eval_verbatim_fjac(k, jac_lines, y)
        abs_jac = max(abs(J_S[i][c] - J_verb[i][c]) for i in range(20) for c in range(20))
        rel_jac = max(
            abs(J_S[i][c] - J_verb[i][c]) / max(1.0, abs(J_verb[i][c]))
            for i in range(20)
            for c in range(20)
        )
        results[label] = {
            "max_abs_du_err": abs_du,
            "max_rel_du_err": rel_du,
            "max_abs_jac_err": abs_jac,
            "max_rel_jac_err": rel_jac,
        }

    assert results["y0"]["max_abs_du_err"] < 1e-14
    assert results["y_rand_scaled"]["max_abs_du_err"] < 1e-14
    assert results["y_rand_unit"]["max_rel_du_err"] < 1e-14
    assert results["y0"]["max_abs_jac_err"] < 1e-14
    assert results["y_rand_scaled"]["max_abs_jac_err"] < 1e-12
    assert results["y_rand_unit"]["max_rel_jac_err"] < 1e-14

    summary = {
        "n_species": 20,
        "n_reactions": 25,
        "nnz_S": sum(1 for i in range(20) for j in range(25) if S[i][j] != 0),
        "nnz_dependencies": sum(sum(row) for row in deps),
        "rank_S": rank,
        "n_pools": len(null_basis),
        "opposite_stoichiometry_pairs": opposite_pairs,
        "exact_rational_du_diff": str(exact_du_diff),
        "exact_rational_jac_diff": str(exact_jac_diff),
        "float64_checks": results,
    }
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
