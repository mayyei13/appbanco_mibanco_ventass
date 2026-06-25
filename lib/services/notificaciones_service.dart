import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/asesor_helper.dart';

/// HU-14: Alertas de cartera y notificaciones del asesor.
class NotificacionesService {
  final _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> obtenerAlertas(String userId) async {
    try {
      final asesor = await _supabase
          .from('asesores')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (asesor == null) return [];

      final asesorId = asesor['id'];

      final alertas = await _supabase
          .from('alertas_cartera')
          .select('id, tipo_alerta, mensaje, leida, created_at, clientes(nombres, apellidos)')
          .eq('asesor_id', asesorId)
          .eq('leida', false)
          .order('created_at', ascending: false)
          .limit(20);

      final notifs = await _supabase
          .from('notificaciones')
          .select('id, titulo, cuerpo, tipo, leida, created_at')
          .eq('asesor_id', asesorId)
          .eq('leida', false)
          .order('created_at', ascending: false)
          .limit(20);

      final lista = <Map<String, dynamic>>[];
      for (final a in (alertas as List<dynamic>)) {
        lista.add({...Map<String, dynamic>.from(a as Map), 'origen': 'alerta'});
      }
      for (final n in (notifs as List<dynamic>)) {
        lista.add({...Map<String, dynamic>.from(n as Map), 'origen': 'notificacion'});
      }
      lista.sort((a, b) {
        final fa = a['created_at']?.toString() ?? '';
        final fb = b['created_at']?.toString() ?? '';
        return fb.compareTo(fa);
      });
      return lista;
    } catch (e) {
      debugPrint('Error cargando notificaciones: $e');
      return [];
    }
  }

  Future<void> registrarCambioEstadoSolicitud({
    required String asesorId,
    required String numeroExpediente,
    required String estadoAnterior,
    required String estadoNuevo,
  }) async {
    if (estadoAnterior == estadoNuevo) return;

    try {
      await _supabase.from('notificaciones').insert({
        'asesor_id': asesorId,
        'titulo': 'Cambio de estado de solicitud',
        'cuerpo':
            'La solicitud $numeroExpediente cambió de $estadoAnterior a $estadoNuevo.',
        'tipo': 'solicitud_estado',
        'leida': false,
      });
    } catch (e) {
      debugPrint('Error registrando notificación de estado: $e');
    }
  }

  Future<void> suscribirCambiosSolicitud({
    required String authUserId,
    required void Function(Map<String, dynamic> notificacion) onCambio,
  }) async {
    final asesorId = await AsesorHelper.resolverAsesorId(authUserId);
    if (asesorId == null) return;

    _supabase
        .channel('solicitudes_estado_$asesorId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'solicitudes_credito',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'asesor_id',
            value: asesorId,
          ),
          callback: (payload) {
            final anterior = payload.oldRecord;
            final nuevo = payload.newRecord;
            final estadoAnterior = anterior['estado']?.toString() ?? '';
            final estadoNuevo = nuevo['estado']?.toString() ?? '';
            if (estadoAnterior == estadoNuevo) return;

            onCambio({
              'titulo': 'Cambio de estado de solicitud',
              'cuerpo':
                  'La solicitud ${nuevo['numero_expediente'] ?? ''} cambió a $estadoNuevo.',
              'tipo': 'solicitud_estado',
              'data': nuevo,
            });
          },
        )
        .subscribe();
  }

  Future<void> suscribirDecisionesComite({
    required String authUserId,
    required void Function(Map<String, dynamic> notificacion) onDecision,
  }) async {
    await suscribirCambiosSolicitud(
      authUserId: authUserId,
      onCambio: onDecision,
    );
  }

  Future<void> marcarLeida(String id, String origen) async {
    try {
      final tabla = origen == 'alerta' ? 'alertas_cartera' : 'notificaciones';
      await _supabase.from(tabla).update({'leida': true}).eq('id', id);
    } catch (e) {
      debugPrint('Error marcando notificación: $e');
    }
  }
}
