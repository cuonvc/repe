---
name: android-mobile-skill
description: Expert guidance for building Android mobile applications in Flutter, focusing on standard SQLite storage, mobile permissions, and Material Design UI patterns.
---

# Android Mobile Skill

This skill provides patterns for building high-quality Android applications in Flutter. It serves as a platform-specific extension to the `flutter-expert` skill, implementing the Data and Presentation layers for Android.

## Core Workflows

1.  **Local Storage (Database):**
    *   Use the standard `sqflite` package (FFI is not required for Android).
    *   See [local_storage.md](references/local_storage.md) for Android-specific initialization.

2.  **File System & Permissions:**
    *   Handle Android's scoped storage and request runtime permissions using `permission_handler`.
    *   Use `path_provider` to access standard app directories (e.g., `getApplicationDocumentsDirectory`).
    *   See [permissions_and_files.md](references/permissions_and_files.md) for managing file access securely.

3.  **Mobile UI & Navigation:**
    *   Adhere to Material 3 Design guidelines.
    *   Manage mobile-specific hardware interactions, such as the system back button and `SafeArea`.
    *   See [android_ui_patterns.md](references/android_ui_patterns.md).

## Extensibility & Architecture Integration

- **Clean Architecture:** Operates entirely in the **Data Layer** (SQLite, file access) and **Presentation Layer** (touch UI, Safe Areas).
- **Domain Independence:** Implements interfaces defined by the Domain Layer. This allows seamless switching between `sqflite_common_ffi` (Windows) and `sqflite` (Android) depending on the compile target, without changing business logic.

## Tool Integrations

When using this skill, the agent should prioritize:
- Adding `sqflite`, `permission_handler`, and `path_provider` to `pubspec.yaml` when local storage or file operations are requested for Android.
- Implementing graceful permission handling (e.g., explaining to the user why a permission is needed before asking).
- Ensuring UI components are touch-friendly and respect screen cutouts/notches.
