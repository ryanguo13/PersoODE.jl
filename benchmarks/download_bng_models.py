#!/usr/bin/env python3
"""Download large curated BioNetGen (.net) reaction-network models for PersoODE.jl.

Downloads:
  - benchmarks/models/bng/egfr_net.net      (n=356, m=3749)
  - benchmarks/models/bng/bcr.net           (n=1122, m=24388)
  - benchmarks/models/bng/bcr.gdat          (official BioNetGen observables trajectory)
  - benchmarks/models/bng/fceri_gamma2.net  (n=3744, m=58276)
  - benchmarks/models/bng/manifest.json
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import urllib.request


BASE_DIR = Path(__file__).resolve().parent
BNG_DIR = BASE_DIR / "models" / "bng"
MANIFEST_PATH = BNG_DIR / "manifest.json"

BNG_MODELS = [
    {
        "model_id": "egfr_net",
        "name": "Blinov2006 EGFR Signaling (BioNetGen)",
        "filename": "egfr_net.net",
        "download_url": "https://raw.githubusercontent.com/SciML/SciMLBenchmarks.jl/master/benchmarks/Bio/Models/egfr_net.net",
        "default_tspan": [0.0, 10.0],
        "reference_gdat": None,
    },
    {
        "model_id": "BCR",
        "name": "Barua2012 B-Cell Receptor Signaling (BioNetGen)",
        "filename": "bcr.net",
        "download_url": "https://raw.githubusercontent.com/SciML/ReactionNetworkImporters.jl/master/data/bcr/bcr.net",
        "default_tspan": [0.0, 10000.0],
        "reference_gdat": {
            "filename": "bcr.gdat",
            "download_url": "https://raw.githubusercontent.com/SciML/ReactionNetworkImporters.jl/master/data/bcr/bcr.gdat",
        },
    },
    {
        "model_id": "fceri_gamma2",
        "name": "Faeder2003 FceRI IgE Receptor Signaling (BioNetGen)",
        "filename": "fceri_gamma2.net",
        "download_url": "https://raw.githubusercontent.com/SciML/SciMLBenchmarks.jl/master/benchmarks/Bio/Models/fceri_gamma2.net",
        "default_tspan": [0.0, 150.0],
        "reference_gdat": None,
    },
]


def download_file(url: str, out_path: Path, skip_existing: bool = False) -> tuple[str, str, int]:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if not (skip_existing and out_path.exists()):
        urllib.request.urlretrieve(url, out_path)
    raw = out_path.read_bytes()
    return hashlib.sha256(raw).hexdigest(), datetime.now(timezone.utc).isoformat(), len(raw)


def count_bng_dimensions(net_path: Path) -> tuple[int, int, int]:
    n_states = 0
    n_rxns = 0
    n_groups = 0
    in_blk = None
    for line in net_path.read_text(encoding="utf-8").splitlines():
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        if s.startswith("begin "):
            in_blk = s
            continue
        if s.startswith("end "):
            in_blk = None
            continue
        if in_blk == "begin species":
            n_states += 1
        elif in_blk == "begin reactions":
            n_rxns += 1
        elif in_blk == "begin groups":
            n_groups += 1
    return n_states, n_rxns, n_groups


def main() -> None:
    parser = argparse.ArgumentParser(description="Download BioNetGen .net models and write manifest.json.")
    parser.add_argument("--skip-download", action="store_true", help="Reuse existing files if present.")
    args = parser.parse_args()

    BNG_DIR.mkdir(parents=True, exist_ok=True)
    manifest = []

    for spec in BNG_MODELS:
        net_path = BNG_DIR / spec["filename"]
        sha256, dl_date, nbytes = download_file(
            spec["download_url"], net_path, skip_existing=args.skip_download
        )
        n_states, n_rxns, n_obs = count_bng_dimensions(net_path)

        entry = {
            "model_id": spec["model_id"],
            "name": spec["name"],
            "filename": spec["filename"],
            "download_url": spec["download_url"],
            "download_date": dl_date,
            "sha256": sha256,
            "bytes": nbytes,
            "n_states": n_states,
            "n_rxns": n_rxns,
            "n_observables": n_obs,
            "default_tspan": spec["default_tspan"],
        }

        gdat_spec = spec.get("reference_gdat")
        if gdat_spec is not None:
            gdat_path = BNG_DIR / gdat_spec["filename"]
            g_sha, g_date, g_bytes = download_file(
                gdat_spec["download_url"], gdat_path, skip_existing=args.skip_download
            )
            entry["reference_gdat"] = {
                "filename": gdat_spec["filename"],
                "download_url": gdat_spec["download_url"],
                "download_date": g_date,
                "sha256": g_sha,
                "bytes": g_bytes,
            }

        manifest.append(entry)
        print(
            f"{spec['model_id']}: n_states={n_states}, n_rxns={n_rxns}, "
            f"n_observables={n_obs}, sha256={sha256[:12]}..."
        )

    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote manifest to {MANIFEST_PATH}")


if __name__ == "__main__":
    main()
