# Local Storage on Windows (Flutter)

When building a Windows desktop app with Flutter, local storage patterns differ slightly from mobile (Android/iOS).

## SQLite Database (`sqflite_common_ffi`)

The standard `sqflite` package does not work on Windows. You must use `sqflite_common_ffi`.

### 1. Setup

Add to `pubspec.yaml`:
```yaml
dependencies:
  sqflite_common_ffi: ^2.3.0
  path_provider: ^2.1.2
  path: ^1.8.3
```

### 2. Initialization

Before accessing the database, you must initialize the FFI (Foreign Function Interface) database factory. This is typically done in `main.dart` or your database service initialization.

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Initialize FFI for Windows/Linux/MacOS
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  
  runApp(const MyApp());
}
```

### 3. Creating and Opening the Database

```dart
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('app_database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // Use path_provider to get the Documents directory
    final appDocDir = await getApplicationDocumentsDirectory();
    
    // It's recommended to create a specific folder for your app
    final appDirPath = join(appDocDir.path, 'MyAppName');
    final dbPath = join(appDirPath, filePath);

    return await openDatabase(
      dbPath,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
  }
}
```

## Simple Key-Value Storage (`shared_preferences`)

For simple settings or preferences, `shared_preferences` works out of the box on Windows (it writes to a JSON file in the user's `AppData\Roaming` directory).

```dart
import 'package:shared_preferences/shared_preferences.dart';

Future<void> saveSettings(String key, String value) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(key, value);
}

Future<String?> loadSettings(String key) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString(key);
}
```
