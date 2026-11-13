# Starly Fit Agent Guidelines

## Development Workflow
1. Default base branch is `dev`. `main` is release-only.
2. Branch off `dev` for every task: `git checkout dev && git pull origin dev && git checkout -b feature/<name>` (or `fix/<name>`).
3. Commit with Conventional Commits (`feat:`, `fix:`, `refactor:`, `chore:` …). The release pipeline uses them to bump the version and write release notes.
4. Open a PR `feature/* → dev` (CI runs analyze + tests), merge.
5. Open a PR `dev → main`, merge. `.github/workflows/release.yml` then bumps the version, builds the APK, uploads it to Firebase App Distribution with release notes, tags the release and syncs `dev`.

## Build & Test
- Flutter 3.47 / Dart 3.13
- Codegen: `dart run build_runner build --delete-conflicting-outputs` (freezed states; generated files are committed)
- Analyze: `flutter analyze`
- Test: `flutter test`
- Build: `flutter build apk --release`

## Architecture
Feature-first like AXIRA Mobile: `lib/features/<feature>/{data/{models,repositories},logic,ui/{screens,widgets}}`,
shared code in `lib/core/` (di, routing, theme, firebase, session, utils, widgets).
State: Cubit + freezed. DI: get_it. Navigation: go_router. Backend: Firebase Auth + Cloud Firestore.
