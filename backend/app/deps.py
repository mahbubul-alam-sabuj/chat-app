from fastapi import Depends, HTTPException, Security
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession
from .crud import get_user
from .db import get_db
from .security import verify_token

security = HTTPBearer()

async def get_db_session() -> AsyncSession:
    async for session in get_db():
        yield session

async def get_current_user(credentials: HTTPAuthorizationCredentials = Security(security), db: AsyncSession = Depends(get_db_session)):
    token = credentials.credentials
    user_id = verify_token(token)
    if not user_id:
        raise HTTPException(status_code=401, detail="Unauthorized")
    user = await get_user(db, int(user_id))
    if not user:
        raise HTTPException(status_code=401, detail="Unauthorized")
    return user
