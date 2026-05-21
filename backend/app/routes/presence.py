from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from ..pubsub import publish_event
from ..redis_client import get_json, get_redis_client
from ..deps import get_current_user

router = APIRouter(prefix="/presence", tags=["presence"])

class TypingRequest(BaseModel):
    conversationId: int
    typing: bool

@router.get("/{user_id}")
async def get_presence(user_id: int, current_user=Depends(get_current_user)):
    presence = await get_json(f"presence:user:{user_id}")
    if presence is None:
        raise HTTPException(status_code=404, detail="Presence not found")
    return presence

@router.post("/typing")
async def update_typing(payload: TypingRequest, current_user=Depends(get_current_user)):
    redis_client = get_redis_client()
    key = f"typing:{payload.conversationId}:{current_user.id}"
    if payload.typing:
        await redis_client.set(key, "1", ex=5)
    else:
        await redis_client.delete(key)
    await publish_event(
        "typing.updated",
        {
            "conversationId": payload.conversationId,
            "userId": current_user.id,
            "typing": payload.typing,
        },
    )
    return {"conversationId": payload.conversationId, "typing": payload.typing}
