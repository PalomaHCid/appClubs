import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/club_model.dart';

class ClubDatabase {
  ClubDatabase._();

  static final ClubDatabase instance = ClubDatabase._();

  static const String _databaseName = 'clubhub.db';
  static const int _databaseVersion = 1;

  static const String _clubsTable = 'clubs_cache';
  static const String _metadataTable = 'catalog_cache_metadata';

  Future<Database>? _databaseFuture;

  Future<Database> get database async {
    final future = _databaseFuture ??= _openDatabase();

    try {
      return await future;
    } catch (_) {
      if (identical(_databaseFuture, future)) {
        _databaseFuture = null;
      }

      rethrow;
    }
  }

  Future<Database> _openDatabase() async {
    final directory = await getDatabasesPath();

    final databasePath = p.join(directory, _databaseName);

    return openDatabase(
      databasePath,
      version: _databaseVersion,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_clubsTable (
        owner_uid TEXT NOT NULL,
        id TEXT NOT NULL,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        category_id TEXT NOT NULL,
        category TEXT NOT NULL,
        manager TEXT,
        total_students INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (owner_uid, id)
      )
    ''');

    await db.execute('''
      CREATE TABLE $_metadataTable (
        owner_uid TEXT PRIMARY KEY NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_clubs_owner_category
      ON $_clubsTable (owner_uid, category)
    ''');

    await db.execute('''
      CREATE INDEX idx_clubs_owner_name
      ON $_clubsTable (owner_uid, name)
    ''');
  }

  Map<String, Object?> _toRow(String uid, ClubModel club, int index) {
    return {
      'owner_uid': uid,
      'id': club.id,
      'code': club.code,
      'name': club.name,
      'description': club.description,
      'category_id': club.categoryId,
      'category': club.category,
      'manager': club.manager,
      'total_students': club.totalStudents,
      'sort_order': index,
    };
  }

  ClubModel _fromRow(Map<String, Object?> row) {
    return ClubModel(
      id: row['id'] as String,
      code: row['code'] as String,
      name: row['name'] as String,
      description: row['description'] as String,
      categoryId: row['category_id'] as String,
      category: row['category'] as String,
      manager: row['manager'] as String?,
      totalStudents: row['total_students'] as int,
    );
  }

  void _validateUid(String uid) {
    if (uid.trim().isEmpty) {
      throw ArgumentError('Se requiere un identificador de usuario.');
    }
  }

  /// Reemplaza el catálogo local dentro de una transacción.
  /// Si ocurre un error, se conserva el catálogo anterior.
  Future<void> replaceClubs(String uid, List<ClubModel> clubs) async {
    _validateUid(uid);

    final db = await database;

    await db.transaction((transaction) async {
      await transaction.delete(
        _clubsTable,
        where: 'owner_uid = ?',
        whereArgs: [uid],
      );

      final batch = transaction.batch();

      for (var i = 0; i < clubs.length; i++) {
        batch.insert(
          _clubsTable,
          _toRow(uid, clubs[i], i),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);

      await transaction.insert(_metadataTable, {
        'owner_uid': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Recupera los clubes conservando el orden de la API.
  Future<List<ClubModel>> readClubs(String uid) async {
    _validateUid(uid);

    final db = await database;

    final rows = await db.query(
      _clubsTable,
      where: 'owner_uid = ?',
      whereArgs: [uid],
      orderBy: 'sort_order ASC',
    );

    return rows.map(_fromRow).toList(growable: false);
  }

  /// Consulta un club específico del catálogo local.
  Future<ClubModel?> readClub(String uid, String clubId) async {
    _validateUid(uid);

    final db = await database;

    final rows = await db.query(
      _clubsTable,
      where: 'owner_uid = ? AND id = ?',
      whereArgs: [uid, clubId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _fromRow(rows.first);
  }

  /// Comprueba si existe una sincronización previa,
  /// incluso cuando el catálogo recibido estaba vacío.
  Future<bool> hasCache(String uid) async {
    _validateUid(uid);

    final db = await database;

    final rows = await db.query(
      _metadataTable,
      where: 'owner_uid = ?',
      whereArgs: [uid],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  /// Fecha de la última sincronización satisfactoria.
  Future<DateTime?> lastUpdated(String uid) async {
    _validateUid(uid);

    final db = await database;

    final rows = await db.query(
      _metadataTable,
      columns: ['updated_at'],
      where: 'owner_uid = ?',
      whereArgs: [uid],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return DateTime.tryParse(rows.first['updated_at'] as String)?.toLocal();
  }

  Future<int> countClubs(String uid) async {
    _validateUid(uid);

    final db = await database;

    final result = await db.rawQuery(
      '''
        SELECT COUNT(*) AS total
        FROM $_clubsTable
        WHERE owner_uid = ?
      ''',
      [uid],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Elimina únicamente el catálogo de la cuenta indicada.
  Future<void> clearUserCache(String uid) async {
    _validateUid(uid);

    final db = await database;

    await db.transaction((transaction) async {
      await transaction.delete(
        _clubsTable,
        where: 'owner_uid = ?',
        whereArgs: [uid],
      );

      await transaction.delete(
        _metadataTable,
        where: 'owner_uid = ?',
        whereArgs: [uid],
      );
    });
  }
}
