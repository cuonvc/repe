# Android Local Storage (Flutter)

When building for Android, you use the standard, battle-tested `sqflite` package.

## SQLite Database (`sqflite`)

Unlike Windows, Android has native support for SQLite, so no FFI initialization is needed.

### 1. Setup

Add to `pubspec.yaml`:
```yaml
dependencies:
  sqflite: ^2.3.0
  path_provider: ^2.1.2
  path: ^1.8.3
```

### 2. Creating and Opening the Database

```dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

class AndroidDatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('app_database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // Get the default databases location for Android
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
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

### Architecture Note
Ensure this service implements an `ILocalStorageRepository` interface from your Domain Layer. This ensures your Blocs/UseCases do not know whether they are talking to Android's `sqflite` or Windows' `sqflite_common_ffi`.
