---
name: release
description: Cut a local release of the Expense Tracker app (bump version, changelog, signed APK, tag, push, GitHub Release, optional Firebase distribution) via tool/release.sh. Use only when the user explicitly asks to release, publish or cut a version.
disable-model-invocation: true
argument-hint: <major|minor|patch|X.Y.Z>
---

# Release

Cuts one release with `tool/release.sh`. The script is the source of truth; this skill only
drives it safely. The full process is in AGENTS.md ("Releasing") and ADR-0011.

## Rules

- A release is outward-facing (pushes a tag, publishes a GitHub Release, may upload to Firebase
  testers). Never run the real release without the user's explicit go-ahead in this conversation.
- Never tag, push or publish by hand. Never run `gh release create`, `git tag` or `git push` for a
  release yourself; the script does them.
- Never edit `pubspec.yaml`, `CHANGELOG.md` or the release commit manually.
- Never read, print or commit `android/key.properties`, the keystore, or `tool/release.local.env`.

## Steps

1. **Work out the bump.** Use `$ARGUMENTS` if given (`major`, `minor`, `patch` or an explicit
   `X.Y.Z`, which must be higher than the current version in `pubspec.yaml`). If it is missing,
   ask the user which bump they want.

2. **Check the preconditions** (the script checks them too, but it is faster to see them first):
   - `git branch --show-current` is `main`;
   - `git status --porcelain` is empty;
   - `git fetch origin main` and `git rev-list --count HEAD..origin/main` and
     `git rev-list --count origin/main..HEAD` are both `0`;
   - `gh auth status` succeeds;
   - `android/key.properties` exists (only check existence, do not open it).

   If any fails, stop and report which one. Do not work around it.

3. **Dry run.** Run `tool/release.sh <bump> --dry-run` and show the user the planned version,
   build number, the changelog section and the steps. Report failures verbatim.

4. **Ask for confirmation.** Name the version and that the real run will commit, tag `vX.Y.Z`,
   push to `origin`, and publish a GitHub Release on McO/expense_tracker. Wait for a yes.

5. **Real run.** Run `tool/release.sh <bump>` only after the yes. The build can take several
   minutes; let it finish. Analyze and test failures stop the release, so report the output
   verbatim and stop. Do not retry blindly.

6. **Report.** Give the version, the GitHub Release URL, and whether the Firebase upload ran
   or was skipped. If the Firebase upload failed, the GitHub Release still stands: show the
   retry command the script printed and do not roll anything back.
