import 'package:supabase_flutter/supabase_flutter.dart';

enum ResultadoPreevaluacion { apto, revisar, noProcede }

class RespuestaPreevaluacion {
  final ResultadoPreevaluacion resultado;
  final String motivo;
  final int? scoreConfianzaPrevio;

  RespuestaPreevaluacion({
    required this.resultado,
    required this.motivo,
    this.scoreConfianzaPrevio,
  });
}

abstract class PreevaluacionRepository {
  Future<RespuestaPreevaluacion> evaluarProspecto({
    required String dni,
    required String nombres,
    required String apellidos,
    required DateTime? fechaNacimiento,
    required String tipoNegocio,
    required int antiguedadMeses,
    required double ingresosEstimados,
    required double montoSolicitado,
    required String destinoCredito,
  });

  Future<String> marcarComoProspecto({
    required String dni,
    required String nombres,
    required String apellidos,
    required DateTime? fechaNacimiento,
    required String tipoNegocio,
    required int antiguedadMeses,
    required double ingresosEstimados,
  });

  Future<void> crearCreditoPreaprobado({
    required String clienteId,
    required double montoSolicitado,
  });
}

class PreevaluacionRepositoryImpl implements PreevaluacionRepository {
  final _supabase = Supabase.instance.client;

  int? _calcularEdad(DateTime? fecha) {
    if (fecha == null) return null;
    final hoy = DateTime.now();
    var edad = hoy.year - fecha.year;
    if (hoy.month < fecha.month ||
        (hoy.month == fecha.month && hoy.day < fecha.day)) {
      edad--;
    }
    return edad;
  }

