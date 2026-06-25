import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/database_helper.dart';
import '../model/cliente_cartera_model.dart';
import '../services/visita_sync_service.dart';

class MiCarteraViewModel extends ChangeNotifier {
  final _supabase = Supabase.instance.client;
  final _syncService = VisitaSyncService();
  final _db = DatabaseHelper.instance;

  List<ClienteCartera> _clientesMaster = [];
  List<ClienteCartera> _clientesFiltrados = [];

  String _filtroActivo = 'Todos';
  String _busquedaQuery = '';
  Timer? _debounce;
  bool _isLoading = false;
  String _ultimaSincronizacion = 'Sin sincronizar';
  String? _oficialIdActual;
  String? _asesorIdInterno;

  String _nombreAsesor = 'Cargando...';
  String get nombreAsesor => _nombreAsesor;

  List<ClienteCartera> get clientes => _clientesFiltrados;
  String get filtroActivo => _filtroActivo;
  bool get isLoading => _isLoading;
  String get ultimaActualizacion => _ultimaSincronizacion;

  int get totalClientes => _clientesMaster.length;

  int get visitadosCount =>
      _clientesMaster.where((c) => c.estaVisitado).length;

  int get pendientesCount =>
      _clientesMaster.where((c) => !c.estaVisitado).length;

  double get progresoAvance =>
      totalClientes > 0 ? (visitadosCount / totalClientes) : 0.0;

  MiCarteraViewModel() {
    _syncService.iniciarMonitor(onReconexion: () async {
      if (_oficialIdActual != null) {
        await cargarCarteraDesdeServidor(_oficialIdActual!);
      }
    });
  }

  static const _selectCarteraBasica = '''
    id,
    asesor_id,
    cliente_id,
    agencia_id,
    fecha_asignacion,
    tipo_gestion,
    prioridad,
    score_prioridad,
    monto_credito,
    estado_visita,
    resultado_visita,
    observacion_visita,
    timestamp_visita,
    lat_visita,
    lng_visita,
    orden_manual,
    pendiente_sync,
    clientes (
      id,
      cod_cliente,
      numero_documento,
      tipo_documento,
      nombres,
      apellidos,
      direccion,
      telefono,
      tipo_negocio,
      nombre_negocio,
      calificacion_sbs,
      lat,
      lng,
      antiguedad_negocio_meses
    )
  ''';

  static const _selectCarteraCompleta = '''
    id,
    asesor_id,
    cliente_id,
    agencia_id,
    fecha_asignacion,
    tipo_gestion,
    prioridad,
    score_prioridad,
    monto_credito,
    estado_visita,
    resultado_visita,
    observacion_visita,
    timestamp_visita,
    lat_visita,
    lng_visita,
    orden_manual,
    pendiente_sync,
    clientes (
      id,
      cod_cliente,
      numero_documento,
      tipo_documento,
      nombres,
      apellidos,
      direccion,
      telefono,
      tipo_negocio,
      nombre_negocio,
      calificacion_sbs,
      lat,
      lng,
      antiguedad_negocio_meses,
      cr_creditos (
        id,
        cod_cuenta_credito,
        monto_desembolsado,
        saldo_capital,
        cuotas_total,
        cuotas_pagadas,
        dias_mora,
        tea,
        estado,
        fecha_desembolso
      ),
      creditos_preaprobados (
        id,
        monto_maximo,
        plazo_sugerido_meses,
        tea_referencial,
        score_confianza,
        vigente,
        fecha_vencimiento
      )
    )
  ''';

  String? _errorCarga;
  String get errorCarga => _errorCarga ?? '';

