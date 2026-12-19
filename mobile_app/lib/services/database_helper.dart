import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/history_item.dart';
import 'web_storage.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static const String _webHistoryKey = 'krishiraksha_history_v1';

  DatabaseHelper._init();

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _database = await _initDB('crop_disease_history.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        imagePath TEXT NOT NULL,
        crop TEXT NOT NULL,
        disease TEXT NOT NULL,
        confidence REAL NOT NULL,
        dateTime TEXT NOT NULL,
        language TEXT NOT NULL,
        isHealthy INTEGER NOT NULL,
        advisoryJson TEXT NOT NULL,
        severityPercentage REAL NOT NULL DEFAULT 0.0,
        plotName TEXT NOT NULL DEFAULT 'Field Plot 1'
      )
    ''');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE history ADD COLUMN severityPercentage REAL NOT NULL DEFAULT 0.0");
      await db.execute("ALTER TABLE history ADD COLUMN plotName TEXT NOT NULL DEFAULT 'Field Plot 1'");
    }
  }

  List<HistoryItem> _readWebList() {
    final raw = storageRead(_webHistoryKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => HistoryItem.fromMap(Map<String, dynamic>.from(e))).toList();
    } catch (_) {
      return [];
    }
  }

  void _writeWebList(List<HistoryItem> items) {
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    storageWrite(_webHistoryKey, encoded);
  }

  Future<int> insertHistory(HistoryItem item) async {
    if (kIsWeb) {
      final list = _readWebList();
      final nextId = (list.isEmpty ? 0 : list.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b)) + 1;
      final webItem = HistoryItem(
        id: nextId,
        imagePath: item.imagePath,
        crop: item.crop,
        disease: item.disease,
        confidence: item.confidence,
        dateTime: item.dateTime,
        language: item.language,
        isHealthy: item.isHealthy,
        advisoryJson: item.advisoryJson,
        severityPercentage: item.severityPercentage,
        plotName: item.plotName,
      );
      list.insert(0, webItem);
      if (list.length > 50) {
        list.removeRange(50, list.length);
      }
      _writeWebList(list);
      return nextId;
    }
    final db = await instance.database;
    return await db!.insert('history', item.toMap());
  }

  Future<List<HistoryItem>> getAllHistory() async {
    if (kIsWeb) {
      return _readWebList();
    }
    final db = await instance.database;
    final result = await db!.query('history', orderBy: 'id DESC');
    return result.map((json) => HistoryItem.fromMap(json)).toList();
  }

  Future<int> deleteHistory(int id) async {
    if (kIsWeb) {
      final list = _readWebList()..removeWhere((item) => item.id == id);
      _writeWebList(list);
      return 1;
    }
    final db = await instance.database;
    return await db!.delete('history', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> clearAllHistory() async {
    if (kIsWeb) {
      final count = _readWebList().length;
      storageRemove(_webHistoryKey);
      return count;
    }
    final db = await instance.database;
    return await db!.delete('history');
  }

  Future close() async {
    if (!kIsWeb && _database != null) {
      final db = await instance.database;
      db?.close();
    }
  }
}
