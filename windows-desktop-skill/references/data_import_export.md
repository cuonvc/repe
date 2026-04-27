# Data Import & Export on Windows

For Windows applications, users expect to be able to save files (export) to their chosen directories and open files (import) from anywhere on their system.

## Required Packages

Add to `pubspec.yaml`:
```yaml
dependencies:
  file_picker: ^8.0.0
  path_provider: ^2.1.2
```

## Exporting Data (Save File Dialog)

To export data (e.g., as JSON, CSV, or a custom binary format), use `file_picker` to prompt the user for a save location, then write the data to that location using standard Dart `File` operations.

```dart
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';

class ExportService {
  /// Exports a list of objects to a JSON file.
  static Future<void> exportDataToJson(List<Map<String, dynamic>> data) async {
    // 1. Ask the user where to save the file
    String? outputFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Export Data to JSON',
      fileName: 'export_data.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    // 2. Check if the user canceled the dialog
    if (outputFile == null) {
      // User canceled the picker
      return;
    }

    // 3. Serialize data to JSON string
    final jsonString = jsonEncode(data);

    // 4. Write string to the selected file
    final file = File(outputFile);
    await file.writeAsString(jsonString);
  }
}
```

## Importing Data (Open File Dialog)

To import data, prompt the user to select a file, read its contents, and parse it.

```dart
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';

class ImportService {
  /// Imports data from a user-selected JSON file.
  static Future<List<Map<String, dynamic>>?> importDataFromJson() async {
    // 1. Ask the user to pick a file
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Import Data from JSON',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    // 2. Check if user canceled the dialog or no file was selected
    if (result == null || result.files.single.path == null) {
      return null; // Canceled
    }

    // 3. Read the file
    final filePath = result.files.single.path!;
    final file = File(filePath);
    final jsonString = await file.readAsString();

    // 4. Parse the JSON string
    try {
      final List<dynamic> parsedList = jsonDecode(jsonString);
      // Cast to List<Map<String, dynamic>>
      return parsedList.cast<Map<String, dynamic>>();
    } catch (e) {
      // Handle parsing error
      print('Failed to parse JSON: \$e');
      throw Exception('Invalid file format');
    }
  }
}
```

## Best Practices

1. **Error Handling**: Always wrap file reading/writing and JSON parsing in `try-catch` blocks.
2. **Permissions**: Windows desktop apps generally have broad file system access, but it's best to always rely on user-selected paths via `file_picker` or standard paths from `path_provider` to avoid unexpected permission errors.
3. **Large Files**: If importing or exporting huge files, consider using `Isolate` (via `compute`) for the JSON serialization/deserialization to prevent freezing the UI thread.
