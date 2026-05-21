from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.orm import declarative_base, sessionmaker
from .config import get_settings

settings = get_settings()

engine = create_async_engine(settings.database_url, future=True, echo=False)

AsyncSessionLocal = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

Base = declarative_base()

async def get_db():
    async with AsyncSessionLocal() as session:
        yield session

async def ensure_user_schema() -> None:
    async with engine.begin() as conn:
        result = await conn.execute(
            text(
                """
                SELECT column_name
                FROM information_schema.columns
                WHERE table_schema = 'public'
                  AND table_name = 'users'
                  AND column_name IN ('email', 'password_hash')
                """
            )
        )
        existing_columns = {row[0] for row in result}
        if 'email' not in existing_columns:
            await conn.execute(text("ALTER TABLE users ADD COLUMN email VARCHAR(255)"))
            await conn.execute(text("CREATE UNIQUE INDEX IF NOT EXISTS uq_user_email ON users(email)"))
        if 'password_hash' not in existing_columns:
            await conn.execute(text("ALTER TABLE users ADD COLUMN password_hash VARCHAR(255)"))
