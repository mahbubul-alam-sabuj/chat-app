from collections import defaultdict
from typing import Any
from fastapi import WebSocket

class WebSocketManager:
    def __init__(self) -> None:
        self.active_connections: dict[int, list[WebSocket]] = defaultdict(list)
    async def connect(self, user_id: int, websocket: WebSocket) -> None:
        await websocket.accept()
        self.active_connections[user_id].append(websocket)
    def disconnect(self, user_id: int, websocket: WebSocket) -> None:
        if websocket in self.active_connections.get(user_id, []):
            self.active_connections[user_id].remove(websocket)
        if not self.active_connections.get(user_id):
            self.active_connections.pop(user_id, None)
    async def send_personal_message(self, user_id: int, message: dict[str, Any]) -> None:
        for connection in list(self.active_connections.get(user_id, [])):
            try:
                await connection.send_json(message)
            except Exception:
                self.disconnect(user_id, connection)
    async def broadcast(self, message: dict[str, Any]) -> None:
        for user_id, connections in list(self.active_connections.items()):
            for connection in list(connections):
                try:
                    await connection.send_json(message)
                except Exception:
                    self.disconnect(user_id, connection)

ws_manager = WebSocketManager()
