from fastapi import APIRouter, Depends
from sqlalchemy import insert, select, update
from sqlalchemy.ext.asyncio import AsyncSession
from ..models import UserDevice
from ..deps import get_current_user, get_db_session
from ..schemas import DeviceRegisterRequest

router = APIRouter(prefix="/devices", tags=["devices"])

@router.post("/register")
async def register_device(payload: DeviceRegisterRequest, current_user=Depends(get_current_user), db: AsyncSession = Depends(get_db_session)):
    result = await db.execute(select(UserDevice).where(UserDevice.user_id == current_user.id, UserDevice.device_id == payload.deviceId))
    device = result.scalar_one_or_none()
    if device:
        await db.execute(
            update(UserDevice)
            .where(UserDevice.id == device.id)
            .values(platform=payload.platform, push_token=payload.pushToken, is_active=True)
        )
    else:
        await db.execute(
            insert(UserDevice).values(
                user_id=current_user.id,
                platform=payload.platform,
                device_id=payload.deviceId,
                push_token=payload.pushToken,
                is_active=True,
            )
        )
    await db.execute(
        update(UserDevice)
        .where(UserDevice.user_id == current_user.id, UserDevice.device_id != payload.deviceId)
        .values(is_active=False)
    )
    await db.commit()
    return {"registered": True}
