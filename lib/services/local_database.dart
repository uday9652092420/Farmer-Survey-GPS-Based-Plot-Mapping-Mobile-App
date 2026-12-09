import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/farmer.dart';
import '../models/plot.dart';

class LocalDatabase {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      path.join(dbPath, 'farmer_survey.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE farmers (
            farmer_id TEXT PRIMARY KEY, full_name TEXT NOT NULL, phone TEXT UNIQUE,
            village TEXT, district TEXT, state TEXT, survey_answers TEXT NOT NULL,
            media TEXT NOT NULL, signature_url TEXT, synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE plots (
            plot_id TEXT PRIMARY KEY, farmer_id TEXT NOT NULL REFERENCES farmers(farmer_id),
            survey_number TEXT, ownership TEXT, crop_type TEXT, irrigation_source TEXT,
            soil_type TEXT, area_sq_m REAL NOT NULL DEFAULT 0, geometry TEXT NOT NULL,
            media TEXT NOT NULL, details TEXT NOT NULL, synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE pending_deletes (
            entity_type TEXT NOT NULL, entity_id TEXT NOT NULL,
            PRIMARY KEY (entity_type, entity_id)
          )
        ''');
      },
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
    return _database!;
  }

  Future<List<Farmer>> getFarmers() async {
    final db = await database;
    final rows = await db.query('farmers', orderBy: 'full_name COLLATE NOCASE');
    final farmers = <Farmer>[];
    for (final row in rows) {
      farmers.add(Farmer.fromDatabase(
        row,
        (await db.query('plots',
                where: 'farmer_id = ?', whereArgs: [row['farmer_id']]))
            .map(Plot.fromDatabase)
            .toList(),
      ));
    }
    return farmers;
  }

  Future<Farmer?> getFarmer(String id) async {
    final db = await database;
    final rows = await db.query('farmers',
        where: 'farmer_id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final plots =
        await db.query('plots', where: 'farmer_id = ?', whereArgs: [id]);
    return Farmer.fromDatabase(
        rows.first, plots.map(Plot.fromDatabase).toList());
  }

  Future<void> saveFarmer(Farmer farmer) async {
    final db = await database;
    final values = farmer.toDatabase();
    final updated = await db.update(
      'farmers',
      Map<String, Object?>.from(values)..remove('farmer_id'),
      where: 'farmer_id = ?',
      whereArgs: [farmer.farmerId],
    );
    if (updated == 0) await db.insert('farmers', values);
  }

  Future<void> saveRemoteFarmer(Farmer farmer) async {
    final db = await database;
    await db.transaction((transaction) async {
      final rows = await transaction.query(
        'farmers',
        columns: ['synced'],
        where: 'farmer_id = ?',
        whereArgs: [farmer.farmerId],
        limit: 1,
      );
      if (rows.isNotEmpty && rows.first['synced'] == 0) return;
      final values = farmer.toDatabase();
      if (rows.isEmpty) {
        await transaction.insert('farmers', values);
      } else {
        await transaction.update(
          'farmers',
          Map<String, Object?>.from(values)..remove('farmer_id'),
          where: 'farmer_id = ?',
          whereArgs: [farmer.farmerId],
        );
      }

      final remotePlotIds = farmer.plots.map((plot) => plot.plotId).toSet();
      final localPlots = await transaction.query(
        'plots',
        columns: ['plot_id', 'synced'],
        where: 'farmer_id = ?',
        whereArgs: [farmer.farmerId],
      );
      for (final localPlot in localPlots) {
        if (localPlot['synced'] == 1 &&
            !remotePlotIds.contains(localPlot['plot_id'])) {
          await transaction.delete(
            'plots',
            where: 'plot_id = ?',
            whereArgs: [localPlot['plot_id']],
          );
        }
      }
      for (final plot in farmer.plots) {
        await transaction.insert(
          'plots',
          plot.toDatabase(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteFarmer(String id) async {
    final db = await database;
    await db.insert(
        'pending_deletes', {'entity_type': 'farmer', 'entity_id': id},
        conflictAlgorithm: ConflictAlgorithm.replace);
    await db.delete('plots', where: 'farmer_id = ?', whereArgs: [id]);
    await db.delete('farmers', where: 'farmer_id = ?', whereArgs: [id]);
  }

  Future<void> savePlot(Plot plot) async {
    final db = await database;
    await db.insert('plots', plot.toDatabase(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    await db.update('farmers', {'synced': 0},
        where: 'farmer_id = ?', whereArgs: [plot.farmerId]);
  }

  Future<void> deletePlot(String plotId) async {
    final db = await database;
    final rows = await db.query('plots',
        columns: ['farmer_id'], where: 'plot_id = ?', whereArgs: [plotId]);
    if (rows.isEmpty) return;
    await db.insert(
        'pending_deletes', {'entity_type': 'plot', 'entity_id': plotId},
        conflictAlgorithm: ConflictAlgorithm.replace);
    await db.delete('plots', where: 'plot_id = ?', whereArgs: [plotId]);
    await db.update('farmers', {'synced': 0},
        where: 'farmer_id = ?', whereArgs: [rows.first['farmer_id']]);
  }

  Future<List<Farmer>> getPendingFarmers() async {
    final db = await database;
    final rows = await db.query('farmers', where: 'synced = 0');
    final pending = <Farmer>[];
    for (final row in rows) {
      final plotRows = await db.query('plots',
          where: 'farmer_id = ?', whereArgs: [row['farmer_id']]);
      pending.add(
          Farmer.fromDatabase(row, plotRows.map(Plot.fromDatabase).toList()));
    }
    return pending;
  }

  Future<void> markSynced(Farmer farmer) async {
    final db = await database;
    await db.update('farmers', {'synced': 1},
        where: 'farmer_id = ?', whereArgs: [farmer.farmerId]);
    await db.update('plots', {'synced': 1},
        where: 'farmer_id = ?', whereArgs: [farmer.farmerId]);
  }

  Future<List<Map<String, Object?>>> getPendingDeletes() async {
    final db = await database;
    return db.query('pending_deletes');
  }

  Future<void> clearPendingDeletes() async {
    final db = await database;
    await db.delete('pending_deletes');
  }
}
