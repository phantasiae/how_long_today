import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'worktime_database.db');
    return await openDatabase(
      path,
      version: 3, // Incremented version to add remark column
      onCreate: _onCreate,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS worktime');
          await _onCreate(db, newVersion);
        } else if (oldVersion == 2) {
          // Migration to add remark column
          await db.execute('ALTER TABLE worktime ADD COLUMN remark TEXT');
        }
      },
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE worktime (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        count INTEGER NOT NULL,
        remark TEXT
      )
    ''');
  }

  Future<int> insertWorkTime(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert(
      'worktime',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> queryAllWorkTimes() async {
    Database db = await database;
    return await db.query('worktime', orderBy: 'date DESC');
  }

  Future<Map<String, dynamic>?> getWorkTimeByDate(String date) async {
    Database db = await database;
    List<Map<String, dynamic>> results = await db.query(
      'worktime',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> updateWorkTime(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id'];
    return await db.update('worktime', row, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteWorkTime(int id) async {
    Database db = await database;
    return await db.delete('worktime', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAllWorkTimes() async {
    Database db = await database;
    return await db.delete('worktime');
  }

  Future<List<String>> getUniqueRemarks() async {
    Database db = await database;
    List<Map<String, dynamic>> results = await db.query(
      'worktime',
      columns: ['remark'],
      where: 'remark IS NOT NULL AND remark != ""',
      distinct: true,
      orderBy: 'date DESC',
      limit: 10,
    );
    return results.map((item) => item['remark'] as String).toList();
  }
}
