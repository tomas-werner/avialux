"""Package the project source for an owner-private demonstration download.

Run before the frontend build. Generated ZIPs, dependencies, runtime data and
secrets are excluded. This does not publish, change Git state or expose a token.
"""
from __future__ import annotations

import argparse
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import zipfile


SOURCE_ROOTS = {"frontend", "backend", "docs", "infra", "examples"}
SOURCE_FILES = {
    "README.md", "package.json", "package-lock.json", "compose.yaml",
    ".gitignore", ".env.example", ".openai/hosting.json",
}
EXCLUDED_PARTS = {
    ".git", ".venv", "node_modules", "dist", "__pycache__", ".pytest_cache",
    ".mypy_cache", "artifacts", "coverage", "output",
}
EXCLUDED_SUFFIXES = {".zip", ".db", ".sqlite", ".sqlite3", ".pyc", ".pem", ".key"}


def source_files(root: Path) -> list[Path]:
    if (root / ".git").exists():
        result = subprocess.run(
            ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"],
            cwd=root, check=True, capture_output=True,
        )
        candidates = result.stdout.decode("utf-8").split("\0")
    else:
        # A downloaded source ZIP has no Git metadata. Its manifest provides
        # the explicit file inventory, without scanning runtime/user data.
        manifest = json.loads((root / "SOURCE_MANIFEST.json").read_text("utf-8"))
        hashes = manifest.get("sha256")
        if not isinstance(hashes, dict) or not all(isinstance(name, str) for name in hashes):
            raise ValueError("Invalid source manifest")
        candidates = list(hashes)
    paths = []
    for relative in sorted(set(candidates)):
        if not relative:
            continue
        path = Path(relative)
        if path.is_absolute() or ".." in path.parts:
            raise ValueError("Invalid source path")
        if path.parts[:3] == ("frontend", "public", "downloads"):
            continue
        if relative not in SOURCE_FILES and path.parts[0] not in SOURCE_ROOTS:
            continue
        if any(part in EXCLUDED_PARTS or part.endswith(".egg-info") for part in path.parts):
            continue
        if path.name.startswith(".env") and path.name != ".env.example":
            continue
        if path.suffix in EXCLUDED_SUFFIXES:
            continue
        full = root / path
        if full.is_symlink() or not full.is_file():
            continue
        if root not in full.resolve().parents:
            raise ValueError("Source path is outside the project")
        paths.append(path)
    required = {"README.md", "package.json", "compose.yaml", "backend/pyproject.toml", "frontend/src/App.tsx"}
    if not required.issubset({path.as_posix() for path in paths}):
        raise ValueError("Incomplete project source; archive was not generated")
    return paths


def export(root: Path, output: Path) -> tuple[int, str]:
    paths = source_files(root)
    if output.suffix != ".zip":
        raise ValueError("Output must be a ZIP file")
    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix(".zip.tmp")
    hashes: dict[str, str] = {}
    try:
        with zipfile.ZipFile(temporary, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
            for relative in paths:
                payload = (root / relative).read_bytes()
                name = relative.as_posix()
                hashes[name] = sha256(payload).hexdigest()
                archive.writestr("Atlas_Finance/" + name, payload)
            archive.writestr("Atlas_Finance/SOURCE_MANIFEST.json", json.dumps({
                "format": 1,
                "project": "Atlas Finance",
                "source_file_count": len(hashes),
                "sha256": hashes,
            }, ensure_ascii=False, indent=2) + "\n")
        with zipfile.ZipFile(temporary) as check:
            if check.testzip() is not None:
                raise ValueError("ZIP verification failed")
        temporary.replace(output)
    finally:
        if temporary.exists():
            temporary.unlink()
    return len(paths), sha256(output.read_bytes()).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    output = args.output.resolve()
    count, digest = export(root, output)
    print(json.dumps({"source_files": count, "output": str(output), "archive_sha256": digest}))


if __name__ == "__main__":
    main()
