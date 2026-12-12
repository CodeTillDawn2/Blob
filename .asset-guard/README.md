# Asset guard

Install once per clone with `python -I .asset-guard/guard.py install` from the repository root. Reinstall after changing the guard or its rules. The installation lives in the common Git hooks directory, so older branches and linked worktrees use it too. A custom hooks directory or conflicting hook requires manual integration. Keep the installed hooks when updating Git LFS.

The pre-commit check reads the index. The pre-push check inspects the history being pushed before calling Git LFS. Both block the generated paths at the end of the root `.gitignore` and new or modified LFS pointers at **any** path. This includes forced additions, renamed files and intermediate commits. Existing content from `1b84bcd76` and its ancestors remains available. Removing old outputs is allowed. Already tracked files can still appear as changes after regeneration.

Commit authored Unity and Godot sources, including editable Blender scenes, scripts, shaders and generator inputs. Keep builds, caches, generated models, Drowned Vault pack outputs, Undercroft exports and review captures local. Preserve the generator code in `Tools/DrownedVault`, the source scene under `godot/assets/models/source` and the authored scripts in the pack directories. Existing Windows builds and older Unity metadata remain in history.

## When a check fails

- Use `git restore --staged -- <path>` to unstage just the unwanted output and keep your working file. If already committed locally, remove it from the introducing commit before pushing. Deleting it in a later commit still leaves the data in history.
- Check with `python -I .asset-guard/guard.py staged` or `python -I .asset-guard/guard.py history`. Use a full clone for history checks. GitHub Actions runs the history check on branches that contain the workflow. It only reports problems after upload.
- For a new source format, review the storage plan and update the rules deliberately. Do not bypass hooks, bulk-upload LFS objects, or use a mirror push. Install the guard on every machine before pushing.
