import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/utils/asesor_helper.dart';

/// Estados posibles de una solicitud en el tablero.
enum EstadoSolicitud {
  borrador,
  enviada,
  enComite,
  aprobada,
  rechazada,
}

abstract class MisSolicitudesRepository {
  Future<List<Map<String, dynamic>>> obtenerPorEstado(
    String authUserId,
    EstadoSolicitud estado,
  );

  Future<List<Map<String, dynamic>>> obtenerTodas(String authUserId);

  Future<Map<String, dynamic>?> obtenerDetalle(String solicitudId);

  Future<String> enviarAlComite(String solicitudId);

  Future<void> agregarNotaInterna({
    required String solicitudId,
    required String authUserId,
    required String contenido,
  });

  Future<List<Map<String, dynamic>>> obtenerNotas(String solicitudId);
}

class MisSolicitudesRepositoryImpl implements MisSolicitudesRepository {
  final _supabase = Supabase.instance.client;

  static const _selectDetalle = '''
    id,
    numero_expediente,
    asesor_id,
    cliente_id,
    tipo_negocio,
    nombre_negocio,
    antiguedad_negocio_meses,
    ingresos_estimados,
    gastos_mensuales,
    monto_solicitado,
    plazo_meses,
    destino_credito,
    cuota_estimada,
    tea_referencial,
    estado,
    monto_aprobado,
    motivo_rechazo,
    condicion_adicional,
    analista_asignado,
    created_at,
    updated_at,
    clientes (
      nombres,
      apellidos,
      numero_documento,
      telefono
    ),
    solicitudes_documento (
      id,
      tipo_documento,
      storage_url,
      tamanio_kb
    )
  ''';

  List<String> _estadosDb(EstadoSolicitud estado) {
    switch (estado) {
      case EstadoSolicitud.borrador:
        return ['borrador'];
      case EstadoSolicitud.enviada:
        return ['enviado'];
      case EstadoSolicitud.enComite:
        return ['recibido_comite', 'en_evaluacion'];
      case EstadoSolicitud.aprobada:
        return ['aprobado', 'condicionado', 'desembolsado'];
      case EstadoSolicitud.rechazada:
        return ['rechazado'];
    }
  }

  Map<String, dynamic> _mapRow(Map<String, dynamic> row) {
    final cliente = row['clientes'] as Map<String, dynamic>?;
    final nombres = cliente?['nombres']?.toString() ?? '';
    final apellidos = cliente?['apellidos']?.toString() ?? '';
    return {
      ...row,
      'cliente': '$nombres $apellidos'.trim(),
      'monto': row['monto_solicitado'],
      'created_at': row['created_at'],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerPorEstado(
    String authUserId,
    EstadoSolicitud estado,
  ) async {
    final asesorId = await AsesorHelper.resolverAsesorId(authUserId);
    if (asesorId == null) return [];

    final estados = _estadosDb(estado);
    final response = await _supabase
        .from('solicitudes_credito')
        .select('''
          id,
          numero_expediente,
          monto_solicitado,
          plazo_meses,
          cuota_estimada,
          tea_referencial,
          estado,
          created_at,
          updated_at,
          clientes (nombres, apellidos, numero_documento)
        ''')
        .eq('asesor_id', asesorId)
        .inFilter('estado', estados)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => _mapRow(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerTodas(String authUserId) async {
    final asesorId = await AsesorHelper.resolverAsesorId(authUserId);
    if (asesorId == null) return [];

    final response = await _supabase
        .from('solicitudes_credito')
        .select('''
          id,
          numero_expediente,
          monto_solicitado,
          plazo_meses,
          cuota_estimada,
          tea_referencial,
          estado,
          created_at,
          updated_at,
          clientes (nombres, apellidos, numero_documento)
        ''')
        .eq('asesor_id', asesorId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => _mapRow(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<Map<String, dynamic>?> obtenerDetalle(String solicitudId) async {
    final data = await _supabase
        .from('solicitudes_credito')
        .select(_selectDetalle)
        .eq('id', solicitudId)
        .maybeSingle();
    if (data == null) return null;
    return _mapRow(Map<String, dynamic>.from(data));
  }

  @override
  Future<String> enviarAlComite(String solicitudId) async {
    await _supabase.from('solicitudes_credito').update({
      'estado': 'recibido_comite',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', solicitudId);
    return solicitudId;
  }

  @override
  Future<void> agregarNotaInterna({
    required String solicitudId,
    required String authUserId,
    required String contenido,
  }) async {
    final asesorId = await AsesorHelper.resolverAsesorId(authUserId);
    if (asesorId == null) return;

    await _supabase.from('solicitudes_notas_internas').insert({
      'solicitud_id': solicitudId,
      'asesor_id': asesorId,
      'contenido': contenido.trim().length > 500
          ? contenido.trim().substring(0, 500)
          : contenido.trim(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerNotas(String solicitudId) async {
    final response = await _supabase
        .from('solicitudes_notas_internas')
        .select('id, contenido, created_at, asesores(nombres, apellidos)')
        .eq('solicitud_id', solicitudId)
        .order('created_at', ascending: false);
    return (response as List).cast<Map<String, dynamic>>();
  }
}
