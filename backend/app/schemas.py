from datetime import datetime
from pydantic import BaseModel, Field

class MessageCreate(BaseModel):
    requestId: str = Field(..., min_length=1)
    conversationId: int | None = None
    toUserId: int | None = None
    content: str = Field(..., min_length=1)
    createdAt: datetime

class MessageOut(BaseModel):
    messageId: int
    conversationId: int
    fromUserId: int
    toUserId: int | None = None
    content: str
    status: str
    createdAt: datetime
    class Config:
        orm_mode = True

class SendMessageResponse(BaseModel):
    message: MessageOut
    fromMessageRequestId: str

class UserCreate(BaseModel):
    name: str = Field(..., min_length=1)
    email: str = Field(..., min_length=3)
    password: str = Field(..., min_length=6)

class UserLogin(BaseModel):
    email: str = Field(..., min_length=3)
    password: str = Field(..., min_length=6)

class UserOut(BaseModel):
    id: int
    name: str
    email: str
    avatarUrl: str | None = None
    online: bool = False
    lastSeenAt: datetime | None = None
    class Config:
        orm_mode = True

class AuthResponse(BaseModel):
    accessToken: str
    tokenType: str = "bearer"
    user: UserOut

class ConversationContact(BaseModel):
    userId: int
    name: str | None = None
    avatarUrl: str | None = None

class ConversationItem(BaseModel):
    conversationId: int
    isGroup: bool
    name: str | None = None
    contact: ConversationContact | None = None
    participants: list[ConversationContact] | None = None
    lastMessage: MessageOut | None = None
    unreadCount: int

class ConversationCreateRequest(BaseModel):
    name: str | None = None
    participantIds: list[int]

class DeviceRegisterRequest(BaseModel):
    platform: str
    deviceId: str
    pushToken: str

class MessageReadRequest(BaseModel):
    messageIds: list[int]

class PresenceTypingRequest(BaseModel):
    conversationId: int
    typing: bool

class MessageSyncResponse(BaseModel):
    messages: list[MessageOut]
    nextCursor: int | None
    hasMore: bool

class MessageSyncQuery(BaseModel):
    lastMessageId: int = 0
    limit: int = 50
