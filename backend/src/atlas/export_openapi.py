"""Export the API contract without connecting to the database."""
import argparse
import json
from pathlib import Path

from .config import Settings
from .main import create_app


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    app = create_app(Settings(environment="test", dev_auth=False, database_url="sqlite:///:memory:"))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(app.openapi(), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"OpenAPI exported to {args.output}")


if __name__ == "__main__":
    main()

