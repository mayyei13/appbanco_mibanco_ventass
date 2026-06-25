import 'package:flutter/foundation.dart';
import '../repository/ficha_cliente_repository.dart';

class FichaClienteViewModel extends ChangeNotifier {
  FichaClienteViewModel({FichaClienteRepository? repository})
      : _repository = repository ?? FichaClienteRepositoryImpl();

  final FichaClienteRepository _repository;

  bool _isLoading = false;
  bool _isCalculandoOferta = false;
  Map<String, dynamic>? _ficha;

  double _porcentajePuntual = 100.0;
  double _diasPromedioMora = 0.0;
  double _montoTotalPagado = 0.0;
  int _cuotasPagadas = 0;
  int _cuotasTotales = 0;
  List<Map<String, dynamic>> _mesesGrafico = [];
  bool _sinPagosRegistrados = true;

  bool get isLoading => _isLoading;
  bool get isCalculandoOferta => _isCalculandoOferta;
  Map<String, dynamic>? get ficha => _ficha;
  bool get sinPagosRegistrados => _sinPagosRegistrados;
  double get porcentajePuntual => _porcentajePuntual;
  double get diasPromedioMora => _diasPromedioMora;
  double get montoTotalPagado => _montoTotalPagado;
  int get cuotasPagadas => _cuotasPagadas;
  int get cuotasTotales => _cuotasTotales;
  List<Map<String, dynamic>> get mesesGrafico => _mesesGrafico;

