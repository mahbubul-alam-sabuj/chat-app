import json
from datetime import datetime
from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Query
from ..security import verify_token
from ..redis_client import get_redis_client
from ..ws_manager import ws_manager
from ..pubsub import publish_event

router = APIRouter(tags=["websocket"])

async def set_presence(redis_client, user_id: int, online: bool) -> None:
    key = f"presence:user:{user_id}"
    value = {"online": online, "lastSeenAt": None}
    if not online:
        value["lastSeenAt"] = datetime.utcnow().isoformat()
    await redis_client.set(key, json.dumps(value), ex=60)
    await publish_event("presence.updated", {"userId": user_id, "online": online, "lastSeenAt": value["lastSeenAt"]})

async def get_user_id(token: str | None = Query(None)) -> int:
    if not token:
        raise ValueError("Missing token")
    user_id = verify_token(token)
    if not user_id:
        raise ValueError("Unauthorized")
    return int(user_id)

@router.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket, token: str = Query(None)):
    try:
        user_id = await get_user_id(token)
    except ValueError:
        await websocket.close(code=1008)
        return
    await ws_manager.connect(user_id, websocket)
    redis_client = get_redis_client()
    await set_presence(redis_client, user_id, True)
    try:
        while True:
            data = await websocket.receive_text()
            if not data:
                continue
            try:
                payload = json.loads(data)
            except json.JSONDecodeError:
                continue
            event_type = payload.get("type")
            if event_type == "typing.start":
                conversation_id = payload.get("conversationId")
                await redis_client.set(f"typing:{conversation_id}:{user_id}", "1", ex=5)
                await publish_event("typing.updated", {"conversationId": conversation_id, "userId": user_id, "typing": True})
            elif event_type == "typing.stop":
                conversation_id = payload.get("conversationId")
                await redis_client.delete(f"typing:{conversation_id}:{user_id}")
                await publish_event("typing.updated", {"conversationId": conversation_id, "userId": user_id, "typing": False})
            elif event_type == "ping":
                await redis_client.expire(f"presence:user:{user_id}", 60)
                await websocket.send_json({"type": "pong"})
    except WebSocketDisconnect:
        pass
    finally:
        ws_manager.disconnect(user_id, websocket)
        await set_presence(redis_client, user_id, False)
