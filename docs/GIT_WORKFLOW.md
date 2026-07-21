# Git Workflow — UFO vs UFO Arena (solo)

Lightweight. Clean history you can navigate and roll back. (Same conventions as the old build.)

## Setup (new repo)
- Claude Code runs `git init` in the new project (Step 0.1) and commits specs + `.gitignore` + empty project first.
- **Create a new empty PRIVATE GitHub repo** and connect it (`git remote add origin <url>`, push). Ships commercially → private. Make it empty (no auto README/gitignore) to avoid first-push conflict.
- This is a NEW repo, separate from the old racer repo (which you also push to its own private remote as a frozen reference — do that BEFORE starting, per known-risk "no remote backup").

## Branching
- Work on `master`. Short-lived `try/<thing>` only for risky experiments.
- **Tag each completed ROADMAP step** (`git tag step-1.1-flight`) — rollback points to "last time it felt good."

## Commits
- Small focused chunks, always runnable. Present-tense with prefix: `feat:`/`fix:`/`tune:`/`perf:`/`art:`/`docs:`/`chore:`.
- One commit per change set; Claude Code suggests the message; you commit.

## Rhythm
- Commit at every working checkpoint. Tag at every completed step. Push to remote at end of each session.

## .gitignore (Godot 4)
```
.godot/
/android/
/build/
*.translation
export.cfg
export_presets.cfg
/exports/
.DS_Store
Thumbs.db
*.tmp
```
