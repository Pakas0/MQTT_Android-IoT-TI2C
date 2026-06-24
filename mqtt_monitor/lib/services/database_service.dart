import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/sensor_reading.dart';
import '../models/mqtt_config.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await init();
    return _db!;
  }

  Future<Database> init() async {
    String dbPath = await getDatabasesPath();
    String path = join(dbPath, 'mqtt_monitor.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE sensor_readings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            value REAL NOT NULL,
            timestamp TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE mqtt_config (
            id INTEGER PRIMARY KEY,
            host TEXT NOT NULL,
            port INTEGER NOT NULL,
            username TEXT,
            password TEXT
          )
        ''');
      },
    );
  }

  // Sensor Readings Methods
  Future<void> insertReading(SensorReading reading) async {
    final db = await database;
    await db.insert(
      'sensor_readings',
      reading.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SensorReading>> getReadings(String type) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sensor_readings',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'timestamp DESC',
    );

    return List.generate(maps.length, (i) {
      return SensorReading.fromMap(maps[i]);
    });
  }

  Future<List<SensorReading>> getLastN(String type, int n) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sensor_readings',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'timestamp DESC',
      limit: n,
    );

    // Return reversed so oldest is first in chart
    return List.generate(maps.length, (i) {
      return SensorReading.fromMap(maps[i]);
    }).reversed.toList();
  }

  // MQTT Config Methods
  Future<void> saveConfig(MqttConfig config) async {
    final db = await database;
    await db.insert(
      'mqtt_config',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MqttConfig?> getConfig() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'mqtt_config',
      where: 'id = ?',
      whereArgs: [1],
    );

    if (maps.isNotEmpty) {
      return MqttConfig.fromMap(maps.first);
    }
    return null;
  }
}
