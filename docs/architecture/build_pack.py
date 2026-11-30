"""Assemble the additive SQL installer and the documentation archive.

No database or network access. Run after validation of the source SQL files.
All entries are explicit project documentation; no credentials or runtime data.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil
import zipfile

ROOT = Path(__file__).resolve().parent
PROJECT = ROOT.parent.parent
SQL_FILES = [
    "01_schema.sql",
    "02_security.sql",
    "03_workflow.sql",
    "04_catalog_and_views.sql",
]


def main() -> None:
    validation = json.loads((ROOT / "tests" / "validation_result.json").read_text(encoding="utf-8"))
    if not validation.get("ok") or not validation.get("checks"):
        raise RuntimeError("A successful validation report is required before packaging")
    for filename in [*SQL_FILES, "05_api_queries.sql"]:
        validated_hashes = [value for key, value in validation["inputs"].items()
                            if Path(key).name == filename]
        current_hash = hashlib.sha256((ROOT / "sql" / filename).read_bytes()).hexdigest()
        if validated_hashes != [current_hash]:
            raise RuntimeError(f"SQL changed since validation: {filename}")
    combined = ROOT / "sql" / "Atlas_Finance_Architecture.sql"
    fragments = [
        "-- Atlas Finance — installation additive atlas_next, cible PostgreSQL 16.\n"
        "-- Prérequis : migrations existantes jusqu'à 0002_reversible_management.\n"
        "-- Proposition de préproduction ; aucun moteur métier ni endpoint n'est créé.\n"
        "-- Fichier assemblé par docs/architecture/build_pack.py.\n"
        "-- Installer UNE FOIS avec psql --set=ON_ERROR_STOP=1.\n"
        "-- Ne pas exécuter également les fragments 01–04.\n\nBEGIN;\n"
    ]
    for filename in SQL_FILES:
        fragments.append(f"\n-- Début {filename}\n")
        fragments.append((ROOT / "sql" / filename).read_text(encoding="utf-8"))
        fragments.append(f"\n-- Fin {filename}\n")
    fragments.append("\nCOMMIT;\n")
    combined.write_text("".join(fragments), encoding="utf-8")

    relative_files = [
        "README.md", "ARCHITECTURE_INTEGRATION.md", "SECURITE_ET_MIGRATION.md",
        "VALIDATION.md", "build_pack.py", "tests/integration_pglite.mjs",
        "tests/atlas_v0_3_baseline.sql", "tests/validation_result.json",
        "sql/Atlas_Finance_Architecture.sql", "sql/05_api_queries.sql",
        *["sql/" + filename for filename in SQL_FILES],
    ]
    contents = {name: (ROOT / name).read_bytes() for name in relative_files}
    manifest = {
        "project": "Atlas Finance",
        "deliverable": "Architecture and additive SQL integration proposal",
        "extension_version": "1.0.0",
        "target": "PostgreSQL 16, existing Alembic 0002_reversible_management",
        "files": {name: hashlib.sha256(data).hexdigest() for name, data in contents.items()},
    }
    downloads = PROJECT / "frontend" / "public" / "downloads"
    downloads.mkdir(parents=True, exist_ok=True)
    archive = downloads / "Atlas_Finance_Architecture_SQL_v1.zip"
    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as output:
        for name, data in contents.items():
            output.writestr("Atlas_Finance_Architecture/" + name, data)
        output.writestr("Atlas_Finance_Architecture/MANIFEST.json",
                        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    with zipfile.ZipFile(archive) as verify:
        assert verify.testzip() is None
        assert len(verify.namelist()) == len(contents) + 1
        for name, digest in manifest["files"].items():
            assert hashlib.sha256(verify.read("Atlas_Finance_Architecture/" + name)).hexdigest() == digest
    shutil.copy2(combined, downloads / combined.name)
    print(json.dumps({"archive": str(archive), "sql": str(combined),
                      "entries": len(contents) + 1, "bytes": archive.stat().st_size,
                      "sha256": hashlib.sha256(archive.read_bytes()).hexdigest()}, ensure_ascii=False))


if __name__ == "__main__":
    main()
