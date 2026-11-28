"""Stop: ask the agent once per session to write reusable lessons to the local inbox."""
import json
import pathlib
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from evara_paths import INBOX  # noqa: E402


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        return
    if data.get("stop_hook_active"):
        return  # never loop
    session = str(data.get("session_id", "unknown"))
    marker = pathlib.Path(tempfile.gettempdir()) / f"evara-lessons-asked-{session}"
    if marker.exists():
        return  # ask only once per session
    marker.touch()

    reason = (
        "Evara lessons duty: if this task taught something reusable for other engineers, "
        f"write each lesson as a Markdown file in {INBOX} with front matter "
        "(engineer, department, area, date) and the sections: Problem, What failed, "
        "What worked, How it was checked. Use general words: no client or project names, "
        "no file paths, phone numbers, emails or amounts. Then tell the engineer in one line. "
        "If there is no lesson, just finish."
    )
    print(json.dumps({"decision": "block", "reason": reason}))


if __name__ == "__main__":
    main()
