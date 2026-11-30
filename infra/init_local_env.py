#!/usr/bin/env python3
"""Create development-only credentials without printing or overwriting them."""

from pathlib import Path
import os
import secrets
import sys


def main() -> int:
    target = Path(__file__).resolve().parent.parent / ".env"
    content = (
        "# Atlas Finance — local development only. Do not commit or share.\n"
        f"ATLAS_POSTGRES_PASSWORD={secrets.token_hex(32)}\n"
        f"ATLAS_MIGRATION_PASSWORD={secrets.token_hex(32)}\n"
        f"ATLAS_APP_PASSWORD={secrets.token_hex(32)}\n"
    )
    try:
        fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    except FileExistsError:
        print("Le fichier .env existe déjà : aucune modification effectuée.", file=sys.stderr)
        print("Conservez ses valeurs si un volume PostgreSQL existe déjà.", file=sys.stderr)
        return 1
    with os.fdopen(fd, "w", encoding="utf-8") as stream:
        stream.write(content)
    print("Configuration locale créée dans .env ; aucun secret affiché.")
    print("Démarrage : docker compose up --build")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
