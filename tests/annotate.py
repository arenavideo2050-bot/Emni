#!/usr/bin/env python3
"""CI helper: publish a file as chunked GitHub notice annotations.

usage: annotate.py NAME PATH   (.jpg files are sent base64-encoded)
GitHub caps a message at 4096 chars and a step at 10 notices.
"""
import base64
import pathlib
import sys

name, path = sys.argv[1], pathlib.Path(sys.argv[2])
if path.exists():
    if path.suffix == ".jpg":
        text = base64.b64encode(path.read_bytes()).decode()
    else:
        text = path.read_text(errors="replace")
    chunks = [text[i:i + 3600] for i in range(0, len(text), 3600)][-10:]
    for index, chunk in enumerate(chunks):
        escaped = chunk.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
        print(f"::notice title={name}-{index:02d}::{escaped}")
