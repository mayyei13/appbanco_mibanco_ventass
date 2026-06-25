import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Base de datos SQLite local para operación offline (cartera, visitas, desertores).
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = join(dir, 'mibanco_local.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE cartera_diaria_local (
            id TEXT PRIMARY KEY,
            asesor_id TEXT,
            cliente_id TEXT,
            fecha_asignacion TEXT,
            tipo_gestion TEXT,
            prioridad TEXT,
            score_prioridad INTEGER,
            monto_credito REAL,
            estado_visita TEXT,
            resultado_visita TEXT,
            observacion_visita TEXT,
            timestamp_visita TEXT,
            lat_visita REAL,
            lng_visita REAL,
            pendiente_sync INTEGER NOT NULL DEFAULT 0,
            payload_json TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE visitas_pendientes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cartera_id TEXT NOT NULL,
            estado_visita TEXT,
            resultado_visita TEXT,
            observacion_visita TEXT,
            timestamp_visita TEXT,
            lat_visita REAL,
            lng_visita REAL,
            pendiente_sync INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE clientes_desertores_local (
            id TEXT PRIMARY KEY,
            cliente_id TEXT NOT NULL,
            asesor_id TEXT NOT NULL,
            agencia_id TEXT,
            motivo TEXT NOT NULL,
            institucion_migro TEXT,
            probabilidad_retorno INTEGER,
            observaciones TEXT,
            pendiente_sync INTEGER NOT NULL DEFAULT 0,
            created_at TEXT
          )
        ''');

        await _crearTablaBorradores(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _crearTablaBorradores(db);
        }
      },
    );
  }

  static Future<void> _crearTablaBorradores(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS solicitudes_borrador (
        id TEXT PRIMARY KEY,
        asesor_id TEXT NOT NULL,
        cliente_nombre TEXT,
        paso_actual INTEGER,
        monto_solicitado REAL,
        datos_json TEXT,
        updated_at INTEGER
      )
    ''');
  }

  // ── Cartera local ──────────────────────────────────────────────────────────

  Future<void> guardarCarteraLocal(List<Map<String, dynamic>> registros) async {
    if (registros.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    batch.delete('cartera_diaria_local');
    for (final r in registros) {
      batch.insert('cartera_diaria_local', {
        'id': r['id'],
        'asesor_id': r['asesor_id'],
        'cliente_id': r['cliente_id'],
        'fecha_asignacion': r['fecha_asignacion'],
        'tipo_gestion': r['tipo_gestion'],
        'prioridad': r['prioridad'],
        'score_prioridad': r['score_prioridad'] ?? 0,
        'monto_credito': r['monto_credito'],
        'estado_visita': r['estado_visita'],
        'resultado_visita': r['resultado_visita'],
        'observacion_visita': r['observacion_visita'],
        'timestamp_visita': r['timestamp_visita'],
        'lat_visita': r['lat_visita'],
        'lng_visita': r['lng_visita'],
        'pendiente_sync': 1,
        'payload_json': jsonEncode(r),
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> obtenerCarteraLocal(String asesorId) async {
    final db = await database;
    final rows = await db.query(
      'cartera_diaria_local',
      where: 'asesor_id = ?',
      whereArgs: [asesorId],
    );
    return rows
        .map((r) => jsonDecode(r['payload_json'] as String) as Map<String, dynamic>)
        .toList();
  }

  Future<void> actualizarVisitaLocal({
    required String carteraId,
    required Map<String, dynamic> payload,
  }) async {
    final db = await database;
    final rows = await db.query(
      'cartera_diaria_local',
      where: 'id = ?',
      whereArgs: [carteraId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final data = jsonDecode(rows.first['payload_json'] as String) as Map<String, dynamic>;
    data.addAll(payload);
    await db.update(
      'cartera_diaria_local',
      {
        'estado_visita': payload['estado_visita'],
        'resultado_visita': payload['resultado_visita'],
        'observacion_visita': payload['observacion_visita'],
        'pendiente_sync': 0,
        'payload_json': jsonEncode(data),
      },
      where: 'id = ?',
      whereArgs: [carteraId],
    );
  }

  // ── Visitas pendientes de sync ─────────────────────────────────────────────

  Future<void> guardarVisitaPendiente(Map<String, dynamic> visita) async {
    final db = await database;
    await db.insert('visitas_pendientes', {
      'cartera_id': visita['cartera_id'],
      'estado_visita': visita['estado_visita'],
      'resultado_visita': visita['resultado_visita'],
      'observacion_visita': visita['observacion_visita'],
      'timestamp_visita': visita['timestamp_visita'],
      'lat_visita': visita['lat_visita'],
      'lng_visita': visita['lng_visita'],
      'pendiente_sync': 0,
    });
  }

  Future<List<Map<String, dynamic>>> obtenerVisitasPendientes() async {
    final db = await database;
    return db.query('visitas_pendientes', where: 'pendiente_sync = 0');
  }

  Future<void> marcarVisitaSincronizada(int localId) async {
    final db = await database;
    await db.update(
      'visitas_pendientes',
      {'pendiente_sync': 1},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> eliminarVisitasSincronizadas() async {
    final db = await database;
    await db.delete('visitas_pendientes', where: 'pendiente_sync = 1');
  }

  // ── Desertores locales ─────────────────────────────────────────────────────

  Future<void> guardarDesertorLocal(Map<String, dynamic> registro) async {
    final db = await database;
    await db.insert(
      'clientes_desertores_local',
      registro,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> obtenerDesertoresPendientes() async {
    final db = await database;
    return db.query('clientes_desertores_local', where: 'pendiente_sync = 0');
  }

  Future<void> marcarDesertorSincronizado(String id) async {
    final db = await database;
    await db.update(
      'clientes_desertores_local',
      {'pendiente_sync': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── Borradores de solicitud (offline) ──────────────────────────────────────

  Future<void> guardarBorradorSolicitud({
    required String id,
    required String asesorId,
    required String clienteNombre,
    required int pasoActual,
    required double montoSolicitado,
    required Map<String, dynamic> datosJson,
  }) async {
    final db = await database;
    await db.insert(
      'solicitudes_borrador',
      {
        'id': id,
        'asesor_id': asesorId,
        'cliente_nombre': clienteNombre,
        'paso_actual': pasoActual,
        'monto_solicitado': montoSolicitado,
        'datos_json': jsonEncode(datosJson),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> obtenerBorradores(String asesorId) async {
    final db = await database;
    return db.query(
      'solicitudes_borrador',
      where: 'asesor_id = ?',
      whereArgs: [asesorId],
      orderBy: 'updated_at DESC',
    );
  }

  Future<Map<String, dynamic>?> obtenerBorrador(String id) async {
    final db = await database;
    final rows = await db.query(
      'solicitudes_borrador',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> eliminarBorrador(String id) async {
    final db = await database;
    await db.delete(
      'solicitudes_borrador',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
