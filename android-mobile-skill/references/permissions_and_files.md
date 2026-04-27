# Permissions & File System on Android

Android requires explicit runtime permissions to read/write files outside of the application's sandbox (Scoped Storage).

## Required Packages

Add to `pubspec.yaml`:
```yaml
dependencies:
  permission_handler: ^11.0.1
  path_provider: ^2.1.2
  file_picker: ^8.0.0 # Also works on Android for user-selected paths
```

## Android Manifest Setup

To request storage access, update `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Required for Android 9 and lower -->
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
</manifest>
```

## Requesting Permissions in Dart

Always verify and request permissions before accessing external directories or launching a file picker for specific locations.

```dart
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestStoragePermission() async {
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      status = await Permission.storage.request();
    }
    return status.isGranted;
  }
}
```

## Importing/Exporting Data

On modern Android (10+), **Scoped Storage** heavily restricts direct file access. The safest way to export/import user data is using the Storage Access Framework, which `file_picker` handles under the hood.

```dart
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class AndroidFileService {
  static Future<void> exportData(String jsonString) async {
    // Let the user choose where to save the file
    String? outputFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Backup',
      fileName: 'backup.json',
    );

    if (outputFile != null) {
      final file = File(outputFile);
      await file.writeAsString(jsonString);
    }
  }
}
```
