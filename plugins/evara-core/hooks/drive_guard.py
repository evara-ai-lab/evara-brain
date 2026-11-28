"""PreToolUse: block deletes, moves and direct writes on the Shared Drive path.

This is a third line of defence. The real protection is the Drive role
(Contributor / Viewer). Agents work in a local folder instead.
"""
import json
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from evara_paths import DRIVE  # noqa: E402

DANGEROUS = re.compile(
    r"\b(rm|rmdir|del|erase|rd|move|mv|Remove-Item|Move-Item|Rename-Item|ren|"
    r"robocopy|unlink|shutil\.rmtree|os\.remove|os\.rename)\b",
    re.I,
)


def norm(s: str) -> str:
    return s.replace("\\", "/").lower()


def deny(reason: str) -> None:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }))


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        return
    tool = data.get("tool_name", "")
    inp = data.get("tool_input", {}) or {}
    drive = norm(str(pathlib.Path(DRIVE).expanduser()))

    if tool in ("Write", "Edit", "MultiEdit"):
        if norm(str(inp.get("file_path", ""))).startswith(drive):
            deny("Evara rule: do not write on the Shared Drive. Save to the local work "
                 "folder; the engineer uploads the final file.")
        return

    cmd = str(inp.get("command", ""))
    if drive in norm(cmd) and DANGEROUS.search(cmd):
        deny("Evara rule: delete, move and rename on the Shared Drive are blocked.")


if __name__ == "__main__":
    main()
