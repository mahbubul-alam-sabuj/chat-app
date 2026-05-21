from __future__ import annotations
import os
from pathlib import Path
from typing import Any
import firebase_admin
from firebase_admin import credentials, messaging
from sqlalchemy.ext.asyncio import AsyncSession

def _get_service_account_path() -> str:
    key_path = os.environ.get("FIREBASE_SERVICE_ACCOUNT_PATH")
    if key_path:
        return key_path
    return str(Path(__file__).resolve().parents[1] / "service_account.json")

def _initialize_firebase() -> None:
    try:
        firebase_admin.get_app()
        return
    except ValueError:
        pass
    key_path = _get_service_account_path()
    if not os.path.exists(key_path):
        raise FileNotFoundError(f"Firebase service account JSON not found at: {key_path}")
    cred = credentials.Certificate(key_path)
    firebase_admin.initialize_app(cred)

async def send_push_notification(
    session: AsyncSession,
    user_id: int,
    title: str,
    body: str,
    data: dict[str, Any],
) -> None:
    try:
        _initialize_firebase()
        topic = f"user_{user_id}"
        message = messaging.Message(
            topic=topic,
            notification=messaging.Notification(title=title, body=body),
            data={k: str(v) for k, v in data.items()},
        )
        messaging.send(message)
    except Exception as e:
        print(f"FCM send failed for user:{user_id} title={title} error={e}")
