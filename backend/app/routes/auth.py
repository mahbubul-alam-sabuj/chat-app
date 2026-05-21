from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from ..crud import create_user, get_all_users, get_user_by_email
from ..crud import create_user, get_all_users, get_user_by_email
from ..redis_client import get_json
from ..deps import get_current_user, get_db_session
from ..schemas import AuthResponse, UserCreate, UserLogin, UserOut
from ..security import create_access_token, hash_password, verify_password

router = APIRouter(prefix="/auth", tags=["auth"])

@router.post("/signup", response_model=AuthResponse)
async def signup(payload: UserCreate, db: AsyncSession = Depends(get_db_session)):
    existing_user = await get_user_by_email(db, payload.email)
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered")
    password_hash = hash_password(payload.password)
    user = await create_user(db, payload.name, payload.email, password_hash)
    token = create_access_token(str(user.id))
    return AuthResponse(
        accessToken=token,
        user=UserOut(id=user.id, name=user.name, email=user.email, avatarUrl=user.avatar_url),
    )

@router.post("/login", response_model=AuthResponse)
async def login(payload: UserLogin, db: AsyncSession = Depends(get_db_session)):
    user = await get_user_by_email(db, payload.email)
    if not user or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Invalid email or password")
    token = create_access_token(str(user.id))
    return AuthResponse(
        accessToken=token,
        user=UserOut(id=user.id, name=user.name, email=user.email, avatarUrl=user.avatar_url),
    )

@router.get("/me", response_model=UserOut)
async def me(current_user=Depends(get_current_user)):
    return UserOut(id=current_user.id, name=current_user.name, email=current_user.email, avatarUrl=current_user.avatar_url)

@router.get("/users", response_model=list[UserOut])
async def list_users(current_user=Depends(get_current_user), db: AsyncSession = Depends(get_db_session)):
    users = await get_all_users(db, exclude_user_id=current_user.id)
    result = []
    for u in users:
        presence = await get_json(f"presence:user:{u.id}")
        online = bool(presence and presence.get("online") is True)
        last_seen = presence.get("lastSeenAt") if isinstance(presence, dict) else None
        result.append(
            UserOut(
                id=u.id,
                name=u.name,
                email=u.email,
                avatarUrl=u.avatar_url,
                online=online,
                lastSeenAt=last_seen,
            ),
        )
    return result