  @override
  Future<RespuestaPreevaluacion> evaluarProspecto({
    required String dni,
    required String nombres,
    required String apellidos,
    required DateTime? fechaNacimiento,
    required String tipoNegocio,
    required int antiguedadMeses,
    required double ingresosEstimados,
    required double montoSolicitado,
    required String destinoCredito,
  }) async {
    if (dni.length != 8) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.noProcede,
        motivo: 'El DNI debe tener exactamente 8 dígitos.',
      );
    }

    final edad = _calcularEdad(fechaNacimiento);
    if (edad == null || edad < 18 || edad > 75) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.noProcede,
        motivo: 'La edad debe estar entre 18 y 75 años.',
      );
    }

    if (antiguedadMeses < 6) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.noProcede,
        motivo: 'Antigüedad del negocio menor al mínimo de 6 meses.',
      );
    }

    if (ingresosEstimados <= 0) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.noProcede,
        motivo: 'Los ingresos estimados deben ser mayores a S/ 0.',
      );
    }

    if (destinoCredito.trim().isEmpty) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.noProcede,
        motivo: 'Debe indicar el destino del crédito.',
      );
    }

    final scorePrevio = await _buscarScorePrevio(dni);

    try {
      final response = await _supabase
          .from('clientes')
          .select('calificacion_sbs, nombres, apellidos')
          .eq('numero_documento', dni)
          .maybeSingle();

      if (response != null) {
        final sbs =
            (response['calificacion_sbs'] as String? ?? 'normal').toLowerCase();
        if (sbs == 'normal') {
          return RespuestaPreevaluacion(
            resultado: ResultadoPreevaluacion.apto,
            motivo:
                'APTO: Cliente con calificación SBS Normal. Procede solicitud.',
            scoreConfianzaPrevio: scorePrevio,
          );
        } else if (sbs == 'cpp') {
          return RespuestaPreevaluacion(
            resultado: ResultadoPreevaluacion.revisar,
            motivo: 'REVISAR: Cliente con calificación SBS CPP.',
            scoreConfianzaPrevio: scorePrevio,
          );
        } else {
          return RespuestaPreevaluacion(
            resultado: ResultadoPreevaluacion.noProcede,
            motivo: 'NO PROCEDE: Calificación SBS crítica ($sbs).',
            scoreConfianzaPrevio: scorePrevio,
          );
        }
      }
    } catch (_) {}

    const tasaMensual = 0.0318;
    final factor = mathPow(1 + tasaMensual, 12);
    final cuotaEstimada = montoSolicitado * (tasaMensual * factor) / (factor - 1);
    final impactoIngreso = cuotaEstimada / ingresosEstimados;
    final ratioEndeudamiento = montoSolicitado / ingresosEstimados;

    if (impactoIngreso > 0.50 || ratioEndeudamiento > 5.0) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.noProcede,
        motivo:
            'NO PROCEDE: Capacidad de pago insuficiente (${(impactoIngreso * 100).toStringAsFixed(0)}% del ingreso).',
        scoreConfianzaPrevio: scorePrevio,
      );
    } else if (impactoIngreso > 0.35 || ratioEndeudamiento > 3.5) {
      return RespuestaPreevaluacion(
        resultado: ResultadoPreevaluacion.revisar,
        motivo:
            'REVISAR: Endeudamiento moderado (${(impactoIngreso * 100).toStringAsFixed(0)}% del ingreso).',
        scoreConfianzaPrevio: scorePrevio,
      );
    }

    return RespuestaPreevaluacion(
      resultado: ResultadoPreevaluacion.apto,
      motivo:
          'APTO: Capacidad financiera óptima. Cuota estimada: ${(impactoIngreso * 100).toStringAsFixed(0)}% del ingreso.',
      scoreConfianzaPrevio: scorePrevio,
    );
  }

  Future<int?> _buscarScorePrevio(String dni) async {
    try {
      final cliente = await _supabase
          .from('clientes')
          .select('id')
          .eq('numero_documento', dni)
          .maybeSingle();
      if (cliente == null) return null;

      final pre = await _supabase
          .from('creditos_preaprobados')
          .select('score_confianza')
          .eq('cliente_id', cliente['id'])
          .eq('vigente', true)
          .maybeSingle();
      return (pre?['score_confianza'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  double mathPow(double base, int exp) {
    var result = 1.0;
    for (var i = 0; i < exp; i++) {
      result *= base;
    }
    return result;
  }

  @override
  Future<String> marcarComoProspecto({
    required String dni,
    required String nombres,
    required String apellidos,
    required DateTime? fechaNacimiento,
    required String tipoNegocio,
    required int antiguedadMeses,
    required double ingresosEstimados,
  }) async {
    final existente = await _supabase
        .from('clientes')
        .select('id')
        .eq('numero_documento', dni)
        .maybeSingle();

    if (existente != null) {
      await _supabase.from('clientes').update({
        'es_prospecto': true,
        'nombres': nombres,
        'apellidos': apellidos,
        'fecha_nacimiento': fechaNacimiento?.toIso8601String().substring(0, 10),
        'tipo_negocio': tipoNegocio,
        'antiguedad_negocio_meses': antiguedadMeses,
        'ingresos_estimados': ingresosEstimados,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', existente['id']);
      return existente['id'].toString();
    }

    final nuevo = await _supabase
        .from('clientes')
        .insert({
          'numero_documento': dni,
          'nombres': nombres,
          'apellidos': apellidos,
          'fecha_nacimiento': fechaNacimiento?.toIso8601String().substring(0, 10),
          'tipo_negocio': tipoNegocio,
          'antiguedad_negocio_meses': antiguedadMeses,
          'ingresos_estimados': ingresosEstimados,
          'es_prospecto': true,
        })
        .select('id')
        .single();
    return nuevo['id'].toString();
  }

  @override
  Future<void> crearCreditoPreaprobado({
    required String clienteId,
    required double montoSolicitado,
  }) async {
    final asesor = await _supabase.auth.currentUser;
    if (asesor == null) return;

    final asesorData = await _supabase
        .from('asesores')
        .select('id')
        .eq('user_id', asesor.id)
        .maybeSingle();
    if (asesorData == null) return;

    const tasaMensual = 0.0318;
    final factor = mathPow(1 + tasaMensual, 12);
    final cuotaEstimada =
        montoSolicitado * (tasaMensual * factor) / (factor - 1);
    final score = (100 - (cuotaEstimada / montoSolicitado * 10)).clamp(0, 100).toInt();

    final existentePre = await _supabase
        .from('creditos_preaprobados')
        .select('id')
        .eq('cliente_id', clienteId)
        .eq('vigente', true)
        .maybeSingle();

    if (existentePre != null) {
      await _supabase.from('creditos_preaprobados').update({
        'monto_maximo': montoSolicitado,
        'score_confianza': score,
        'fecha_calculo': DateTime.now().toIso8601String().substring(0, 10),
        'fecha_vencimiento': DateTime.now()
            .add(const Duration(days: 30))
            .toIso8601String()
            .substring(0, 10),
      }).eq('id', existentePre['id']);
    } else {
      await _supabase.from('creditos_preaprobados').insert({
        'cliente_id': clienteId,
        'asesor_id': asesorData['id'],
        'monto_maximo': montoSolicitado,
        'plazo_sugerido_meses': 12,
        'tea_referencial': 45.0,
        'score_confianza': score,
        'vigente': true,
        'fecha_calculo': DateTime.now().toIso8601String().substring(0, 10),
        'fecha_vencimiento': DateTime.now()
            .add(const Duration(days: 30))
            .toIso8601String()
            .substring(0, 10),
      });
    }
  }
}
