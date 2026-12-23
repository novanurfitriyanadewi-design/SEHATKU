import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:get_storage/get_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Helper singleton untuk database SQLite lokal (`sehatku.db`).
///
/// Pada Web (`kIsWeb`) atau environment test tanpa plugin native, otomatis
/// fallback ke penyimpanan lokal [GetStorage] / memori agar tidak crash.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  static const _dbName = 'sehatku.db';
  static const _dbVersion = 1;
  static const tableCatatan = 'catatan';
  static const _webBoxName = 'sehatku_catatan_local';
  static const _webListKey = 'items';
  static const _webSeqKey = 'next_id';

  final List<Map<String, dynamic>> _memoryFallback = [];
  int _memorySeq = 1;

  DatabaseHelper._init();

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _database = await _initDb(_dbName);
    return _database!;
  }

  Future<Database> _initDb(String fileName) async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, fileName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableCatatan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT NOT NULL,
        isi TEXT NOT NULL,
        dibuatPada TEXT NOT NULL
      )
    ''');
  }

  Future<List<Map<String, dynamic>>> queryCatatan() async {
    if (kIsWeb) {
      return _webReadAll();
    }
    try {
      final db = await database;
      final rows = await db.query(tableCatatan, orderBy: 'dibuatPada DESC');
      // Salin ke Map mutable agar aman dipakai pada RxList.
      return rows.map((row) => Map<String, dynamic>.from(row)).toList();
    } on MissingPluginException {
      return _memoryReadAll();
    } on UnsupportedError {
      return _memoryReadAll();
    }
  }

  Future<int> insertCatatan({
    required String judul,
    required String isi,
    String? dibuatPada,
  }) async {
    final payload = <String, dynamic>{
      'judul': judul,
      'isi': isi,
      'dibuatPada': dibuatPada ?? DateTime.now().toIso8601String(),
    };

    if (kIsWeb) {
      return _webInsert(payload);
    }
    try {
      final db = await database;
      return await db.insert(tableCatatan, payload);
    } on MissingPluginException {
      return _memoryInsert(payload);
    } on UnsupportedError {
      return _memoryInsert(payload);
    }
  }

  Future<int> deleteCatatan(int id) async {
    if (kIsWeb) {
      return _webDelete(id);
    }
    try {
      final db = await database;
      return await db.delete(tableCatatan, where: 'id = ?', whereArgs: [id]);
    } on MissingPluginException {
      return _memoryDelete(id);
    } on UnsupportedError {
      return _memoryDelete(id);
    }
  }

  // ---- Fallback Web (GetStorage) ----

  Future<GetStorage> _webBox() async {
    await GetStorage.init(_webBoxName);
    return GetStorage(_webBoxName);
  }

  Future<List<Map<String, dynamic>>> _webReadAll() async {
    final box = await _webBox();
    final raw = box.read<List<dynamic>>(_webListKey) ?? const [];
    final list = raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    list.sort(
      (a, b) => (b['dibuatPada'] ?? '').toString().compareTo(
            (a['dibuatPada'] ?? '').toString(),
          ),
    );
    return list;
  }

  Future<int> _webInsert(Map<String, dynamic> payload) async {
    final box = await _webBox();
    final list = await _webReadAll();
    final nextId = box.read<int>(_webSeqKey) ?? 1;
    final entry = <String, dynamic>{'id': nextId, ...payload};
    list.insert(0, entry);
    await box.write(_webSeqKey, nextId + 1);
    await box.write(_webListKey, list);
    return nextId;
  }

  Future<int> _webDelete(int id) async {
    final box = await _webBox();
    final list = await _webReadAll();
    final before = list.length;
    list.removeWhere((item) => item['id'] == id);
    await box.write(_webListKey, list);
    return before - list.length;
  }

  // ---- Fallback unit test tanpa plugin native ----

  List<Map<String, dynamic>> _memoryReadAll() {
    final list = _memoryFallback.map((e) => Map<String, dynamic>.from(e)).toList();
    list.sort(
      (a, b) => (b['dibuatPada'] ?? '').toString().compareTo(
            (a['dibuatPada'] ?? '').toString(),
          ),
    );
    return list;
  }

  int _memoryInsert(Map<String, dynamic> payload) {
    final id = _memorySeq++;
    _memoryFallback.insert(0, <String, dynamic>{'id': id, ...payload});
    return id;
  }

  int _memoryDelete(int id) {
    final before = _memoryFallback.length;
    _memoryFallback.removeWhere((item) => item['id'] == id);
    return before - _memoryFallback.length;
  }
}
