"""Local transcription of authorized audio and video files."""
import json
from datetime import datetime, timezone
from pathlib import Path
from faster_whisper import WhisperModel

GLOSSARY = "LIQ, POI, IFBOS, IBOS, BOS, SMT, IMB, IND, XAUUSD, Liquidity, Market Intention"

def format_time(seconds):
    sec = max(0, int(seconds))
    return f"{sec//3600:02d}:{(sec//60)%60:02d}:{sec%60:02d}"

def transcribe(media_path, model_size="small"):
    path = Path(media_path)
    if not path.is_file():
        raise FileNotFoundError(path)
    model = WhisperModel(model_size, device="cpu", compute_type="int8")
    segments, info = model.transcribe(str(path), language="fa", beam_size=5,
                                      vad_filter=True, initial_prompt=GLOSSARY)
    items = [{"start": round(s.start, 2), "end": round(s.end, 2),
              "text": s.text.strip()} for s in segments]
    return {"source_name": path.name,
            "created_utc": datetime.now(timezone.utc).isoformat(),
            "language": info.language, "model": model_size, "segments": items,
            "text": "\n".join(f"[{format_time(s['start'])}] {s['text']}" for s in items)}

def save_transcript(data, directory="data/outputs"):
    folder = Path(directory)
    folder.mkdir(parents=True, exist_ok=True)
    name = datetime.now(timezone.utc).strftime("lesson_%Y%m%d_%H%M%S_%f")
    text_path, json_path = folder / f"{name}.txt", folder / f"{name}.json"
    text_path.write_text(data["text"], encoding="utf-8")
    json_path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return text_path, json_path
