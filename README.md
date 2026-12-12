# GHOST AI Studio

Local-first Dari course transcription and trading-strategy research toolkit for macOS.

**Status:** MVP scaffold. No live trading or SpotPlayer integration.

## What this version does

- Accepts audio/video files you are authorized to process (WAV, M4A, MP3, MP4, MOV, etc.).
- Transcribes Dari/Persian locally using the open-source `faster-whisper` engine.
- Produces timestamped JSON and plain-text transcripts.
- Preserves English trading abbreviations in a glossary for *manual review*.
- Never uploads course audio or transcripts automatically.
- Does not access SpotPlayer, extract protected media, or bypass DRM.

## Mac setup

Install Python 3.11+ and FFmpeg on your Mac:

```bash
brew install python ffmpeg
git clone https://github.com/rohullahwali5800-commits/GHOST-AI-Studio.git
cd GHOST-AI-Studio
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Open the local interface:

```bash
streamlit run app.py
```

Select a **short audio file you are permitted to process** for the first test. The model weights are downloaded on first use (internet required); subsequent processing runs locally. `small` is a quicker starting point, `large-v3` is an optional heavier model. Dari is handled via the Persian language code `fa`; quality is not guaranteed, so review every transcript.

## Privacy and safety

- The repository should be changed to **Private** in GitHub Settings → General → Danger Zone → Change repository visibility **before** storing course-related notes.
- Uploads processed by Streamlit stay on your machine, and outputs are saved under `data/outputs/`, which is ignored by Git.
- Never commit course videos, audio, private transcripts, broker credentials, API keys, or trading strategy material without permission.
- Do not use any protected SpotPlayer capture workarounds. The input must be an independently available, authorized file.
- No orders can be placed by this project.

## Next steps

1. Test on a 2–5 minute authorized Dari sample.
2. Review recognition quality and fix key trading terms.
3. Create a structured lesson knowledge base with citations to timestamps.
4. Only then specify the trading logic and build offline backtests.