  Future<String> _resolverFechaAsignacion(String asesorId, String authUserId) async {
    final hoyStr = DateTime.now().toIso8601String().substring(0, 10);

    for (final id in {asesorId, authUserId}) {
      if (id.isEmpty) continue;
      final hoy = await _supabase
          .from('cartera_diaria')
          .select('id')
          .eq('asesor_id', id)
          .eq('fecha_asignacion', hoyStr);
      if ((hoy as List).isNotEmpty) return hoyStr;
    }

    for (final id in {asesorId, authUserId}) {
      if (id.isEmpty) continue;
      final reciente = await _supabase
          .from('cartera_diaria')
          .select('fecha_asignacion')
          .eq('asesor_id', id)
          .order('fecha_asignacion', ascending: false)
          .limit(1)
          .maybeSingle();
      if (reciente != null) {
        final fecha = reciente['fecha_asignacion']?.toString() ?? hoyStr;
        return fecha.length >= 10 ? fecha.substring(0, 10) : hoyStr;
      }
    }

    return hoyStr;
  }

  Future<List<dynamic>> _consultarCartera(
    String asesorId,
    String fecha,
    String select,
  ) async {
    final response = await _supabase
        .from('cartera_diaria')
        .select(select)
        .eq('asesor_id', asesorId)
        .eq('fecha_asignacion', fecha);
    return response as List<dynamic>;
  }

  Future<List<dynamic>> _cargarFilasCartera(
    String asesorIdInterno,
    String authUserId,
    String fecha,
  ) async {
    for (final select in [_selectCarteraCompleta, _selectCarteraBasica]) {
      for (final id in {asesorIdInterno, authUserId}) {
        if (id.isEmpty) continue;
        try {
          final rows = await _consultarCartera(id, fecha, select);
          if (rows.isNotEmpty) return rows;
        } catch (e) {
          debugPrint('⚠️ [CARTERA] consulta fallida ($id): $e');
        }
      }
    }
    return [];
  }

