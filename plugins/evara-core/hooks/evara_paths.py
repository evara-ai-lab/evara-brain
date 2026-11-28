"""Shared paths for the evara-core hooks. Override with environment variables."""
import os
import pathlib
import sys

WINDOWS = sys.platform.startswith("win")


def _env_path(name: str, default: str) -> pathlib.Path:
    return pathlib.Path(os.environ.get(name, default)).expanduser()


BRAIN = _env_path("EVARA_BRAIN", r"C:\Evara\brain" if WINDOWS else "~/Evara/brain")
INBOX = _env_path("EVARA_INBOX", r"C:\Evara\lessons-inbox" if WINDOWS else "~/Evara/lessons-inbox")
DRIVE = os.environ.get("EVARA_DRIVE", r"G:\Shared drives" if WINDOWS else "~/Google Drive/Shared drives")