  Future<void> cargarFicha(String clienteId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _repository
          .obtenerFichaCompleta(clienteId)
          .timeout(const Duration(seconds: 8), onTimeout: () => null);

      _ficha = res;
      if (res != null) {
        _calcularMetricasYGrafico(res);
      } else {
        _asignarValoresPorDefecto();
      }
    } catch (e) {
      debugPrint('Error cargando ficha: $e');
      _ficha = null;
      _asignarValoresPorDefecto();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _calcularMetricasYGrafico(Map<String, dynamic> data) {
    try {
      final creditos =
          (data['cr_creditos'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

      _cuotasPagadas = 0;
      _cuotasTotales = 0;
      _diasPromedioMora = 0;
      _montoTotalPagado = 0;

      for (final c in creditos) {
        _cuotasPagadas += (c['cuotas_pagadas'] as num?)?.toInt() ?? 0;
        _cuotasTotales += (c['cuotas_total'] as num?)?.toInt() ?? 0;
        final dias = (c['dias_mora'] as num?)?.toInt() ?? 0;
        if (dias > _diasPromedioMora) _diasPromedioMora = dias.toDouble();
      }

      if (creditos.isNotEmpty) {
        final sumaDias = creditos.fold<double>(
          0,
          (s, c) => s + ((c['dias_mora'] as num?)?.toDouble() ?? 0),
        );
        _diasPromedioMora = sumaDias / creditos.length;
      }

      final cronograma = (data['cronograma_pagos'] as List<dynamic>? ??
              data['cr_cronograma_pagos'] as List<dynamic>? ??
              [])
          .cast<Map<String, dynamic>>();

      _sinPagosRegistrados = cronograma.isEmpty;

      final comportamiento = cronograma.map((cuota) {
        final estado = cuota['estado_cuota']?.toString().toLowerCase();
        if (estado == 'pagada') return 1;
        if (estado == 'vencida') return 0;
        return 0;
      }).toList();

      final conCuota = comportamiento.where((m) => m != 0).toList();
      if (conCuota.isEmpty && cronograma.isNotEmpty) {
        final pagadas =
            cronograma.where((c) => c['estado_cuota'] == 'pagada').length;
        final conEstado = cronograma
            .where((c) =>
                c['estado_cuota'] == 'pagada' || c['estado_cuota'] == 'vencida')
            .length;
        _porcentajePuntual =
            conEstado > 0 ? (pagadas / conEstado * 100) : 100.0;
      } else {
        final puntuales = conCuota.where((m) => m == 1).toList();
        _porcentajePuntual = conCuota.isEmpty
            ? 100.0
            : (puntuales.length / conCuota.length * 100);
      }
      _porcentajePuntual = double.parse(_porcentajePuntual.toStringAsFixed(1));

      for (final cuota in cronograma) {
        if (cuota['estado_cuota'] == 'pagada') {
          _montoTotalPagado +=
              (cuota['monto_cuota'] as num?)?.toDouble() ?? 0;
        }
      }

      final mesesAbrev = [
        'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
        'Jul', 'Ago', 'Set', 'Oct', 'Nov', 'Dic',
      ];
      _mesesGrafico = List.generate(12, (index) {
        String estadoMes = 'P';
        if (index < cronograma.length) {
          final est =
              cronograma[index]['estado_cuota']?.toString().toLowerCase();
          estadoMes = est == 'pagada' ? 'P' : 'M';
        }
        return {
          'mes': mesesAbrev[index],
          'estado': estadoMes,
          'value': estadoMes == 'P' ? 85.0 : 45.0,
        };
      });

      if (cronograma.isEmpty) {
        _mesesGrafico = [];
      }
    } catch (e) {
      debugPrint('Error métricas ficha: $e');
      _asignarValoresPorDefecto();
    }
  }

  void _asignarValoresPorDefecto() {
    _porcentajePuntual = 100.0;
    _diasPromedioMora = 0.0;
    _montoTotalPagado = 0.0;
    _cuotasPagadas = 0;
    _cuotasTotales = 0;
    _sinPagosRegistrados = true;
    _mesesGrafico = [];
  }

  Future<bool> actualizarUbicacion({
    required String clienteId,
    required double latitud,
    required double longitud,
  }) async {
    try {
      await _repository.actualizarUbicacion(
        clienteId: clienteId,
        latitud: latitud,
        longitud: longitud,
      );
      if (_ficha != null) {
        _ficha!['lat'] = latitud;
        _ficha!['lng'] = longitud;
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error actualizando ubicación: $e');
      return false;
    }
  }

  Future<void> generarNuevaSolicitudScoring(String clienteId) async {
    if (_ficha == null) return;
    _isCalculandoOferta = true;
    notifyListeners();

    try {
      final sbs =
          (_ficha!['calificacion_sbs'] ?? 'normal').toString().toLowerCase();

      double montoCalculado;
      int scoreConfianza;
      int plazoSugerido;

      if (sbs == 'normal' || sbs.isEmpty) {
        montoCalculado = 7500.0;
        scoreConfianza = 95;
        plazoSugerido = 18;
      } else if (sbs == 'cpp') {
        montoCalculado = 3500.0;
        scoreConfianza = 70;
        plazoSugerido = 12;
      } else {
        montoCalculado = 1500.0;
        scoreConfianza = 45;
        plazoSugerido = 6;
      }

      final hoy = DateTime.now();
      final vencimiento =
          '${hoy.year + 1}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';

      final insertado = await _repository.guardarOfertaPreaprobada({
        'cliente_id': clienteId,
        'monto_maximo': montoCalculado,
        'plazo_sugerido_meses': plazoSugerido,
        'tea_referencial': 28.5,
        'score_confianza': scoreConfianza,
        'fecha_vencimiento': vencimiento,
        'vigente': true,
      });

      final ofertas =
          List.from(_ficha!['creditos_preaprobados'] as List<dynamic>? ?? []);
      ofertas.add(insertado);
      _ficha!['creditos_preaprobados'] = ofertas;
    } catch (e) {
      debugPrint('Error scoring: $e');
    } finally {
      _isCalculandoOferta = false;
      notifyListeners();
    }
  }

  void limpiar() {
    _ficha = null;
    _mesesGrafico = [];
    notifyListeners();
  }
}
