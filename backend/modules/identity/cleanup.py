"""Purge expired demo data in a single transaction with its owner."""

import time

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from core.database import SessionLocal
from modules.identity.models import User
from modules.inclusion.models import PrivateRequest, SelectedBarrier
from modules.planner.models import Activity
from modules.wellbeing.models import Assessment


def purge_expired(db: Session) -> int:
    # Allow in-flight requests to finish. Never infer expiry from missing metadata.
    expired = (User.is_demo.is_(True), User.demo_expires_at <= int(time.time()) - 300)
    ids = db.scalars(
        select(User.id).where(*expired).order_by(User.demo_expires_at).limit(100)
    ).all()
    if not ids:
        return 0
    for model in (SelectedBarrier, PrivateRequest, Activity, Assessment):
        db.execute(delete(model).where(model.user_id.in_(ids)))
    return db.execute(delete(User).where(*expired, User.id.in_(ids))).rowcount


if __name__ == "__main__":
    with SessionLocal.begin() as session:
        count = purge_expired(session)
    print(f"Expired demo sessions removed: {count}")
