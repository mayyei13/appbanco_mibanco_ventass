import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/database_helper.dart';

/// RF-18: Cola local de visitas y desertores pendientes cuando no hay conexión.
class VisitaSyncService {
  final _supabase = Supabase.instance.client;
  final _connectivity = Connectivity();
  final _db = DatabaseHelper.instance;

  Future<bool> tieneConexion() async {
    final result = await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  Future<void> guardarPendiente(Map<String, dynamic> visita) async {
    try {
      await _db.guardarVisitaPendiente(visita);
    } catch (e) {
      debugPrint('⚠️ [SYNC] no se pudo guardar visita local: $e');
    }
  }

  Future<List<Map<String, dynamic>>> obtenerPendientes() async {
    return _db.obtenerVisitasPendientes();
  }

  Future<int> sincronizarPendientes() async {
    if (!await tieneConexion()) return 0;

    List<Map<String, dynamic>> pendientes;
    try {
      pendientes = await _db.obtenerVisitasPendientes();
    } catch (e) {
      debugPrint('⚠️ [SYNC] visitas locales omitidas: $e');
      return 0;
    }
    if (pendientes.isEmpty) return 0;

    var sincronizados = 0;

    for (final visita in pendientes) {
      try {
        await _supabase.from('cartera_diaria').update({
          'estado_visita': visita['estado_visita'],
          'resultado_visita': visita['resultado_visita'],
          'observacion_visita': visita['observacion_visita'],
          'timestamp_visita': visita['timestamp_visita'],
          'lat_visita': visita['lat_visita'],
          'lng_visita': visita['lng_visita'],
          'pendiente_sync': false,
        }).eq('id', visita['cartera_id']);

        await _db.marcarVisitaSincronizada(visita['id'] as int);
        sincronizados++;
      } catch (e) {
        debugPrint('Error sincronizando visita: $e');
      }
    }

    await _db.eliminarVisitasSincronizadas();
    await sincronizarDesertoresPendientes();
    return sincronizados;
  }

  Future<int> sincronizarDesertoresPendientes() async {
    if (!await tieneConexion()) return 0;

    List<Map<String, dynamic>> pendientes;
    try {
      pendientes = await _db.obtenerDesertoresPendientes();
    } catch (e) {
      debugPrint('⚠️ [SYNC] desertores locales omitidos: $e');
      return 0;
    }
    var sincronizados = 0;

    for (final reg in pendientes) {
      try {
        await _supabase.from('clientes_desertores').upsert({
          'id': reg['id'],
          'cliente_id': reg['cliente_id'],
          'asesor_id': reg['asesor_id'],
          'agencia_id': reg['agencia_id'],
          'motivo': reg['motivo'],
          'institucion_migro': reg['institucion_migro'],
          'probabilidad_retorno': reg['probabilidad_retorno'],
          'observaciones': reg['observaciones'],
          'pendiente_sync': false,
        });

        await _supabase.from('cartera_diaria').update({
          'tipo_gestion': 'DESERTOR',
          'estado_visita': 'visitado',
        }).eq('cliente_id', reg['cliente_id']);

        await _db.marcarDesertorSincronizado(reg['id'] as String);
        sincronizados++;
      } catch (e) {
        debugPrint('Error sincronizando desertor: $e');
      }
    }

    return sincronizados;
  }

  void iniciarMonitor({required VoidCallback onReconexion}) {
    _connectivity.onConnectivityChanged.listen((results) async {
      if (!results.contains(ConnectivityResult.none)) {
        final count = await sincronizarPendientes();
        if (count > 0) onReconexion();
      }
    });
  }
}
