# How work on this app is organised

## The main branch

`main` always holds the latest reviewed version. Nobody pushes to it directly:
every change arrives through a **pull request**, and GitHub only allows the merge
once the automatic **build** check has passed (code check, tests, and a working APK).

## Making a change

1. Create a branch from `main` (Claude uses names like `claude/<topic>`).
2. Commit the work there and push the branch.
3. Open a pull request into `main`. The template asks what changed, how it was
   checked, and what is still open.
4. The build check runs. Its APK can be downloaded from the check's
   **Summary > Artifacts** to try the change before merging.
5. The owner reviews and presses **Squash and merge**. The branch is deleted
   automatically.

## Versions and releases

- The version lives in `pubspec.yaml` as `version: X.Y.Z+N`.
  - `X.Y.Z` is what people see (shown in Settings).
  - `N` is the Android version code. It must go up by at least 1 for every
    release, or phones refuse the update.
- While in development the version stays at `0.x`: raise `Y` for new features or
  lesson batches, `Z` for fixes only.
- Every merged pull request adds a line under **Unreleased** in `CHANGELOG.md`.

To publish a release:

1. In a pull request, raise the version in `pubspec.yaml` and move the
   **Unreleased** notes in `CHANGELOG.md` under the new version number. Merge it.
2. On GitHub, open **Releases > Draft a new release**, create the tag `vX.Y.Z`
   (matching `pubspec.yaml`) on `main`, and publish.
3. The build runs for the tag and attaches `learn-islam-X.Y.Z.apk` to the release.
   If the tag and `pubspec.yaml` disagree, the build stops with an error.

## Signing

Release APKs are signed with the app's upload key, stored as GitHub Actions
secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. With the same key on every build,
a new APK installs over the old one and keeps the learner's progress.
Without those secrets the build falls back to a temporary debug key, and the
old app has to be uninstalled before installing the new one.

If the app goes on Google Play, use Play App Signing: Google then holds the
final signing key, and a lost upload key can be replaced.

## Lessons

Lesson files are in `assets/content/lessons/`; the format is described in
`schema/README.md`. Every quote is cut from the named edition, carries an
English translation, and links to its Shamela page when the book is there.
What is not yet verified goes in the lesson's `review.openIssues`.
Before pushing lesson changes, run `python3 tool/check_content.py` (it needs
`pip install jsonschema`); the build check runs it too and fails on errors.

A new lesson also gets one line in `assets/content/prerequisites.json`: the
lessons it directly builds on (not everything before it). The app shows them as
"Builds on" and "Leads to" links; they never lock a lesson. The content check
fails if the links loop or if My path (`roadmap.json`) puts a lesson before one
it builds on; `python3 tool/curriculum_order.py` prints each lesson's level.
