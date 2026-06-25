import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

abstract class FichaClienteRepository {
  Future<Map<String, dynamic>?> obtenerFichaCompleta(String clienteId);
  Future<Map<String, dynamic>> guardarOfertaPreaprobada(Map<String, dynamic> oferta);
  Future<void> actualizarUbicacion({
    required String clienteId,
    required double latitud,
    required double longitud,
  });
}

class FichaClienteRepositoryImpl implements FichaClienteRepository {
  final _supabase = Supabase.instance.client;

  @override
  Future<Map<String, dynamic>?> obtenerFichaCompleta(String clienteId) async {
    try {
      var clienteRes = await _supabase
          .from('clientes')
          .select('*')
          .eq('id', clienteId)
          .maybeSingle();

      if (clienteRes == null) {
        clienteRes = await _supabase
            .from('clientes')
            .select('*')
            .eq('numero_documento', clienteId)
            .maybeSingle();
      }

      if (clienteRes == null) return null;

      final ficha = Map<String, dynamic>.from(clienteRes);
      final idReal = ficha['id'].toString();

      final nombres = ficha['nombres']?.toString() ?? '';
      final apellidos = ficha['apellidos']?.toString() ?? '';
      ficha['nombre_completo'] = '$nombres $apellidos'.trim();
      ficha['documento'] = ficha['numero_documento'];

      try {
        final creditos = await _supabase
            .from('cr_creditos')
            .select('*')
            .eq('cliente_id', idReal);
        ficha['cr_creditos'] = creditos;

        final List<dynamic> listaCreditos = creditos;
        final cronogramas = <Map<String, dynamic>>[];

        for (final cred in listaCreditos) {
          final cod = cred['cod_cuenta_credito']?.toString();
          if (cod == null) continue;
          final cuotas = await _obtenerCuotasCronograma(cod);
          cronogramas.addAll(cuotas);
        }
        ficha['cronograma_pagos'] = cronogramas;
        ficha['cr_cronograma_pagos'] = cronogramas;
      } catch (e) {
        debugPrint('Error cr_creditos: $e');
        ficha['cr_creditos'] = [];
        ficha['cronograma_pagos'] = [];
        ficha['cr_cronograma_pagos'] = [];
      }

      try {
        final pre = await _supabase
            .from('creditos_preaprobados')
            .select('*')
            .eq('cliente_id', idReal)
            .eq('vigente', true);
        ficha['creditos_preaprobados'] = pre;
      } catch (e) {
        ficha['creditos_preaprobados'] = [];
      }

      try {
        final buro = await _supabase
            .from('consultas_buro')
            .select('*')
            .eq('cliente_id', idReal)
            .order('created_at', ascending: false)
            .limit(1);
        ficha['consultas_buro'] = buro;
      } catch (e) {
        ficha['consultas_buro'] = [];
      }

      return ficha;
    } catch (e) {
      debugPrint('Error general en ficha: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _obtenerCuotasCronograma(String codCuenta) async {
    for (final tabla in ['cronograma_pagos', 'cr_cronograma_pagos']) {
      try {
        final cuotas = await _supabase
            .from(tabla)
            .select('*')
            .eq('cod_cuenta_credito', codCuenta)
            .order('nro_cuota');
        return (cuotas as List<dynamic>).cast<Map<String, dynamic>>();
      } catch (_) {}
    }
    return [];
  }

  @override
  Future<void> actualizarUbicacion({
    required String clienteId,
    required double latitud,
    required double longitud,
  }) async {
    await _supabase.from('clientes').update({
      'lat': latitud,
      'lng': longitud,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', clienteId);
  }

  @override
  Future<Map<String, dynamic>> guardarOfertaPreaprobada(
      Map<String, dynamic> oferta) async {
    return await _supabase
        .from('creditos_preaprobados')
        .insert(oferta)
        .select()
        .single();
  }
}
