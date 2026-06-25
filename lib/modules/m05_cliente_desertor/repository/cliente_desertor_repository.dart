import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/database_helper.dart';
import '../../../services/visita_sync_service.dart';

abstract class ClienteDesertorRepository {
  Future<List<Map<String, dynamic>>> obtenerDesertores(String userId);
  Future<bool> registrarDesertor({
    required String clienteId,
    required String asesorId,
    required String motivo,
    String? institucionMigro,
    required int probabilidadRetorno,
    String? observaciones,
  });
}

class ClienteDesertorRepositoryImpl implements ClienteDesertorRepository {
  final _supabase = Supabase.instance.client;
  final _db = DatabaseHelper.instance;
  final _sync = VisitaSyncService();

  String _generarUuid() {
    final r = Random();
    final part = List.generate(4, (_) => r.nextInt(0x10000).toRadixString(16).padLeft(4, '0'));
    return '${part[0]}${part[1]}-${part[2]}-${part[3]}-${r.nextInt(0x10000).toRadixString(16).padLeft(4, '0')}-${List.generate(3, (_) => r.nextInt(0x10000).toRadixString(16).padLeft(4, '0')).join('-')}';
  }

  Future<String?> _resolverAsesorId(String userId) async {
    final asesor = await _supabase
        .from('asesores')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    return asesor?['id']?.toString();
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerDesertores(String userId) async {
    final asesorId = await _resolverAsesorId(userId);
    if (asesorId == null) return [];

    final hoy = DateTime.now().toIso8601String().substring(0, 10);

    try {
      var response = await _consultarDesertores(asesorId, hoy);
      if (response.isEmpty) {
        final reciente = await _supabase
            .from('cartera_diaria')
            .select('fecha_asignacion')
            .eq('asesor_id', asesorId)
            .eq('tipo_gestion', 'DESERTOR')
            .order('fecha_asignacion', ascending: false)
            .limit(1)
            .maybeSingle();
        if (reciente != null) {
          final fecha = reciente['fecha_asignacion']?.toString() ?? hoy;
          final fechaStr = fecha.length >= 10 ? fecha.substring(0, 10) : hoy;
          response = await _consultarDesertores(asesorId, fechaStr);
        }
      }
      return response;
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _consultarDesertores(
    String asesorId,
    String fecha,
  ) async {
    final response = await _supabase
        .from('cartera_diaria')
        .select('''
          id,
          estado_visita,
          tipo_gestion,
          clientes (
            id,
            numero_documento,
            nombres,
            apellidos,
            tipo_negocio,
            nombre_negocio
          )
        ''')
        .eq('asesor_id', asesorId)
        .eq('fecha_asignacion', fecha)
        .eq('tipo_gestion', 'DESERTOR');

    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }

  @override
  Future<bool> registrarDesertor({
    required String clienteId,
    required String asesorId,
    required String motivo,
    String? institucionMigro,
    required int probabilidadRetorno,
    String? observaciones,
  }) async {
    final id = _generarUuid();
    final registro = {
      'id': id,
      'cliente_id': clienteId,
      'asesor_id': asesorId,
      'motivo': motivo,
      'institucion_migro': institucionMigro,
      'probabilidad_retorno': probabilidadRetorno,
      'observaciones': observaciones,
      'pendiente_sync': 0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

    final online = await _sync.tieneConexion();
    if (!online) {
      await _db.guardarDesertorLocal(registro);
      return true;
    }

    try {
      await _supabase.from('clientes_desertores').insert({
        'id': id,
        'cliente_id': clienteId,
        'asesor_id': asesorId,
        'motivo': motivo,
        'institucion_migro': institucionMigro,
        'probabilidad_retorno': probabilidadRetorno,
        'observaciones': observaciones,
        'pendiente_sync': false,
      });

      await _supabase.from('cartera_diaria').update({
        'estado_visita': 'visitado',
        'resultado_visita': 'Desertor registrado',
        'timestamp_visita': DateTime.now().toUtc().toIso8601String(),
      }).eq('cliente_id', clienteId).eq('asesor_id', asesorId);

      return true;
    } catch (_) {
      await _db.guardarDesertorLocal(registro);
      return true;
    }
  }
}
