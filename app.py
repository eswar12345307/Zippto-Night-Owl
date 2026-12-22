from pathlib import Path
import streamlit as st

root = Path(__file__).resolve().parent
st.set_page_config(page_title="Zippto | Night Owl", layout="wide")
st.iframe(root / "dashboard.html", height=1200)
for name in ("Night-Owl.pdf", "answers.csv"):
    st.download_button("Download " + name, (root / name).read_bytes(), file_name=name)
