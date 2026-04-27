---
name: windows-desktop-skill
description: Expert guidance for building Windows desktop applications in Flutter, focusing on local storage, file system integration, and data import/export patterns.
---

# Windows Desktop & Storage Skill

This skill provides procedural knowledge and patterns for building high-quality Windows applications in Flutter, specifically dealing with local data persistence and file management.

## Core Workflows

1.  **Local Storage (Database & Files):**
    *   Use `shared_preferences` for simple key-value pairs.
    *   Use `sqflite_common_ffi` for robust relational data storage on Windows, as standard `sqflite` does not support desktop out of the box.
    *   See [local_storage.md](references/local_storage.md) for initialization and usage.

2.  **File System Integration (Import/Export):**
    *   Use `path_provider` to access correct Windows directories (e.g., Application Documents).
    *   Use `file_picker` for prompting the user to select files to import or choose a location to export.
    *   See [data_import_export.md](references/data_import_export.md) for patterns.

3.  **Desktop UI & Window Management:**
    *   Adapt UI for mouse and keyboard (hover effects, context menus, shortcuts).
    *   Manage window sizing, positioning, and state using packages like `window_manager`.

## Domain Expertise

- **Cross-Platform Readiness:** Ensuring storage paths are handled dynamically rather than hardcoded. The domain layer must remain pure; all Windows-specific file paths or packages must be kept strictly in the **Data Layer**.
- **Data Serialization:** Using `json_serializable` or manual `toJson`/`fromJson` to prepare data for file-based export (JSON/CSV).
- **Asynchronous File Operations:** Keeping the UI thread unblocked during large file reads/writes by using `Isolate` or standard async functions appropriately.

## Extensibility & Architecture Integration

- **Clean Architecture:** This skill operates entirely in the **Data Layer** (for storage/files) and the **Presentation Layer** (for desktop UI).
- **Future Platforms (Android/Web):** To prepare for Android or online sync, abstract storage behind interfaces (e.g., `ILocalStorageRepository`). `sqflite_common_ffi` will be swapped for standard `sqflite` on Android, and an `IRemoteSyncRepository` can be added later without touching core business logic.

## Tool Integrations

When using this skill, the agent should prioritize:
- Adding `sqflite_common_ffi`, `path_provider`, and `file_picker` to `pubspec.yaml` when local storage/file operations are requested.
- Implementing proper error handling (e.g., handling cases where a user cancels a file picker dialog).
- Structuring import/export logic in dedicated service or repository classes in the `Data` layer, never in `Domain`.
