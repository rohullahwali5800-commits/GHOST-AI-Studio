from pathlib import Path
from tempfile import TemporaryDirectory
import streamlit as st
from transcription import transcribe, save_transcript

st.set_page_config(page_title="GHOST AI Studio", page_icon="🎙️")
st.title("GHOST AI Studio")
st.caption("Local Dari transcription for authorized media")
st.info("No SpotPlayer integration or DRM circumvention.")
model = st.selectbox("Whisper model", ["small", "medium", "large-v3"])
lesson = st.text_input("Lesson label", "Lesson 01")
uploaded = st.file_uploader("Authorized audio/video file", type=["wav","mp3","m4a","flac","ogg","mp4","mov","webm"])
permission = st.checkbox("I have permission to process this material")
if st.button("Transcribe locally", disabled=uploaded is None or not permission):
    with TemporaryDirectory() as folder:
        path = Path(folder) / ("sample" + Path(uploaded.name).suffix.lower())
        with path.open("wb") as target:
            while chunk := uploaded.read(1024 * 1024):
                target.write(chunk)
        try:
            with st.spinner("Transcribing locally (first use downloads model weights)..."):
                result = transcribe(path, model)
                result["source_name"] = uploaded.name
                result["lesson_label"] = lesson
                txt, js = save_transcript(result)
            st.success("Transcript saved under data/outputs")
            st.text_area("Transcript", result["text"], height=350)
            st.download_button("Download TXT", txt.read_bytes(), txt.name, "text/plain")
            st.download_button("Download JSON", js.read_bytes(), js.name, "application/json")
        except Exception as exc:
            st.error(f"Transcription failed: {exc}")
