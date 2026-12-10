# GitHub sync

- Use the `codex-sync` working branch for app and branding changes made through Codex, unless the user requests a different branch for a task.
- After verifying a completed change, stage the files for that task, commit them, and push the branch to `origin` before reporting completion. Include user edits when the user asks Codex to sync them. Keep unrelated edits, generated builds, local configuration, and credentials out of the commit.
- Preserve uncommitted work when switching branches. Report any push failure that requires the user's help. Merge into `main` only when the user requests it.
