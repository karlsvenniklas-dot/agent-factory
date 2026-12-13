"""Creative-director chat endpoint (with image-generation tool)."""
from __future__ import annotations

import httpx
from fastapi import APIRouter, HTTPException

from .. import config, db
from ..models import ChatRequest
from ..services import chat as chat_service

router = APIRouter(prefix="/api/projects/{pid}", tags=["chat"])


@router.post("/chat")
def chat(pid: str, body: ChatRequest) -> dict:
    project = db.get_project(pid)
    if project is None:
        raise HTTPException(404, "Project not found")
    if not config.OPENROUTER_API_KEY:
        raise HTTPException(
            503, "AI chat needs OPENROUTER_API_KEY in backend/.env (restart the backend after adding it)."
        )
    messages = [m.model_dump() for m in body.messages]
    try:
        return chat_service.chat(project, messages, body.cursor_time)
    except httpx.HTTPError as e:
        raise HTTPException(502, f"AI service request failed: {e}") from e
