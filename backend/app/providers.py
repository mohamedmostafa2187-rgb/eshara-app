import json
import os
from abc import ABC, abstractmethod
from typing import List, Optional
import httpx


class AIProvider(ABC):
    @abstractmethod
    async def analyze_image(
        self,
        image_base64: str,
        language: str,
        detail_level: str,
        mode: str,
        previous_summary: Optional[str] = None,
    ) -> dict:
        pass

    @abstractmethod
    async def ask_about_scene(
        self,
        image_base64: Optional[str],
        question: str,
        language: str,
        scene_context: str,
        history: List[dict],
    ) -> str:
        pass

    @abstractmethod
    async def ocr_and_translate(
        self,
        image_base64: str,
        target_language: str,
    ) -> dict:
        pass


class GeminiProvider(AIProvider):
    def __init__(self, api_key: str, model: str = "gemini-3.5-flash-lite"):
        self.api_key = api_key
        self.model = model

    async def _generate_json(self, prompt: str, image_base64: Optional[str] = None) -> dict:
        url = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{self.model}:generateContent?key={self.api_key}"
        )
        parts: list[dict] = [{"text": prompt}]
        if image_base64:
            parts.append(
                {
                    "inline_data": {
                        "mime_type": "image/jpeg",
                        "data": image_base64,
                    }
                }
            )
        payload = {
            "contents": [{"parts": parts}],
            "generationConfig": {
                "temperature": 0.3,
                "responseMimeType": "application/json",
            },
        }
        async with httpx.AsyncClient(timeout=25.0) as client:
            resp = await client.post(url, json=payload)
            resp.raise_for_status()
            data = resp.json()
        raw_text = data["candidates"][0]["content"]["parts"][0]["text"]
        return json.loads(raw_text)

    async def analyze_image(
        self,
        image_base64: str,
        language: str,
        detail_level: str,
        mode: str,
        previous_summary: Optional[str] = None,
    ) -> dict:
        lang_name = "Arabic" if language == "ar" else "English"
        length_rule = (
            "1 to 2 short natural sentences"
            if detail_level == "brief"
            else "2 to 4 clear sentences with helpful details"
        )
        prompt = f"""
You are ESHARA, a smart vision assistant.
Analyze the image and return JSON in {lang_name}:
{{
  "title": "short 2-4 word title",
  "summary": "{length_rule}",
  "details": "optional 1 sentence extra info",
  "confidence": 0.0 to 1.0,
  "detected_elements": ["item1", "item2"],
  "is_significant_change": true or false
}}
Mode: {mode}
Previous summary: {previous_summary or "None"}
Safety: Never identify individuals. Never provide medical diagnoses.
"""
        return await self._generate_json(prompt, image_base64=image_base64)

    async def ask_about_scene(
        self,
        image_base64: Optional[str],
        question: str,
        language: str,
        scene_context: str,
        history: List[dict],
    ) -> str:
        lang_name = "Arabic" if language == "ar" else "English"
        history_str = "\n".join(f"{m['role']}: {m['text']}" for m in history)
        prompt = f"""
You are ESHARA. Answer in {lang_name} using the current scene image and context.
Scene context: {scene_context}
History:
{history_str}
Question: {question}
Return JSON: {{"answer": "concise helpful answer"}}
"""
        res = await self._generate_json(prompt, image_base64=image_base64)
        return res.get("answer", "")

    async def ocr_and_translate(
        self,
        image_base64: str,
        target_language: str,
    ) -> dict:
        target_name = "Arabic" if target_language == "ar" else "English"
        prompt = f"""
Extract all visible text from the image and translate it to {target_name}.
Return JSON: {{"extracted_text": "...", "translated_text": "..."}}
"""
        return await self._generate_json(prompt, image_base64=image_base64)


def get_ai_provider() -> AIProvider:
    provider_name = os.getenv("AI_PROVIDER", "gemini").lower()
    if provider_name == "gemini":
        api_key = os.getenv("GEMINI_API_KEY", "").strip()
        if not api_key:
            raise RuntimeError("GEMINI_API_KEY is not set in environment.")
        model = os.getenv("GEMINI_MODEL", "gemini-3.5-flash-lite")
        return GeminiProvider(api_key=api_key, model=model)
    raise RuntimeError(f"Unsupported AI_PROVIDER: {provider_name}")
