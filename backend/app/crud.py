import datetime
from sqlalchemy import select, insert, update, func, desc, or_, exists
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from .models import Conversation, ConversationParticipant, Message, User, UserDevice

async def get_messages_before(session: AsyncSession, user_id: int, conversation_id: int, before_message_id: int, limit: int) -> list[Message]:
    stmt = (
        select(Message)
        .join(ConversationParticipant, Message.conversation_id == ConversationParticipant.conversation_id)
        .where(
            ConversationParticipant.user_id == user_id,
            Message.conversation_id == conversation_id,
            Message.id < before_message_id,
        )
        .order_by(desc(Message.id))
        .limit(limit)
    )
    result = await session.execute(stmt)
    return result.scalars().all()

async def get_user(session: AsyncSession, user_id: int) -> User | None:
    result = await session.execute(select(User).where(User.id == user_id))
    return result.scalar_one_or_none()

async def get_user_by_email(session: AsyncSession, email: str) -> User | None:
    result = await session.execute(select(User).where(User.email == email.lower()))
    return result.scalar_one_or_none()

async def create_user(session: AsyncSession, name: str, email: str, password_hash: str) -> User:
    stmt = insert(User).values(
        name=name,
        email=email.lower(),
        password_hash=password_hash,
    ).returning(User)
    result = await session.execute(stmt)
    user = result.scalar_one()
    await session.commit()
    return user

async def get_direct_conversation(session: AsyncSession, user1_id: int, user2_id: int) -> Conversation | None:
    if user1_id == user2_id:
        return None
    stmt = (
        select(Conversation)
        .join(ConversationParticipant)
        .where(
            Conversation.is_group == False,
            ConversationParticipant.user_id.in_([user1_id, user2_id]),
        )
        .group_by(Conversation.id)
        .having(func.count(ConversationParticipant.user_id) == 2)
    )
    result = await session.execute(stmt)
    return result.scalar_one_or_none()

async def create_conversation(session: AsyncSession, name: str | None = None, is_group: bool = False) -> Conversation:
    stmt = insert(Conversation).values(name=name, is_group=is_group)
    result = await session.execute(stmt.returning(Conversation))
    return result.scalar_one()

async def add_conversation_participants(session: AsyncSession, conversation_id: int, user_ids: list[int]) -> None:
    unique_ids = list(dict.fromkeys(user_ids))
    values = [
        {"conversation_id": conversation_id, "user_id": user_id}
        for user_id in unique_ids
    ]
    await session.execute(insert(ConversationParticipant).values(values))
    await session.commit()

async def get_or_create_direct_conversation(session: AsyncSession, from_user_id: int, to_user_id: int) -> Conversation:
    conversation = await get_direct_conversation(session, from_user_id, to_user_id)
    if conversation:
        return conversation
    conversation = await create_conversation(session, is_group=False)
    await add_conversation_participants(session, conversation.id, [from_user_id, to_user_id])
    return conversation

async def get_conversation_by_id(session: AsyncSession, conversation_id: int) -> Conversation | None:
    result = await session.execute(select(Conversation).where(Conversation.id == conversation_id))
    return result.scalar_one_or_none()

async def get_conversation_participant_ids(session: AsyncSession, conversation_id: int) -> list[int]:
    result = await session.execute(
        select(ConversationParticipant.user_id).where(ConversationParticipant.conversation_id == conversation_id)
    )
    return [row[0] for row in result.all()]

async def get_users_by_ids(session: AsyncSession, user_ids: list[int]) -> list[User]:
    if not user_ids:
        return []
    result = await session.execute(select(User).where(User.id.in_(user_ids)))
    return result.scalars().all()

async def get_all_users(session: AsyncSession, exclude_user_id: int) -> list[User]:
    result = await session.execute(select(User).where(User.id != exclude_user_id).order_by(User.name))
    return result.scalars().all()