  Future<void> cargarCarteraDesdeServidor(String oficialId) async {
    _isLoading = true;
    _oficialIdActual = oficialId;
    _nombreAsesor = 'Cargando...';
    _errorCarga = null;
    notifyListeners();

    try {
      try {
        await _syncService.sincronizarPendientes();
      } catch (e) {
        debugPrint('⚠️ [CARTERA] sync local omitido: $e');
      }
      List<dynamic> listaDatos = [];

      final asesorData = await _supabase
          .from('asesores')
          .select('id, nombres, apellidos')
          .eq('user_id', oficialId)
          .maybeSingle();

      if (asesorData != null) {
        _nombreAsesor =
            '${asesorData['nombres'] ?? ''} ${asesorData['apellidos'] ?? ''}'
                .trim();
        _asesorIdInterno = asesorData['id']?.toString();
        notifyListeners();

        final fecha = await _resolverFechaAsignacion(
          _asesorIdInterno!,
          oficialId,
        );
        listaDatos = await _cargarFilasCartera(
          _asesorIdInterno!,
          oficialId,
          fecha,
        );

        if (listaDatos.isNotEmpty) {
          try {
            await _db.guardarCarteraLocal(
              listaDatos.cast<Map<String, dynamic>>(),
            );
          } catch (e) {
            debugPrint('⚠️ [CARTERA] cache local omitida: $e');
          }
        } else {
          _errorCarga =
              'No hay clientes asignados para la fecha $fecha. Verifique cartera_diaria.asesor_id y fecha_asignacion.';
        }
      } else {
        _nombreAsesor = 'Asesor no registrado';
        _errorCarga =
            'No se encontró un registro en asesores vinculado a su usuario.';
      }

      if (listaDatos.isEmpty && _asesorIdInterno != null) {
        try {
          await _cargarCarteraOffline(silent: true);
        } catch (e) {
          debugPrint('⚠️ [CARTERA] offline omitido: $e');
        }
        if (_clientesMaster.isEmpty && _errorCarga == null) {
          _errorCarga = 'Sin clientes en cartera para este asesor.';
        }
      } else if (listaDatos.isNotEmpty) {
        _clientesMaster =
            listaDatos.map((json) => ClienteCartera.fromJson(json)).toList();
      }

      final ahora = DateTime.now();
      _ultimaSincronizacion =
          '${ahora.day.toString().padLeft(2, '0')}/${ahora.month.toString().padLeft(2, '0')} '
          '${ahora.hour.toString().padLeft(2, '0')}:${ahora.minute.toString().padLeft(2, '0')}';

      _ordenarCarteraBase();
    } catch (e) {
      debugPrint('❌ [ERROR CARTERA]: $e');
      _errorCarga = 'Error al cargar cartera: $e';
      try {
        await _cargarCarteraOffline();
      } catch (offlineError) {
        debugPrint('⚠️ [CARTERA] fallback offline falló: $offlineError');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _cargarCarteraOffline({bool silent = false}) async {
    if (_asesorIdInterno == null) return;
    try {
      final local = await _db.obtenerCarteraLocal(_asesorIdInterno!);
      _clientesMaster =
          local.map((json) => ClienteCartera.fromJson(json)).toList();
      _ultimaSincronizacion = 'Modo offline';
      _ordenarCarteraBase();
    } catch (e) {
      debugPrint('Error cargando cartera offline: $e');
      _nombreAsesor = 'Sin conexión';
    }
  }

  void _ordenarCarteraBase() {
    _clientesMaster.sort((a, b) {
      if (a.estaVisitado && !b.estaVisitado) return 1;
      if (!a.estaVisitado && b.estaVisitado) return -1;
      return b.scorePrioridad.compareTo(a.scorePrioridad);
    });
    _aplicarFiltrosYBusqueda();
  }

  void cambiarFiltro(String nuevoFiltro) {
    _filtroActivo = nuevoFiltro;
    _aplicarFiltrosYBusqueda();
  }

  void actualizarBusqueda(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _busquedaQuery = query.trim();
      _aplicarFiltrosYBusqueda();
    });
  }

  void _aplicarFiltrosYBusqueda() {
    var resultado = List<ClienteCartera>.from(_clientesMaster);

    if (_busquedaQuery.isNotEmpty) {
      resultado = resultado.where((c) {
        final nomMatch =
            c.nombre.toLowerCase().contains(_busquedaQuery.toLowerCase());
        final docMatch = c.documento.contains(_busquedaQuery);
        return nomMatch || docMatch;
      }).toList();
    }

    if (_filtroActivo != 'Todos') {
      switch (_filtroActivo) {
        case 'Renovaciones':
          resultado = resultado
              .where((c) => c.tipoGestion.toUpperCase() == 'RENOVACION')
              .toList();
          break;
        case 'Nuevas':
          resultado = resultado
              .where((c) =>
                  c.tipoGestion.toUpperCase() == 'NUEVA_SOLICITUD')
              .toList();
          break;
        case 'En mora':
          resultado = resultado
              .where((c) =>
                  c.tipoGestion.toUpperCase() == 'RECUPERACION_MORA')
              .toList();
          break;
        case 'Visitados':
          resultado =
              resultado.where((c) => c.estaVisitado).toList();
          break;
      }
    }

    _clientesFiltrados = resultado;
    notifyListeners();
  }

  void reordenarElementosManual(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _clientesFiltrados.removeAt(oldIndex);
    _clientesFiltrados.insert(newIndex, item);

    final masterIndexOld = _clientesMaster.indexWhere((c) => c.id == item.id);
    if (masterIndexOld != -1) {
      _clientesMaster.removeAt(masterIndexOld);
      final insertAt = newIndex.clamp(0, _clientesMaster.length);
      _clientesMaster.insert(insertAt, item);
    }
    notifyListeners();
  }

  Future<Position?> _obtenerUbicacionActual() async {
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> registrarResultadoVisita({
    required String idCliente,
    required String resultado,
    required String observacion,
  }) async {
    final index = _clientesMaster.indexWhere((c) => c.id == idCliente);
    if (index == -1) return false;

    final posicion = await _obtenerUbicacionActual();
    final timestamp = DateTime.now().toUtc().toIso8601String();

    final estadoMap = {
      'Visitado': 'visitado',
      'No encontrado': 'no_encontrado',
      'Reagendar': 'reagendado',
      'Reprogramado': 'reagendado',
      'Negocio cerrado': 'negocio_cerrado',
    };
    final estadoVisita = estadoMap[resultado] ?? 'visitado';

    final payload = {
      'estado_visita': estadoVisita,
      'resultado_visita': resultado,
      'observacion_visita': observacion.isEmpty ? null : observacion,
      'timestamp_visita': timestamp,
      'lat_visita': posicion?.latitude,
      'lng_visita': posicion?.longitude,
      'pendiente_sync': false,
    };

    final backup = _clientesMaster[index];
    _clientesMaster[index].estadoVisita = estadoVisita;
    _clientesMaster[index].resultadoVisita = resultado;
    _clientesMaster[index].observacionVisita = observacion;
    _ordenarCarteraBase();

    try {
      final online = await _syncService.tieneConexion();
      if (!online) {
        await _syncService.guardarPendiente({
          'cartera_id': idCliente,
          ...payload,
        });
        await _db.actualizarVisitaLocal(
          carteraId: idCliente,
          payload: payload,
        );
        return true;
      }

      await _supabase
          .from('cartera_diaria')
          .update(payload)
          .eq('id', idCliente);

      return true;
    } catch (e) {
      _clientesMaster[index].estadoVisita = backup.estadoVisita;
      _clientesMaster[index].resultadoVisita = backup.resultadoVisita;
      _clientesMaster[index].observacionVisita = backup.observacionVisita;
      _ordenarCarteraBase();
      return false;
    }
  }

  Future<bool> rehacerVisita(String idCliente) async {
    final index = _clientesMaster.indexWhere((c) => c.id == idCliente);
    if (index == -1) return false;

    final payload = {
      'estado_visita': 'pendiente',
      'resultado_visita': null,
      'observacion_visita': null,
      'timestamp_visita': null,
      'lat_visita': null,
      'lng_visita': null,
      'pendiente_sync': false,
    };

    final backup = _clientesMaster[index];
    _clientesMaster[index].estadoVisita = 'pendiente';
    _clientesMaster[index].resultadoVisita = null;
    _clientesMaster[index].observacionVisita = '';
    _ordenarCarteraBase();

    try {
      final online = await _syncService.tieneConexion();
      if (!online) {
        await _syncService.guardarPendiente({
          'cartera_id': idCliente,
          ...payload,
        });
        return true;
      }

      await _supabase.from('cartera_diaria').update(payload).eq('id', idCliente);

      if (_oficialIdActual != null) {
        await cargarCarteraDesdeServidor(_oficialIdActual!);
      }
      return true;
    } catch (e) {
      _clientesMaster[index].estadoVisita = backup.estadoVisita;
      _clientesMaster[index].resultadoVisita = backup.resultadoVisita;
      _clientesMaster[index].observacionVisita = backup.observacionVisita;
      _ordenarCarteraBase();
      return false;
    }
  }

  Future<bool> actualizarUbicacionNegocio({
    required String clienteId,
    required double latitud,
    required double longitud,
  }) async {
    try {
      final online = await _syncService.tieneConexion();
      if (!online) {
        return false;
      }

      await _supabase.from('clientes').update({
        'lat': latitud,
        'lng': longitud,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', clienteId);

      for (final c in _clientesMaster) {
        if (c.clienteId == clienteId) {
          // Reflejar coordenadas en memoria para refresco inmediato de la UI
          break;
        }
      }

      if (_oficialIdActual != null) {
        await cargarCarteraDesdeServidor(_oficialIdActual!);
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> refrescarCartera(String oficialId) async {
    await cargarCarteraDesdeServidor(oficialId);
  }
}
