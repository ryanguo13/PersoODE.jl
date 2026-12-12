"""Export the k-ecoli457 benchmark dataset to little-endian binary files for PersoODE.jl.

Reads the published k-ecoli457 model via KEcoliModel and ReactionSystem.from_kecoli,
along with the m1-completion reference trajectory and net-flux scaling, and writes
zero-dependency binary arrays (.bin), manifest.txt, and meta.json into
benchmarks/data/kecoli457/.

All 1-based index arrays use Int64 (<i8) with Julia 1-based indexing.
All floating-point arrays use Float64 (<f8), with 2D matrices stored in
column-major Fortran order (order='F').
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from scipy.sparse import csc_matrix


DEFAULT_REPO_ROOT = Path(__file__).resolve().parents[2] / "MetabolismNetworkComputing"
DEFAULT_OUT_DIR = Path(__file__).resolve().parent / "data" / "kecoli457"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def write_f64_1d(path: Path, arr: np.ndarray, expected_len: int) -> dict:
    vec = np.asarray(arr, dtype="<f8")
    if vec.ndim != 1 or vec.shape[0] != expected_len:
        raise ValueError(f"{path.name}: expected 1D length {expected_len}, got {vec.shape}")
    raw = np.ascontiguousarray(vec, dtype="<f8").tobytes(order="C")
    path.write_bytes(raw)
    return {
        "dtype": "<f8",
        "shape": [int(expected_len)],
        "order": "C",
        "index_base": "n/a",
        "bytes": len(raw),
        "sha256": sha256_bytes(raw),
    }


def write_i64_1d(path: Path, arr: np.ndarray, expected_len: int, index_base: str) -> dict:
    vec = np.asarray(arr, dtype="<i8")
    if vec.ndim != 1 or vec.shape[0] != expected_len:
        raise ValueError(f"{path.name}: expected 1D length {expected_len}, got {vec.shape}")
    raw = np.ascontiguousarray(vec, dtype="<i8").tobytes(order="C")
    path.write_bytes(raw)
    return {
        "dtype": "<i8",
        "shape": [int(expected_len)],
        "order": "C",
        "index_base": index_base,
        "bytes": len(raw),
        "sha256": sha256_bytes(raw),
    }


def write_f64_2d_colmajor(path: Path, arr: np.ndarray, expected_shape: tuple[int, int]) -> dict:
    mat = np.asarray(arr, dtype="<f8")
    if mat.shape != expected_shape:
        raise ValueError(f"{path.name}: expected 2D shape {expected_shape}, got {mat.shape}")
    # ndarray.tofile always writes C-order; tobytes(order="F") guarantees column-major layout.
    raw = mat.tobytes(order="F")
    path.write_bytes(raw)
    return {
        "dtype": "<f8",
        "shape": [int(expected_shape[0]), int(expected_shape[1])],
        "order": "F",
        "index_base": "n/a",
        "bytes": len(raw),
        "sha256": sha256_bytes(raw),
    }


def canonical_csc(mat, name: str) -> csc_matrix:
    csc = csc_matrix(mat, dtype=np.float64).copy()
    csc.sum_duplicates()
    csc.sort_indices()
    if not csc.has_canonical_format:
        raise ValueError(f"{name}: CSC matrix is not in canonical format")
    if not csc.has_sorted_indices:
        raise ValueError(f"{name}: CSC matrix does not have sorted row indices")
    nrows, ncols = csc.shape
    if len(csc.indptr) != ncols + 1:
        raise ValueError(f"{name}: unexpected indptr length {len(csc.indptr)} vs {ncols + 1}")
    if csc.indptr[0] != 0 or csc.indptr[-1] != csc.nnz:
        raise ValueError(f"{name}: invalid indptr endpoints {csc.indptr[0]}, {csc.indptr[-1]}")
    if len(csc.indices) != csc.nnz or len(csc.data) != csc.nnz:
        raise ValueError(f"{name}: indices/data length mismatch with nnz={csc.nnz}")
    for col in range(ncols):
        start, stop = int(csc.indptr[col]), int(csc.indptr[col + 1])
        col_rows = csc.indices[start:stop]
        if np.any(col_rows < 0) or np.any(col_rows >= nrows):
            raise ValueError(f"{name}: out-of-range row index in column {col}")
        if len(col_rows) > 1 and np.any(col_rows[1:] <= col_rows[:-1]):
            raise ValueError(f"{name}: unsorted or duplicate row index in column {col}")
    return csc


def export_csc(out_dir: Path, prefix: str, mat, file_meta: dict) -> csc_matrix:
    csc = canonical_csc(mat, prefix)
    colptr_1b = csc.indptr.astype("<i8") + 1
    rowval_1b = csc.indices.astype("<i8") + 1
    nzval = csc.data.astype("<f8")

    file_meta[f"{prefix}_colptr.bin"] = write_i64_1d(
        out_dir / f"{prefix}_colptr.bin", colptr_1b, csc.shape[1] + 1, "1-based"
    )
    file_meta[f"{prefix}_rowval.bin"] = write_i64_1d(
        out_dir / f"{prefix}_rowval.bin", rowval_1b, csc.nnz, "1-based"
    )
    file_meta[f"{prefix}_nzval.bin"] = write_f64_1d(
        out_dir / f"{prefix}_nzval.bin", nzval, csc.nnz
    )
    return csc


def verify_roundtrip(out_dir: Path, model, k_sys, times, ref, flux_ref, net_ref, scale, flux_scale, net_flux_scale) -> dict:
    manifest = {}
    for line in (out_dir / "manifest.txt").read_text(encoding="utf-8").splitlines():
        if line.strip():
            k, v = line.split("=", 1)
            manifest[k.strip()] = int(v.strip())

    def load_csc(prefix: str, shape: tuple[int, int]) -> csc_matrix:
        colptr = np.fromfile(out_dir / f"{prefix}_colptr.bin", dtype="<i8") - 1
        rowval = np.fromfile(out_dir / f"{prefix}_rowval.bin", dtype="<i8") - 1
        nzval = np.fromfile(out_dir / f"{prefix}_nzval.bin", dtype="<f8")
        return csc_matrix((nzval, rowval, colptr), shape=shape)

    n_states = manifest["n_states"]
    n_rxns = manifest["n_rxns"]
    n_pools = manifest["n_pools"]
    n_net = manifest["n_net"]
    n_times = manifest["n_times"]
    n_groups = manifest["n_groups"]

    S_disk = load_csc("S", (n_states, n_rxns))
    pools_disk = load_csc("pools", (n_pools, n_states))
    net_map_disk = load_csc("net_map", (n_net, n_rxns))
    deps_disk = load_csc("dependencies", (n_rxns, n_states))

    k_disk = np.fromfile(out_dir / "k.bin", dtype="<f8")
    y0_disk = np.fromfile(out_dir / "y0.bin", dtype="<f8")
    idx1_disk = np.fromfile(out_dir / "indices_slot1.bin", dtype="<i8") - 1
    idx2_disk = np.fromfile(out_dir / "indices_slot2.bin", dtype="<i8") - 1
    ord1_disk = np.fromfile(out_dir / "orders_slot1.bin", dtype="<f8")
    ord2_disk = np.fromfile(out_dir / "orders_slot2.bin", dtype="<f8")

    flux_y0_disk = k_disk * np.power(y0_disk[idx1_disk], ord1_disk) * np.power(y0_disk[idx2_disk], ord2_disk)
    rhs_y0_disk = S_disk @ flux_y0_disk
    rhs_y0_py = model.rhs(0.0, model.y0)
    rhs_max_diff = float(np.max(np.abs(rhs_y0_disk - rhs_y0_py)))
    if rhs_max_diff >= 1e-14:
        raise RuntimeError(f"Round-trip S @ flux(y0) mismatch: {rhs_max_diff}")

    ref_disk = np.fromfile(out_dir / "ref.bin", dtype="<f8").reshape((n_states, n_times), order="F")
    flux_ref_disk = np.fromfile(out_dir / "flux_ref.bin", dtype="<f8").reshape((n_rxns, n_times), order="F")
    net_ref_disk = np.fromfile(out_dir / "net_ref.bin", dtype="<f8").reshape((n_net, n_times), order="F")

    if not np.array_equal(ref_disk, ref):
        raise RuntimeError("ref.bin round-trip mismatch")
    if not np.array_equal(flux_ref_disk, flux_ref):
        raise RuntimeError("flux_ref.bin round-trip mismatch")
    if not np.array_equal(net_ref_disk, net_ref):
        raise RuntimeError("net_ref.bin round-trip mismatch")
    if not np.array_equal(np.fromfile(out_dir / "times.bin", dtype="<f8"), times):
        raise RuntimeError("times.bin round-trip mismatch")
    if not np.array_equal(np.fromfile(out_dir / "scale.bin", dtype="<f8"), scale):
        raise RuntimeError("scale.bin round-trip mismatch")
    if not np.array_equal(np.fromfile(out_dir / "flux_scale.bin", dtype="<f8"), flux_scale):
        raise RuntimeError("flux_scale.bin round-trip mismatch")
    if not np.array_equal(np.fromfile(out_dir / "net_flux_scale.bin", dtype="<f8"), net_flux_scale):
        raise RuntimeError("net_flux_scale.bin round-trip mismatch")

    if np.max(np.abs((pools_disk - model.pools).toarray())) != 0.0:
        raise RuntimeError("pools CSC round-trip mismatch")
    if np.max(np.abs((net_map_disk - model.net_map).toarray())) != 0.0:
        raise RuntimeError("net_map CSC round-trip mismatch")
    if np.max(np.abs((deps_disk - k_sys.dependencies).toarray())) != 0.0:
        raise RuntimeError("dependencies CSC round-trip mismatch")

    offsets = np.fromfile(out_dir / "groups_offsets.bin", dtype="<i8") - 1
    rxns = np.fromfile(out_dir / "groups_rxns.bin", dtype="<i8") - 1
    if len(offsets) != n_groups + 1 or offsets[0] != 0 or offsets[-1] != n_rxns:
        raise RuntimeError("groups_offsets.bin header/footer invalid")
    for g_idx, g in enumerate(k_sys.groups):
        if not np.array_equal(rxns[offsets[g_idx] : offsets[g_idx + 1]], g):
            raise RuntimeError(f"groups mismatch at group {g_idx}")

    return {
        "rhs_y0_max_abs_diff": rhs_max_diff,
        "rhs_y0_inf_norm": float(np.max(np.abs(rhs_y0_py))),
        "rhs_y0_l2_norm": float(np.linalg.norm(rhs_y0_py)),
        "flux_y0_inf_norm": float(np.max(np.abs(flux_y0_disk))),
        "pool_y0_max_abs": float(np.max(np.abs(pools_disk @ y0_disk))),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Export k-ecoli457 dataset for PersoODE.jl")
    parser.add_argument("--repo-root", type=Path, default=DEFAULT_REPO_ROOT)
    parser.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    args = parser.parse_args()

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    if str(repo_root) not in sys.path:
        sys.path.insert(0, str(repo_root))

    from metabolism.kecoli import KEcoliModel
    from metabolism.splitting import ReactionSystem

    zip_path = repo_root / "models" / "k-ecoli457.zip"
    ref_path = repo_root / "results" / "m1-completion" / "kecoli-reference.npz"
    net_json_path = repo_root / "results" / "m1-completion" / "kecoli-net-flux.json"

    model = KEcoliModel(zip_path)
    k_sys = ReactionSystem.from_kecoli(model)

    prior = np.load(ref_path)
    times = np.asarray(prior["times"], dtype=np.float64)
    ref = np.asarray(prior["concentrations"], dtype=np.float64)
    scale = np.asarray(prior["scale"], dtype=np.float64)
    flux_scale = np.asarray(prior["flux_scale"], dtype=np.float64)

    net_json = json.loads(net_json_path.read_text(encoding="utf-8"))
    net_flux_scale = np.asarray(net_json["net_flux_scale"], dtype=np.float64)

    flux_ref = np.column_stack([model.flux(0.0, x) for x in ref.T]).astype(np.float64)
    net_ref = (model.net_map @ flux_ref).astype(np.float64)

    n_states, n_rxns = model.S.shape
    n_groups = len(k_sys.groups)
    n_pools = model.pools.shape[0]
    n_net = model.net_map.shape[0]
    n_times = len(times)

    if (n_states, n_rxns, n_groups, n_pools, n_net) != (3003, 5239, 2666, 456, 457):
        raise ValueError(
            f"Unexpected dimensions: states={n_states}, rxns={n_rxns}, "
            f"groups={n_groups}, pools={n_pools}, net={n_net}"
        )

    file_meta: dict[str, dict] = {}

    # 1D Float64 vectors (<f8)
    file_meta["k.bin"] = write_f64_1d(out_dir / "k.bin", model.k, n_rxns)
    file_meta["y0.bin"] = write_f64_1d(out_dir / "y0.bin", model.y0, n_states)
    file_meta["times.bin"] = write_f64_1d(out_dir / "times.bin", times, n_times)
    file_meta["scale.bin"] = write_f64_1d(out_dir / "scale.bin", scale, n_states)
    file_meta["flux_scale.bin"] = write_f64_1d(out_dir / "flux_scale.bin", flux_scale, n_rxns)
    file_meta["net_flux_scale.bin"] = write_f64_1d(out_dir / "net_flux_scale.bin", net_flux_scale, n_net)
    file_meta["orders_slot1.bin"] = write_f64_1d(out_dir / "orders_slot1.bin", model.orders[0], n_rxns)
    file_meta["orders_slot2.bin"] = write_f64_1d(out_dir / "orders_slot2.bin", model.orders[1], n_rxns)

    # 1D Int64 vectors (<i8, 1-based for Julia)
    file_meta["indices_slot1.bin"] = write_i64_1d(
        out_dir / "indices_slot1.bin", model.indices[0].astype("<i8") + 1, n_rxns, "1-based"
    )
    file_meta["indices_slot2.bin"] = write_i64_1d(
        out_dir / "indices_slot2.bin", model.indices[1].astype("<i8") + 1, n_rxns, "1-based"
    )

    # 2D Float64 matrices in column-major Fortran order (<f8, order='F')
    file_meta["ref.bin"] = write_f64_2d_colmajor(out_dir / "ref.bin", ref, (n_states, n_times))
    file_meta["flux_ref.bin"] = write_f64_2d_colmajor(out_dir / "flux_ref.bin", flux_ref, (n_rxns, n_times))
    file_meta["net_ref.bin"] = write_f64_2d_colmajor(out_dir / "net_ref.bin", net_ref, (n_net, n_times))

    # Canonical CSC sparse matrices (1-based Int64 colptr/rowval, Float64 nzval)
    S_csc = export_csc(out_dir, "S", model.S, file_meta)
    pools_csc = export_csc(out_dir, "pools", model.pools, file_meta)
    net_map_csc = export_csc(out_dir, "net_map", model.net_map, file_meta)
    deps_csc = export_csc(out_dir, "dependencies", k_sys.dependencies, file_meta)

    # Reaction groups (1-based Int64 offsets and 1-based Int64 reaction indices)
    group_arrays = [np.asarray(g, dtype="<i8") for g in k_sys.groups]
    groups_rxns_0b = np.concatenate(group_arrays)
    if not np.array_equal(np.sort(groups_rxns_0b), np.arange(n_rxns, dtype="<i8")):
        raise ValueError("Reaction groups do not partition 0..n_rxns-1 exactly once")
    offsets_1b = np.empty(n_groups + 1, dtype="<i8")
    offsets_1b[0] = 1
    np.cumsum([len(g) for g in group_arrays], dtype="<i8", out=offsets_1b[1:])
    offsets_1b[1:] += 1

    file_meta["groups_offsets.bin"] = write_i64_1d(
        out_dir / "groups_offsets.bin", offsets_1b, n_groups + 1, "1-based"
    )
    file_meta["groups_rxns.bin"] = write_i64_1d(
        out_dir / "groups_rxns.bin", groups_rxns_0b + 1, n_rxns, "1-based"
    )

    manifest_lines = [
        f"n_states={n_states}",
        f"n_rxns={n_rxns}",
        f"n_groups={n_groups}",
        f"n_pools={n_pools}",
        f"n_net={n_net}",
        f"n_times={n_times}",
        f"S_nnz={S_csc.nnz}",
        f"pools_nnz={pools_csc.nnz}",
        f"net_map_nnz={net_map_csc.nnz}",
        f"dependencies_nnz={deps_csc.nnz}",
    ]
    (out_dir / "manifest.txt").write_text("\n".join(manifest_lines) + "\n", encoding="utf-8")

    # Verify round-trip before writing final meta.json
    verification = verify_roundtrip(
        out_dir, model, k_sys, times, ref, flux_ref, net_ref, scale, flux_scale, net_flux_scale
    )

    meta = {
        "dataset": "k-ecoli457",
        "endianness": "little",
        "matrix_storage_order": "column-major (Fortran, order='F')",
        "indexing": {
            "python_source": "0-based",
            "exported_julia_indices": "1-based",
            "1_based_files": [
                "indices_slot1.bin",
                "indices_slot2.bin",
                "S_colptr.bin",
                "S_rowval.bin",
                "pools_colptr.bin",
                "pools_rowval.bin",
                "net_map_colptr.bin",
                "net_map_rowval.bin",
                "dependencies_colptr.bin",
                "dependencies_rowval.bin",
                "groups_offsets.bin",
                "groups_rxns.bin",
            ],
            "note": (
                "All index arrays (indices_slot1/2, *_colptr, *_rowval, groups_offsets, "
                "groups_rxns) have +1 added relative to Python/SciPy 0-based indices so "
                "Julia can use them directly without shifting."
            ),
        },
        "dimensions": {
            "n_states": int(n_states),
            "n_rxns": int(n_rxns),
            "n_groups": int(n_groups),
            "n_pools": int(n_pools),
            "n_net": int(n_net),
            "n_times": int(n_times),
            "S_nnz": int(S_csc.nnz),
            "pools_nnz": int(pools_csc.nnz),
            "net_map_nnz": int(net_map_csc.nnz),
            "dependencies_nnz": int(deps_csc.nnz),
        },
        "source_files": {
            "model_zip": {
                "path": str(zip_path),
                "sha256": sha256_file(zip_path),
            },
            "reference_npz": {
                "path": str(ref_path),
                "sha256": sha256_file(ref_path),
            },
            "net_flux_json": {
                "path": str(net_json_path),
                "sha256": sha256_file(net_json_path),
            },
        },
        "checksums": {
            "y0_sha256": file_meta["y0.bin"]["sha256"],
            "k_sha256": file_meta["k.bin"]["sha256"],
            "S_colptr_sha256": file_meta["S_colptr.bin"]["sha256"],
            "S_rowval_sha256": file_meta["S_rowval.bin"]["sha256"],
            "S_nzval_sha256": file_meta["S_nzval.bin"]["sha256"],
        },
        "verification": verification,
        "files": file_meta,
    }
    (out_dir / "meta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    print(f"Exported {len(file_meta)} binary files + manifest.txt + meta.json to {out_dir}")
    print(
        f"Dimensions: n_states={n_states}, n_rxns={n_rxns}, n_groups={n_groups}, "
        f"n_pools={n_pools}, n_net={n_net}, n_times={n_times}"
    )
    print(
        f"NNZ: S={S_csc.nnz}, pools={pools_csc.nnz}, net_map={net_map_csc.nnz}, "
        f"dependencies={deps_csc.nnz}"
    )
    print(f"Python round-trip max|S*flux(y0) - model.rhs(0, y0)| = {verification['rhs_y0_max_abs_diff']:.3e}")


if __name__ == "__main__":
    main()
