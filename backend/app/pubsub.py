import asyncio
import json
from typing import Any
from .redis_client import get_redis_client
from .ws_manager import ws_manager

PRESENCE_CHANNEL = "chatapp:events"

async def publish_event(event_type: str, payload: dict[str, Any]) -> None:
    await get_redis_client()
    await get_redis_client().publish(PRESENCE_CHANNEL, json.dumps({"type": event_type, "payload": payload}))

async def event_loop() -> None:
    client = get_redis_client()
    pubsub = client.pubsub(ignore_subscribe_messages=True)
    await pubsub.subscribe(PRESENCE_CHANNEL)
    async for message in pubsub.listen():
        if message is None:
            await asyncio.sleep(0.1)
            continue
        data = message["data"]
        if isinstance(data, str):
            try:
                event = json.loads(data)
            except json.JSONDecodeError:
                continue
            await dispatch_event(event.get("type"), event.get("payload"))

async def dispatch_event(event_type: str | None, payload: dict[str, Any] | None) -> None:
    if not event_type or not payload:
        return
    if event_type == "message.created":
        participant_ids = payload.get("participantIds")
        if isinstance(participant_ids, list):
            for recipient_id in participant_ids:
                if isinstance(recipient_id, int):
                    await ws_manager.send_personal_message(recipient_id, {"type": "message.created", "payload": payload})
        else:
            recipient_id = payload.get("toUserId")
            if isinstance(recipient_id, int):
                await ws_manager.send_personal_message(recipient_id, {"type": "message.created", "payload": payload})
    elif event_type == "presence.updated":
        user_id = payload.get("userId")
        if isinstance(user_id, int):
            await ws_manager.broadcast({"type": "presence.updated", "payload": payload})
    elif event_type == "typing.updated":
        conversation_id = payload.get("conversationId")
        if isinstance(conversation_id, int):
            await ws_manager.broadcast({"type": "typing.updated", "payload": payload})
    elif event_type == "message.read":
        await ws_manager.broadcast({"type": "message.read", "payload": payload})
