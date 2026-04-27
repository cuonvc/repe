# Android UI Patterns & Navigation

Building for Android means designing for touch interfaces, accommodating various screen sizes, and respecting system-level navigation.

## 1. Material Design 3

Flutter defaults to Material 3. Ensure your theme utilizes M3 features for a native Android feel.

```dart
import 'package:flutter/material.dart';

final androidTheme = ThemeData(
  useMaterial3: true,
  colorSchemeSeed: Colors.blue,
  brightness: Brightness.light,
  appBarTheme: const AppBarTheme(
    centerTitle: false, // Standard Android left-aligned title
    elevation: 0,
  ),
);
```

## 2. Safe Area

Android devices have status bars, navigation bars, and screen cutouts (notches). Always wrap top-level page content (unless using an `Scaffold` which handles this automatically) in a `SafeArea`.

```dart
Widget build(BuildContext context) {
  return Scaffold(
    body: SafeArea(
      child: ListView(
        // content
      ),
    ),
  );
}
```

## 3. Hardware Back Button (`PopScope`)

Android devices have a physical or gesture-based system back button. You must handle it to prevent users from accidentally exiting the app during important tasks (e.g., filling out a form).

*Note: `WillPopScope` is deprecated. Use `PopScope`.*

```dart
import 'package:flutter/material.dart';

class FormPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevents immediate popping
      onPopInvoked: (didPop) async {
        if (didPop) return;
        
        // Show confirmation dialog before popping
        final shouldPop = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Discard changes?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Discard'),
              ),
            ],
          ),
        );

        if (shouldPop ?? false) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Edit Item')),
        body: const Center(child: Text('Form goes here')),
      ),
    );
  }
}
```
