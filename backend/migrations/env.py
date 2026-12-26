from alembic import context

from core.database import Base, engine
from modules.identity.models import User  # Register user metadata.
from modules.inclusion.models import PrivateRequest, SelectedBarrier
from modules.wellbeing.models import Assessment
from modules.planner.models import Activity

if context.is_offline_mode():
    context.configure(url=engine.url, target_metadata=Base.metadata, literal_binds=True)
    with context.begin_transaction():
        context.run_migrations()
else:
    with engine.connect() as connection:
        context.configure(connection=connection, target_metadata=Base.metadata)
        with context.begin_transaction():
            context.run_migrations()
