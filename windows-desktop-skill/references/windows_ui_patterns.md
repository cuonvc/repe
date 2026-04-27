# Windows UI & Window Management

When building for Windows, the application should feel like a native desktop app rather than a stretched mobile app.

## Window Management (`window_manager`)

Use `window_manager` to control the native window behavior (size, position, maximizing, minimizing, frameless windows, etc.).

### 1. Setup

Add to `pubspec.yaml`:
```yaml
dependencies:
  window_manager: ^0.4.3
```

### 2. Initialization

In `main.dart`, before `runApp`, ensure the window manager is initialized and set your default window parameters.

```dart
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Must add this line.
  await windowManager.ensureInitialized();

  WindowOptions windowOptions = const WindowOptions(
    size: Size(800, 600),
    minimumSize: Size(400, 300),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.normal,
  );
  
  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(const MyApp());
}
```

## Desktop UI Patterns

1. **Mouse Cursors**: Ensure interactive elements use `SystemMouseCursors.click` or `SystemMouseCursors.text` appropriately to give desktop users feedback.
2. **Context Menus**: Use the `context_menus` package or built-in Flutter menus for right-click actions.
3. **Keyboard Shortcuts**: Wrap parts of your UI in `Shortcuts` and `Actions` widgets to allow for robust keyboard navigation (e.g., Ctrl+S to save, Ctrl+O to open/import).
4. **Scrollbars**: Desktop users expect visible scrollbars that they can click and drag. Consider wrapping lists in `Scrollbar` with `thumbVisibility: true`.
