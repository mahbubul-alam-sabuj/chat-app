from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from ..crud import (
    add_conversation_participants,
    create_conversation,
    get_conversation_participant_ids,
    get_conversations,
    get_latest_message,
    get_unread_count,
    get_users_by_ids,
)
from ..deps import get_current_user, get_db_session
from ..schemas import (
    ConversationCreateRequest,
    ConversationItem,
    ConversationContact,
    MessageOut,
)
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from ..crud import (
    add_conversation_participants,
    create_conversation,
    get_conversation_participant_ids,
    get_conversations,
    get_latest_message,
    get_or_create_direct_conversation,
    get_unread_count,
    get_users_by_ids,
)
from ..deps import get_current_user, get_db_session
from ..schemas import (
    ConversationCreateRequest,
    ConversationItem,
    ConversationContact,
    MessageOut,
)

router = APIRouter(prefix="/conversations", tags=["conversations"])

@router.post("", response_model=ConversationItem)
async def create_conversation_endpoint(
    payload: ConversationCreateRequest,
    current_user=Depends(get_current_user),
    db: AsyncSession = Depends(get_db_session),
):
    participant_ids = list(dict.fromkeys(payload.participantIds + [current_user.id]))
    if len(participant_ids) < 2:
        raise HTTPException(status_code=400, detail="Need at least one other participant")
    if len(participant_ids) == 2:
        other_id = next(uid for uid in participant_ids if uid != current_user.id)
        conversation = await get_or_create_direct_conversation(db, current_user.id, other_id)
        users = await get_users_by_ids(db, [current_user.id, other_id])
        other_user = next(u for u in users if u.id != current_user.id)
        return ConversationItem(
            conversationId=conversation.id,
            isGroup=False,
            name=None,
            contact=ConversationContact(userId=other_user.id, name=other_user.name, avatarUrl=other_user.avatar_url),
            participants=None,
            lastMessage=None,
            unreadCount=0,
        )
    conversation = await create_conversation(db, payload.name, is_group=True)
    await add_conversation_participants(db, conversation.id, participant_ids)
    participants = await get_users_by_ids(db, participant_ids)
    return ConversationItem(
        conversationId=conversation.id,
        isGroup=True,
        name=conversation.name,
        contact=None,
        participants=[
            ConversationContact(userId=user.id, name=user.name, avatarUrl=user.avatar_url)
            for user in participants
        ],
        lastMessage=None,
        unreadCount=0,
    )

@router.get("", response_model=list[ConversationItem])
async def list_conversations(current_user=Depends(get_current_user), db: AsyncSession = Depends(get_db_session)):
    conversations = await get_conversations(db, current_user.id)
    items: list[ConversationItem] = []
    for conversation in conversations:
        participant_ids = await get_conversation_participant_ids(db, conversation.id)
        users = await get_users_by_ids(db, participant_ids)
        last_message = await get_latest_message(db, conversation.id)
        unread_count = await get_unread_count(db, conversation.id, current_user.id)
        if conversation.is_group:
            participants = [
                ConversationContact(userId=user.id, name=user.name, avatarUrl=user.avatar_url)
                for user in users
            ]
            contact = None
        else:
            other_user = next((user for user in users if user.id != current_user.id), None)
            contact = ConversationContact(
                userId=other_user.id,
                name=getattr(other_user, "name", None),
                avatarUrl=getattr(other_user, "avatar_url", None),
            ) if other_user else None
            participants = None
        items.append(
            ConversationItem(
                conversationId=conversation.id,
                isGroup=conversation.is_group,
                name=conversation.name,
                contact=contact,
                participants=participants,
                lastMessage=MessageOut(
                    messageId=last_message.id,
                    conversationId=last_message.conversation_id,
                    fromUserId=last_message.from_user_id,
                    toUserId=last_message.to_user_id,
                    content=last_message.content,
                    status=last_message.status,
                    createdAt=last_message.created_at,
                ) if last_message else None,
                unreadCount=unread_count,
            )
        )
    return items
