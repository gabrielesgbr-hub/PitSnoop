import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Base de datos local (sqflite). Singleton: una sola conexión para toda la app.
class LocalDb {
  LocalDb._();
  static final LocalDb instancia = LocalDb._();

  static const nombreArchivo = 'snoop_routes.db';
  /// v1: vehiculos. v2: historial_cache.
  static const _version = 2;

  Future<Database>? _db;

  Future<Database> get db => _db ??= _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), nombreArchivo);
    return openDatabase(
      ruta,
      version: _version,
      onCreate: _crear,
      onUpgrade: _migrar,
    );
  }

  Future<void> _crear(Database db, int version) async {
    await _crearVehiculos(db);
    await _crearHistorial(db);
  }

  /// Teléfonos con una versión anterior: agrega solo lo que les falta.
  Future<void> _migrar(Database db, int versionAnterior, int versionNueva) async {
    if (versionAnterior < 2) await _crearHistorial(db);
  }

  Future<void> _crearHistorial(Database db) async {
    // `datos`: el servicio como JSON (Servicio.toJson).
    await db.execute('''
      CREATE TABLE historial_cache (
        id TEXT PRIMARY KEY,
        usuario_id TEXT NOT NULL,
        creado_en TEXT NOT NULL,
        datos TEXT NOT NULL
      )
    ''');
  }

  Future<void> _crearVehiculos(Database db) async {
    await db.execute('''
      CREATE TABLE vehiculos (
        id TEXT PRIMARY KEY,
        cliente_id TEXT NOT NULL,
        marca TEXT NOT NULL,
        modelo TEXT NOT NULL,
        anio INTEGER,
        placas TEXT,
        color TEXT,
        creado_en TEXT
      )
    ''');
  }
}
