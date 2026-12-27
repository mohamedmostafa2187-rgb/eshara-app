from typing import List, Optional
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from .providers import get_ai_provider

load_dotenv()

app = FastAPI(title="ESHARA Vision API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


class AnalyzeRequest(BaseModel):
    image_base64: str
    language: str = "ar"
    detail_level: str = "brief"
    mode: str = "live"
    previous_summary: Optional[str] = None


class AskRequest(BaseModel):
    image_base64: Optional[str] = None
    question: str
    language: str = "ar"
    scene_context: str = ""
    history: List[dict] = []


class OcrTranslateRequest(BaseModel):
    image_base64: str
    target_language: str = "ar"


@app.get("/health")
def health():
    return {"status": "ok", "service": "eshara-api"}


@app.post("/api/v1/vision/analyze")
async def analyze_vision(req: AnalyzeRequest):
    try:
        provider = get_ai_provider()
        return await provider.analyze_image(
            image_base64=req.image_base64,
            language=req.language,
            detail_level=req.detail_level,
            mode=req.mode,
            previous_summary=req.previous_summary,
        )
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@app.post("/api/v1/vision/ask")
async def ask_vision(req: AskRequest):
    try:
        provider = get_ai_provider()
        answer = await provider.ask_about_scene(
            image_base64=req.image_base64,
            question=req.question,
            language=req.language,
            scene_context=req.scene_context,
            history=req.history,
        )
        return {"answer": answer}
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@app.post("/api/v1/vision/ocr-translate")
async def ocr_translate(req: OcrTranslateRequest):
    try:
        provider = get_ai_provider()
        return await provider.ocr_and_translate(
            image_base64=req.image_base64,
            target_language=req.target_language,
        )
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
