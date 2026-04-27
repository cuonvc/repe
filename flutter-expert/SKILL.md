---
name: flutter-expert
description: Expert guidance for Flutter development, including feature-first architecture, BLoC state management, and best practices for performance and code quality. Use this skill when building or refactoring Flutter applications.
---

# Flutter Expert Skill

This skill provides procedural knowledge and patterns for building high-quality Flutter applications.

## Core Workflows

1.  **Project Setup & Architecture:**
    *   Follow the **Feature-First** structure.
    *   See [architecture.md](references/architecture.md) for directory mapping and layer definitions.

2.  **State Management (BLoC):**
    *   Use `flutter_bloc` and `equatable`.
    *   Adhere to naming conventions (Events = Past Tense, States = Noun + Status).
    *   See [bloc_patterns.md](references/bloc_patterns.md) for patterns and examples.

3.  **Refactoring & Quality Assurance:**
    *   Ensure `const` constructors are used.
    *   Check for proper layer separation.
    *   See [best_practices.md](references/best_practices.md) for performance and styling tips.

## Domain Expertise

- **Clean Architecture:** Separation of Data, Domain, and Presentation.
- **Dependency Injection:** Recommended use of `get_it`.
- **Testing:** Unit testing for Domain, Bloc testing for Presentation.

## Extensibility & Future Platforms

- **Platform-Specific Implementations:** Delegate platform details (e.g., Windows Desktop UI, Android specifics, Web behaviors) to specialized platform skills (e.g., `windows-desktop-skill`).
- **Data Source Substitution:** Ensure that connecting to an online account (Remote Data Source) or swapping local databases (e.g., from SQLite FFI to standard SQLite) is seamless. Do this by defining strict contracts (Interfaces/Abstract classes) in the Domain Layer.

## Tool Integrations

When using this skill, the agent should prioritize:
- Creating files in the `features/` directory following the Clean Architecture structure.
- Ensuring all new states and events extend `Equatable`.
- Using `flutter_lints` as a baseline for code quality.
