import 'package:flutter/foundation.dart';
import '../../../data/database_helper.dart';
import '../../../core/utils/asesor_helper.dart';
import '../repository/mis_solicitudes_repository.dart';

class IndicadoresSolicitudes {
  const IndicadoresSolicitudes({
    required this.totalEnviadas,
    required this.totalAprobadas,
    required this.totalDesembolsadas,
    required this.montoMes,
  });

  final int totalEnviadas;
  final int totalAprobadas;
  final int totalDesembolsadas;
  final double montoMes;
}

class SemanaSolicitudes {
  const SemanaSolicitudes({
    required this.etiqueta,
    required this.inicio,
    required this.solicitudes,
    required this.contadores,
  });

  final String etiqueta;
  final DateTime inicio;
  final List<Map<String, dynamic>> solicitudes;
  final Map<String, int> contadores;
}

class MisSolicitudesViewModel extends ChangeNotifier {
  MisSolicitudesViewModel({MisSolicitudesRepository? repository})
      : _repository = repository ?? MisSolicitudesRepositoryImpl();

  final MisSolicitudesRepository _repository;

  int _tabIndex = 0;
  bool _isLoading = false;
  bool _enviando = false;
  final Map<EstadoSolicitud, List<Map<String, dynamic>>> _solicitudes = {};
  List<Map<String, dynamic>> _todas = [];
  IndicadoresSolicitudes _indicadores = const IndicadoresSolicitudes(
    totalEnviadas: 0,
    totalAprobadas: 0,
    totalDesembolsadas: 0,
    montoMes: 0,
  );

  static const List<String> tabLabels = [
    'Borradores',
    'Enviadas',
    'En Comité',
    'Aprobadas',
    'Rechazadas',
  ];

  static const List<EstadoSolicitud> tabEstados = [
    EstadoSolicitud.borrador,
    EstadoSolicitud.enviada,
    EstadoSolicitud.enComite,
    EstadoSolicitud.aprobada,
    EstadoSolicitud.rechazada,
  ];

  int get tabIndex => _tabIndex;
  bool get isLoading => _isLoading;
  bool get enviando => _enviando;
  IndicadoresSolicitudes get indicadores => _indicadores;

  List<Map<String, dynamic>> get solicitudesActuales =>
      _solicitudes[tabEstados[_tabIndex]] ?? [];

  List<SemanaSolicitudes> get semanasAgrupadas {
    final lista = solicitudesActuales;
    final map = <String, List<Map<String, dynamic>>>{};

    for (final s in lista) {
      final created = DateTime.tryParse(s['created_at']?.toString() ?? '') ??
          DateTime.now();
      final inicioSemana =
          created.subtract(Duration(days: created.weekday - 1));
      final key =
          '${inicioSemana.year}-${inicioSemana.month}-${inicioSemana.day}';
      map.putIfAbsent(key, () => []).add(s);
    }

    return map.entries.map((e) {
      final parts = e.key.split('-');
      final inicio = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      final contadores = <String, int>{};
      for (final s in e.value) {
        final est = s['estado']?.toString() ?? 'desconocido';
        contadores[est] = (contadores[est] ?? 0) + 1;
      }
      return SemanaSolicitudes(
        etiqueta: 'Semana del ${inicio.day}/${inicio.month}/${inicio.year}',
        inicio: inicio,
        solicitudes: e.value,
        contadores: contadores,
      );
    }).toList()
      ..sort((a, b) => b.inicio.compareTo(a.inicio));
  }

  void cambiarTab(int index) {
    _tabIndex = index;
    notifyListeners();
  }

  Future<void> cargarSolicitudes(String authUserId) async {
    _isLoading = true;
    notifyListeners();

    try {
      for (final estado in tabEstados) {
        _solicitudes[estado] =
            await _repository.obtenerPorEstado(authUserId, estado);
      }

      final asesorId = await AsesorHelper.resolverAsesorId(authUserId);
      if (asesorId != null) {
        final locales = await DatabaseHelper.instance.obtenerBorradores(asesorId);
        final mapeados = locales.map((b) {
          return {
            'id': b['id'],
            'cliente': b['cliente_nombre'],
            'monto': b['monto_solicitado'],
            'estado': 'borrador_local',
            'created_at': DateTime.fromMillisecondsSinceEpoch(
              (b['updated_at'] as num?)?.toInt() ?? 0,
            ).toIso8601String(),
            'es_local': true,
            'datos_json': b['datos_json'],
          };
        }).toList();
        _solicitudes[EstadoSolicitud.borrador] = [
          ...mapeados,
          ...(_solicitudes[EstadoSolicitud.borrador] ?? []),
        ];
      }

      _todas = await _repository.obtenerTodas(authUserId);
      _calcularIndicadores();
    } catch (_) {
      for (final estado in tabEstados) {
        _solicitudes[estado] = [];
      }
      _todas = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _calcularIndicadores() {
    final ahora = DateTime.now();
    var enviadas = 0;
    var aprobadas = 0;
    var desembolsadas = 0;
    var montoMes = 0.0;

    for (final s in _todas) {
      final estado = s['estado']?.toString() ?? '';
      if (estado == 'enviado' ||
          estado == 'recibido_comite' ||
          estado == 'en_evaluacion' ||
          estado == 'aprobado' ||
          estado == 'condicionado' ||
          estado == 'desembolsado' ||
          estado == 'rechazado') {
        enviadas++;
      }
      if (estado == 'aprobado' ||
          estado == 'condicionado' ||
          estado == 'desembolsado') {
        aprobadas++;
      }
      if (estado == 'desembolsado') desembolsadas++;

      final created = DateTime.tryParse(s['created_at']?.toString() ?? '');
      if (created != null &&
          created.year == ahora.year &&
          created.month == ahora.month) {
        montoMes += (s['monto_solicitado'] as num?)?.toDouble() ?? 0;
      }
    }

    _indicadores = IndicadoresSolicitudes(
      totalEnviadas: enviadas,
      totalAprobadas: aprobadas,
      totalDesembolsadas: desembolsadas,
      montoMes: montoMes,
    );
  }

  Future<String?> enviarAlComite(String solicitudId) async {
    _enviando = true;
    notifyListeners();

    try {
      return await _repository.enviarAlComite(solicitudId);
    } catch (_) {
      return null;
    } finally {
      _enviando = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> obtenerDetalle(String id) =>
      _repository.obtenerDetalle(id);

  Future<void> agregarNota({
    required String solicitudId,
    required String authUserId,
    required String contenido,
  }) async {
    await _repository.agregarNotaInterna(
      solicitudId: solicitudId,
      authUserId: authUserId,
      contenido: contenido,
    );
  }

  Future<List<Map<String, dynamic>>> obtenerNotas(String solicitudId) =>
      _repository.obtenerNotas(solicitudId);
}
