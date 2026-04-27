# Flutter Best Practices

## Performance
1.  **Const Constructors:** Use `const` wherever possible to reduce widget rebuilds.
2.  **SizedBox vs Padding:** Prefer `SizedBox(height/width: ...)` for spacing between widgets.
3.  **List View Optimization:** Always use `.builder()` for long or infinite lists.
4.  **Avoid Heavy Work in `build()`:** Never perform data fetching, database calls, or complex calculations inside a `build` method.

## Code Quality
1.  **Lints:** Adhere to `flutter_lints`. Fix all "info" and "warning" messages.
2.  **String Externalization:** Use `AppLocalizations` (intl) for all user-facing strings.
3.  **Error Handling:** Never use empty `catch` blocks. Use a proper `Failure` class to propagate errors to the UI.
4.  **Dependencies:** Use `get_it` for dependency injection to keep widgets clean.

## Styling
1.  **ThemeData:** Define colors, fonts, and button styles in `ThemeData` rather than hardcoding them in widgets.
2.  **Modular Widgets:** If a widget tree is more than 50 lines long, extract parts into smaller, private widgets or separate files.
