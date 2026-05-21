import json
from typing import Any
import redis.asyncio as redis
from .config import get_settings

settings = get_settings()

redis_client: redis.Redis | None = None

def get_redis_client() -> redis.Redis:
    global redis_client
    if redis_client is None:
        redis_client = redis.from_url(settings.redis_url, decode_responses=True)
    return redis_client

async def close_redis_client() -> None:
    global redis_client
    if redis_client is not None:
        await redis_client.close()
        redis_client = None

async def publish(channel: str, payload: dict[str, Any]) -> None:
    client = get_redis_client()
    await client.publish(channel, json.dumps(payload))

async def get_json(key: str) -> dict[str, Any] | None:
    client = get_redis_client()
    payload = await client.get(key)
    if not payload:
        return None
    return json.loads(payload)