async def create_message(
    session: AsyncSession,
    conversation_id: int,
    from_user_id: int,
    to_user_id: int | None,
    client_request_id: str,
    content: str,
    created_at,
) -> tuple[Message, bool]:
    stmt = insert(Message).values(
        conversation_id=conversation_id,
        from_user_id=from_user_id,
        to_user_id=to_user_id,
        client_request_id=client_request_id,
        content=content,
        created_at=created_at,
        status="SYNCED",
    ).returning(Message)
    try:
        result = await session.execute(stmt)
        message = result.scalar_one()
        await session.execute(
            update(Conversation)
            .where(Conversation.id == conversation_id)
            .values(last_message_id=message.id)
        )
        await session.commit()
        return message, True
    except IntegrityError:
        await session.rollback()
        result = await session.execute(select(Message).where(Message.client_request_id == client_request_id))
        return result.scalar_one(), False

async def get_messages_after(session: AsyncSession, user_id: int, last_message_id: int, limit: int) -> list[Message]:
    stmt = (
        select(Message)
        .join(ConversationParticipant, Message.conversation_id == ConversationParticipant.conversation_id)
        .where(
            ConversationParticipant.user_id == user_id,
            Message.id > last_message_id,
        )
        .order_by(Message.id)
        .limit(limit)
    )
    result = await session.execute(stmt)
    return result.scalars().all()

async def get_conversations(session: AsyncSession, user_id: int) -> list[Conversation]:
    stmt = (
        select(Conversation)
        .join(ConversationParticipant)
        .where(ConversationParticipant.user_id == user_id)
        .order_by(desc(Conversation.last_message_id))
    )
    result = await session.execute(stmt)
    return result.scalars().all()

async def get_latest_message(session: AsyncSession, conversation_id: int) -> Message | None:
    stmt = (
        select(Message)
        .where(Message.conversation_id == conversation_id)
        .order_by(Message.id.desc())
        .limit(1)
    )
    result = await session.execute(stmt)
    return result.scalars().first()

async def get_unread_count(session: AsyncSession, conversation_id: int, user_id: int) -> int:
    stmt = (
        select(func.count())
        .select_from(Message)
        .join(
            ConversationParticipant,
            (ConversationParticipant.conversation_id == Message.conversation_id)
            & (ConversationParticipant.user_id == user_id),
        )
        .where(
            Message.conversation_id == conversation_id,
            Message.from_user_id != user_id,
            (ConversationParticipant.last_read_at == None)
            | (Message.created_at > ConversationParticipant.last_read_at),
        )
    )
    result = await session.execute(stmt)
    return result.scalar_one() or 0

async def mark_messages_read(session: AsyncSession, user_id: int, message_ids: list[int]) -> tuple[int, dict[int, datetime.datetime]]:
    if not message_ids:
        return 0, {}
    stmt = (
        select(Message.conversation_id, func.max(Message.created_at).label("last_read_at"))
        .where(Message.id.in_(message_ids))
        .group_by(Message.conversation_id)
    )
    result = await session.execute(stmt)
    conversation_read_times = {row[0]: row[1] for row in result.all()}
    if not conversation_read_times:
        return 0, {}
    read_count = 0
    updated_read_times: dict[int, datetime.datetime] = {}
    for conversation_id, last_read_at in conversation_read_times.items():
        participant_stmt = select(ConversationParticipant).where(
            ConversationParticipant.conversation_id == conversation_id,
            ConversationParticipant.user_id == user_id,
        )
        participant_result = await session.execute(participant_stmt)
        participant = participant_result.scalar_one_or_none()
        if participant is None:
            continue
        current_last_read = participant.last_read_at
        if current_last_read is not None and last_read_at <= current_last_read:
            continue
        count_stmt = (
            select(func.count())
            .select_from(Message)
            .where(
                Message.conversation_id == conversation_id,
                Message.from_user_id != user_id,
                Message.created_at <= last_read_at,
            )
        )
        if current_last_read is not None:
            count_stmt = count_stmt.where(Message.created_at > current_last_read)
        count_result = await session.execute(count_stmt)
        newly_read = count_result.scalar_one() or 0
        await session.execute(
            update(ConversationParticipant)
            .where(
                ConversationParticipant.conversation_id == conversation_id,
                ConversationParticipant.user_id == user_id,
            )
            .values(last_read_at=last_read_at)
        )
        updated_read_times[conversation_id] = last_read_at
        if newly_read > 0:
            read_count += newly_read
    if updated_read_times:
        await session.commit()
    return read_count, updated_read_times
