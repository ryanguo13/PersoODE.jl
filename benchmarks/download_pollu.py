#!/usr/bin/env python3
"""Download the Verwer (1994) POLLU benchmark from SciMLBenchmarks.jl and record provenance."""

from __future__ import annotations

import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import Request, urlopen

URL = "https://raw.githubusercontent.com/SciML/SciMLBenchmarks.jl/master/benchmarks/StiffODE/Pollution.jmd"
USER_AGENT = "PersoODE.jl-benchmark-downloader/1.0"


def main() -> None:
    benchmarks_dir = Path(__file__).resolve().parent
    out_dir = benchmarks_dir / "models" / "pollu"
    out_dir.mkdir(parents=True, exist_ok=True)

    jmd_path = out_dir / "Pollution.jmd"
    manifest_path = out_dir / "manifest.json"

    req = Request(URL, headers={"User-Agent": USER_AGENT})
    with urlopen(req, timeout=60) as resp:
        data = resp.read()
        http_status = getattr(resp, "status", None) or resp.getcode()
        etag = resp.headers.get("ETag")
        last_modified = resp.headers.get("Last-Modified")

    jmd_path.write_bytes(data)
    sha256 = hashlib.sha256(data).hexdigest()

    manifest = {
        "benchmark_id": "POLLU",
        "source_url": URL,
        "local_file": str(jmd_path.relative_to(benchmarks_dir).as_posix()),
        "bytes": len(data),
        "sha256": sha256,
        "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
        "http_status": http_status,
        "etag": etag,
        "last_modified": last_modified,
    }
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    print(f"Downloaded: {jmd_path}")
    print(f"Bytes: {len(data)}")
    print(f"SHA-256: {sha256}")
    print(f"Manifest: {manifest_path}")


if __name__ == "__main__":
    main()
