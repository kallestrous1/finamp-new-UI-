# Guidelines for Coding Agents

This guide is for agents making small, focused changes in the Finamp Flutter project. Follow any more specific task instructions in addition to this file.

## 1. Start safely

1. Read the task and this guide before editing.
2. Run `git status --short`. Treat every existing change as the user's work; do not revert, overwrite, or clean it up.
3. Find and read the relevant source file before editing. Do not start by reading the whole repository.
4. Make the smallest change that completes the requested task. Avoid unrelated cleanup and broad rewrites.
5. Before finishing, inspect `git diff` and report what changed and what you actually checked.

## 2. Search efficiently

Use ripgrep (`rg`) for code search. Search for a filename or exact symbol before opening large files.

Useful commands from the project root:

```powershell
# Find files by name or path
rg --files lib | rg "music_screen|player_screen"

# Find a class, method, provider, route, or callback
rg -n "MusicScreen|nowPlaying|routeName" lib

# Limit search to likely source folders
rg -n "ContentType|tabOrder" lib/screens lib/components lib/models

# Read a small part of a file
Get-Content lib/screens/music_screen.dart | Select-Object -Skip 220 -First 100
```

Search steps:

1. Search for the widget/class or visible label named in the task.
2. Find its definition and direct callers with `rg -n "SymbolName" lib`.
3. Read only those files and the provider/model/callback that supplies the relevant state.
4. If the symbol is ambiguous, narrow the search by folder or nearby type name. Avoid dumping all of `lib/` or generated files into context.
5. Do not assume a file owns behavior based on its name; follow the callback/provider to its implementation.

Prefer searching `lib/` first. Search `test/` or platform folders only when the task directly concerns those areas. Generated files such as `*.g.dart`, `*.chopper.dart`, and `lib/gen/` are usually output; find and edit their source instead.

## 3. Create and edit files

- Create new text/source files inside the existing project structure and use the naming/style of nearby files. For UI code, that usually means `lib/components/` for reusable widgets and `lib/screens/` for route-level screens.
- Before creating a new file, search for an existing component that already does the job. Reuse it if practical.
- Use the available patch/editor tool to create or modify files. Keep edits small and reviewable; do not rewrite a whole file to change a few lines.
- Do not create files outside the project unless the task explicitly asks for it.
- Do not overwrite an existing file without reading it first. If a target file already exists, preserve its content and make a focused edit.
- Use the repository's Dart formatting and import conventions. Run `dart format` on changed Dart files when appropriate.
- Do not hand-edit generated code. If source changes require generated output, use the repository's documented generator workflow and include the generated changes it produces.

## 4. Finamp-specific guardrails

- Finamp is a Flutter music player whose primary source is Jellyfin. Existing playback, queue, offline downloads, settings, and platform integrations are important product behavior.
- Reuse existing Riverpod providers, GetIt services, models, and callbacks. Do not add a second source of truth for playback or create fake content to fill a screen.
- UI changes should not alter Jellyfin API behavior, audio services, queue persistence, Hive/Isar models, migrations, enum serialization, or platform integrations.
- Preserve named routes, deep links, configurable tabs/home sections, and localization unless the task explicitly calls for a change.
- Use existing localization strings. If a new visible string is necessary, inspect the ARB/code generation workflow; never edit generated localization output by hand.
- Avoid adding packages, fonts, images, or platform-specific code for a small UI task unless explicitly required.
- Keep accessibility semantics, keyboard/touch operation, text scaling, and loading/error/empty states when changing widgets.

## 5. Finish and communicate

Before reporting completion:

1. Inspect `git diff -- <changed paths>` and confirm there are no accidental edits.
2. Run formatting for changed Dart files. Run `flutter analyze` when appropriate and available; state clearly if a command was not run or failed due to the environment.
3. Do not add or run tests unless the user asks for tests.
4. Summarize the files changed, the behavior affected, and the checks run. Mention any unresolved issue instead of claiming the task is fully complete.
