import asyncio
from fastapi import FastAPI
from .db import engine, Base, ensure_user_schema
from .routes.messages import router as messages_router
from .routes.ws import router as ws_router
from .routes.presence import router as presence_router
from .routes.conversations import router as conversations_router
from .routes.devices import router as devices_router
from .routes.auth import router as auth_router
from .pubsub import event_loop
from .redis_client import get_redis_client, close_redis_client

app = FastAPI(title="ChatApp API", version="0.1.0")
app.include_router(messages_router)
app.include_router(ws_router)
app.include_router(presence_router)
app.include_router(conversations_router)
app.include_router(devices_router)
app.include_router(auth_router)
pubsub_task: asyncio.Task | None = None

@app.on_event("startup")
async def on_startup():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    await ensure_user_schema()
    get_redis_client()
    global pubsub_task
    pubsub_task = asyncio.create_task(event_loop())

@app.on_event("shutdown")
async def on_shutdown():
    global pubsub_task
    if pubsub_task is not None:
        pubsub_task.cancel()
        try:
            await pubsub_task
        except asyncio.CancelledError:
            pass
    await close_redis_client()

@app.get("/health")
async def health():
    return {"status": "ok"}
