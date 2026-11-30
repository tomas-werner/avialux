from logging.config import fileConfig
import os

from alembic import context
from atlas.config import Settings
from atlas.db import build_engine
from atlas.models import Base

config = context.config
if config.config_file_name:
    fileConfig(config.config_file_name)
settings = Settings.from_environment()
url = os.getenv("ATLAS_MIGRATION_DATABASE_URL", settings.database_url)


def run_offline():
    context.configure(url=url, target_metadata=Base.metadata, literal_binds=True, dialect_opts={"paramstyle": "named"}, include_schemas=True)
    with context.begin_transaction():
        context.run_migrations()


def run_online():
    engine = build_engine(url)
    with engine.connect() as connection:
        context.configure(connection=connection, target_metadata=Base.metadata, include_schemas=True, render_as_batch=engine.dialect.name == "sqlite")
        with context.begin_transaction():
            context.run_migrations()
    engine.dispose()


if context.is_offline_mode():
    run_offline()
else:
    run_online()

