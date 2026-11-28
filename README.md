# evara-brain (trial)

Public trial of the Evara company brain. **Dummy content only — no real Evara or client data.**

- `CORE.md` — loaded into every Claude Code session by the `evara-core` plugin.
- `.claude-plugin/marketplace.json` — this repo is a Claude Code plugin marketplace.
- `plugins/evara-core/` — hooks: SessionStart (pull + load CORE), Stop (lessons), PreToolUse (Drive guard).
- `knowledge/` — approved lessons and guides.

Branches: `main` (pilot PCs) → `stable` (everyone). Engineers have read access only.
New lessons go to `evara-lessons`, not here.

## Try it in Claude Code

```
git clone https://github.com/evara-ai-lab/evara-brain C:\Evara\brain
/plugin marketplace add evara-ai-lab/evara-brain
/plugin install evara-core@evara
```
