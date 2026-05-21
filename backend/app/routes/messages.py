from datetime import timezone
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from ..crud import (
    create_message,
    get_conversation_by_id,
    get_conversation_participant_ids,
    get_messages_after,
    get_messages_before,
    get_or_create_direct_conversation,
    mark_messages_read,
)
from ..deps import get_current_user, get_db_session
from ..push import send_push_notification
from ..pubsub import publish_event
from ..redis_client import get_json
from ..schemas import (
    MessageCreate,
    MessageOut,
    MessageReadRequest,
    MessageSyncResponse,
    SendMessageResponse,
)

router = APIRouter(prefix="/messages", tags=["messages"])

@router.post("", response_model=SendMessageResponse)
async def send_message(payload: MessageCreate, current_user=Depends(get_current_user), db: AsyncSession = Depends(get_db_session)):
    if payload.conversationId is None and payload.toUserId is None:
        raise HTTPException(status_code=400, detail="conversationId or toUserId is required")
    if payload.toUserId == current_user.id:
        raise HTTPException(status_code=400, detail="Recipient must differ from sender")
    if payload.conversationId is not None:
        conversation = await get_conversation_by_id(db, payload.conversationId)
        if not conversation:
            raise HTTPException(status_code=404, detail="Conversation not found")
        participant_ids = await get_conversation_participant_ids(db, conversation.id)
        if current_user.id not in participant_ids:
            raise HTTPException(status_code=403, detail="Not a member of this conversation")
        if conversation.is_group and payload.toUserId is not None:
            raise HTTPException(status_code=400, detail="Group messages must not set toUserId")
        if not conversation.is_group and payload.toUserId is not None and payload.toUserId not in participant_ids:
            raise HTTPException(status_code=400, detail="Recipient not part of conversation")
        if not conversation.is_group and payload.toUserId is None:
            recipient_ids = [uid for uid in participant_ids if uid != current_user.id]
            payload.toUserId = recipient_ids[0] if recipient_ids else None
        to_user_id = payload.toUserId
    else:
        conversation = await get_or_create_direct_conversation(db, current_user.id, payload.toUserId)
        participant_ids = await get_conversation_participant_ids(db, conversation.id)
        to_user_id = payload.toUserId
    created_at = payload.createdAt
    if created_at.tzinfo is None:
        created_at = created_at.replace(tzinfo=timezone.utc)
    else:
        created_at = created_at.astimezone(timezone.utc)
    message, created = await create_message(
        db,
        conversation.id,
        current_user.id,
        to_user_id,
        payload.requestId,
        payload.content,
        created_at,
    )
    if created:
        recipients = [uid for uid in participant_ids if uid != current_user.id]
        await publish_event(
            "message.created",
            {
                "messageId": message.id,
                "conversationId": message.conversation_id,
                "fromUserId": message.from_user_id,
                "toUserId": message.to_user_id,
                "participantIds": recipients,
                "content": message.content,
                "status": message.status,
                "createdAt": message.created_at.astimezone(timezone.utc).isoformat(),
            },
        )
        if not conversation.is_group:
            for recipient_id in recipients:
                presence = await get_json(f"presence:user:{recipient_id}")
                if not presence or presence.get("online") is not True:
                    await send_push_notification(
                        db,
                        recipient_id,
                        title="New message",
                        body=payload.content,
                        data={"conversationId": conversation.id, "messageId": message.id},
                    )
    return {
        "message": {
            "messageId": message.id,
            "conversationId": message.conversation_id,
            "fromUserId": message.from_user_id,
            "toUserId": message.to_user_id,
            "content": message.content,
            "status": message.status,
            "createdAt": message.created_at.astimezone(timezone.utc),
        },
        "fromMessageRequestId": payload.requestId,
    }

@router.get("/sync", response_model=MessageSyncResponse)
async def sync_messages(
    lastMessageId: int = Query(0, ge=0),
    conversationId: int | None = Query(None),
    beforeMessageId: int | None = Query(None),
    limit: int = Query(50, ge=1, le=200),
    current_user=Depends(get_current_user),
    db: AsyncSession = Depends(get_db_session),
):
    if beforeMessageId is not None:
        if conversationId is None:
            raise HTTPException(status_code=400, detail="conversationId is required when using beforeMessageId")
        messages = await get_messages_before(db, current_user.id, conversationId, beforeMessageId, limit)
    else:
        messages = await get_messages_after(db, current_user.id, lastMessageId, limit)
    output = [
        MessageOut(
            messageId=m.id,
            conversationId=m.conversation_id,
            fromUserId=m.from_user_id,
            toUserId=m.to_user_id,
            content=m.content,
            status=m.status,
            createdAt=m.created_at,
        )
        for m in messages
    ]
    has_more = len(output) == limit
    next_cursor = output[-1].messageId if output else None
    return {"messages": output, "nextCursor": next_cursor, "hasMore": has_more}

@router.post("/read")
async def mark_messages_as_read(
    payload: MessageReadRequest,
    current_user=Depends(get_current_user),
    db: AsyncSession = Depends(get_db_session),
):
    if not payload.messageIds:
        raise HTTPException(status_code=400, detail="messageIds cannot be empty")
    updated_count, conversation_read_times = await mark_messages_read(db, current_user.id, payload.messageIds)
    await publish_event(
        "message.read",
        {
            "userId": current_user.id,
            "messageIds": payload.messageIds,
            "conversationReadTimes": [
                {"conversationId": conversation_id, "lastReadAt": last_read_at.isoformat()}
                for conversation_id, last_read_at in conversation_read_times.items()
            ],
        },
    )
    return {"readCount": updated_count}
