"""SessionStart: update the local brain clone and load CORE.md into the session."""
import json
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from evara_paths import BRAIN, INBOX  # noqa: E402


def git(*args: str) -> str:
    r = subprocess.run(["git", "-C", str(BRAIN), *args],
                       capture_output=True, text=True, timeout=20)
    return (r.stdout or r.stderr).strip() if r.returncode == 0 else ""


def main() -> None:
    notes = []
    if (BRAIN / ".git").exists():
        try:
            pulled = subprocess.run(["git", "-C", str(BRAIN), "pull", "--ff-only", "-q"],
                                    capture_output=True, text=True, timeout=20)
            if pulled.returncode != 0:
                notes.append("Brain update failed (offline or sign-in). Using the local copy.")
        except (OSError, subprocess.TimeoutExpired):
            notes.append("Brain update timed out. Using the local copy.")
        branch = git("rev-parse", "--abbrev-ref", "HEAD") or "?"
        commit = git("rev-parse", "--short", "HEAD") or "?"
        notes.append(f"Evara brain: branch {branch}, version {commit}, path {BRAIN}.")
    else:
        notes.append(f"Evara brain clone not found at {BRAIN}. Run SETUP.md.")

    core = BRAIN / "CORE.md"
    core_text = core.read_text(encoding="utf-8") if core.exists() else "(CORE.md missing)"
    notes.append(f"Lessons inbox: {INBOX}")

    context = "# Evara CORE\n\n" + core_text + "\n\n---\n" + "\n".join(notes)
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "SessionStart",
            "additionalContext": context,
        }
    }))


if __name__ == "__main__":
    main()
