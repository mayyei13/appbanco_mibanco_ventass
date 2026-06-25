import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/utils/asesor_helper.dart';
import '../../../data/database_helper.dart';
import '../../m07_simulador/repository/simulador_repository.dart';

class SolicitudViewModel extends ChangeNotifier {
  SolicitudViewModel({SimuladorRepository? simuladorRepository})
      : _simuladorRepository = simuladorRepository ?? SimuladorRepositoryImpl();

  final _supabase = Supabase.instance.client;
  final _db = DatabaseHelper.instance;
  final SimuladorRepository _simuladorRepository;

  int _pasoActual = 0;
  bool _isLoading = false;
  bool _precargaCompleta = false;
  String? _errorMessage;
  String? _borradorId;

  int get pasoActual => _pasoActual;
  bool get isLoading => _isLoading;
  bool get precargaCompleta => _precargaCompleta;
  String? get errorMessage => _errorMessage;
  bool get esPrimerPaso => _pasoActual == 0;
  bool get esUltimoPaso => _pasoActual == 3;
  String? get borradorId => _borradorId;

  // Paso 1
  String _clienteId = '';
  String _nombres = '';
  String _apellidos = '';
  String _documentoDni = '';
  String _telefono = '';
  String _direccionSolicitante = '';
  DateTime? _fechaNacimiento;

  String get nombres => _nombres;
  String get apellidos => _apellidos;
  String get documentoDni => _documentoDni;
  String get telefono => _telefono;
  String get direccionSolicitante => _direccionSolicitante;
  DateTime? get fechaNacimiento => _fechaNacimiento;

  // Paso 2
  String _tipoNegocio = '';
  String _nombreNegocio = '';
  String _direccionNegocio = '';
  int _antiguedadMeses = 6;
  double _ingresosMensuales = 0.0;
  double _gastosMensuales = 0.0;
  String _destinoCredito = '';

  String get tipoNegocio => _tipoNegocio;
  String get nombreNegocio => _nombreNegocio;
  String get direccionNegocio => _direccionNegocio;
  int get antiguedadMeses => _antiguedadMeses;
  double get ingresosMensuales => _ingresosMensuales;
  double get gastosMensuales => _gastosMensuales;
  String get destinoCredito => _destinoCredito;

  // Paso 3
  double _montoSolicitado = 5000.0;
  int _plazoMeses = 12;
  double _teaReferencial = 45.0;
  String _tipoGarantia = 'sin_garantia';

  double get montoSolicitado => _montoSolicitado;
  int get plazoMeses => _plazoMeses;
  double get teaReferencial => _teaReferencial;
  String get tipoGarantia => _tipoGarantia;

  static const Map<String, String> tiposGarantia = {
    'sin_garantia': 'Sin garantía',
    'hipotecaria': 'Hipotecaria',
    'vehicular': 'Vehicular',
  };

  // Paso 4
  bool _declaracionVeracidad = false;
  final List<Offset?> _firmaPuntos = [];
  final List<String> _camposConError = [];

  bool get declaracionVeracidad => _declaracionVeracidad;
  List<Offset?> get firmaPuntos => _firmaPuntos;
  List<String> get camposConError => List.unmodifiable(_camposConError);

  void setNombres(String v) {
    _nombres = v;
    notifyListeners();
  }

  void setApellidos(String v) {
    _apellidos = v;
    notifyListeners();
  }

  void setDocumento(String v) {
    _documentoDni = v;
    notifyListeners();
  }

  void setTelefono(String v) {
    _telefono = v;
    notifyListeners();
  }

  void setDireccionSolicitante(String v) {
    _direccionSolicitante = v;
    notifyListeners();
  }

  void setFechaNacimiento(DateTime d) {
    _fechaNacimiento = d;
    notifyListeners();
  }

  void setTipoNegocio(String v) {
    _tipoNegocio = v;
    notifyListeners();
  }

  void setNombreNegocio(String v) {
    _nombreNegocio = v;
    notifyListeners();
  }

  void setDireccionNegocio(String v) {
    _direccionNegocio = v;
    notifyListeners();
  }

  void setAntiguedadMeses(int v) {
    _antiguedadMeses = v;
    notifyListeners();
  }

  void setIngresos(double v) {
    _ingresosMensuales = v;
    notifyListeners();
  }

  void setGastos(double v) {
    _gastosMensuales = v;
    notifyListeners();
  }

  void setDestinoCredito(String v) {
    _destinoCredito = v;
    notifyListeners();
  }

  void setMonto(double v) {
    _montoSolicitado = v;
    notifyListeners();
  }

  void setPlazo(int v) {
    _plazoMeses = v;
    notifyListeners();
  }

  void setTea(double v) {
    _teaReferencial = v;
    notifyListeners();
  }

  void setTipoGarantia(String v) {
    _tipoGarantia = v;
    notifyListeners();
  }

  void setDeclaracion(bool v) {
    _declaracionVeracidad = v;
    notifyListeners();
  }

  void iniciarTrazoFirma(DragStartDetails details) {
    notifyListeners();
  }

  void agregarPuntoFirma(Offset? punto) {
    _firmaPuntos.add(punto);
    notifyListeners();
  }

  Map<String, dynamic> get simulacionCalculada {
    final cronograma = _simuladorRepository.calcularCronograma(
      monto: _montoSolicitado,
      plazoMeses: _plazoMeses,
      tea: _teaReferencial,
    );
    final cuota = cronograma.isEmpty ? 0.0 : cronograma.first.cuota;
    final total = cuota * _plazoMeses;
    return {
      'cuota': cuota,
      'tea': _teaReferencial,
      'costo': total - _montoSolicitado,
      'total': total,
    };
  }

  bool validarPasoActual() {
    _camposConError.clear();
    switch (_pasoActual) {
      case 0:
        if (_nombres.trim().isEmpty) _camposConError.add('nombres');
        if (_apellidos.trim().isEmpty) _camposConError.add('apellidos');
        if (_documentoDni.trim().length != 8) _camposConError.add('dni');
        if (_telefono.trim().length != 9) _camposConError.add('telefono');
        if (_fechaNacimiento == null) _camposConError.add('fecha_nacimiento');
        break;
      case 1:
        if (_nombreNegocio.trim().isEmpty) _camposConError.add('nombre_negocio');
        if (_direccionNegocio.trim().isEmpty) {
          _camposConError.add('direccion_negocio');
        }
        if (_ingresosMensuales <= 0) _camposConError.add('ingresos');
        if (_gastosMensuales < 0) _camposConError.add('gastos');
        if (_destinoCredito.trim().isEmpty) _camposConError.add('destino');
        break;
      case 2:
        if (_montoSolicitado < 500) _camposConError.add('monto');
        if (_plazoMeses <= 0) _camposConError.add('plazo');
        if (_tipoGarantia.isEmpty) _camposConError.add('tipo_garantia');
        break;
      case 3:
        if (!_declaracionVeracidad) _camposConError.add('declaracion');
        if (_firmaPuntos.whereType<Offset>().length < 5) {
          _camposConError.add('firma');
        }
        break;
    }
    notifyListeners();
    return _camposConError.isEmpty;
  }

  bool intentarSiguientePaso() {
    if (!validarPasoActual()) return false;
    if (_pasoActual < 3) {
      _pasoActual++;
      notifyListeners();
    }
    return true;
  }

  void pasoAnterior() {
    if (_pasoActual > 0) {
      _pasoActual--;
      notifyListeners();
    }
  }

  /// Precarga solo datos del Paso 1 desde clientes / preevaluación.
  Future<void> precargarDesdeDni(String dni) async {
    _isLoading = true;
    _errorMessage = null;
    _documentoDni = dni;
    notifyListeners();

    try {
      final cliente = await _supabase
          .from('clientes')
          .select()
          .eq('numero_documento', dni)
          .maybeSingle();

      if (cliente != null) {
        _aplicarDatosPaso1DesdeCliente(cliente);
      }
    } catch (e) {
      _errorMessage = 'Error al precargar cliente: $e';
    } finally {
      _isLoading = false;
      _precargaCompleta = true;
      notifyListeners();
    }
  }

  void precargarDesdePreEvaluacion(Map<String, dynamic> datos) {
    _nombres = datos['nombres']?.toString() ?? '';
    _apellidos = datos['apellidos']?.toString() ?? '';
    _documentoDni =
        datos['documentoDni']?.toString() ?? datos['dni']?.toString() ?? '';
    _telefono = datos['telefono']?.toString() ?? '';
    _direccionSolicitante = datos['direccion']?.toString() ?? '';
    if (datos['fechaNacimiento'] is DateTime) {
      _fechaNacimiento = datos['fechaNacimiento'] as DateTime;
    } else if (datos['fechaNacimiento'] != null) {
      _fechaNacimiento = DateTime.tryParse(datos['fechaNacimiento'].toString());
    }
    _clienteId = datos['clienteId']?.toString() ?? '';
    _precargaCompleta = true;
    notifyListeners();
  }

  void precargarDesdeSimulador(Map<String, dynamic> datos) {
    _montoSolicitado =
        (datos['monto'] as num?)?.toDouble() ?? _montoSolicitado;
    _plazoMeses = (datos['plazoMeses'] as num?)?.toInt() ?? _plazoMeses;
    _teaReferencial = (datos['tea'] as num?)?.toDouble() ?? _teaReferencial;
    if (datos['dni'] != null) {
      _documentoDni = datos['dni'].toString();
    }
    _precargaCompleta = true;
    notifyListeners();
  }

  void precargarDesdePreaprobado(Map<String, dynamic> datos) {
    precargarDesdePreEvaluacion(datos);
    _montoSolicitado =
        (datos['montoMaximo'] as num?)?.toDouble() ?? _montoSolicitado;
    _plazoMeses =
        (datos['plazoMeses'] as num?)?.toInt() ?? _plazoMeses;
    _teaReferencial =
        (datos['tea'] as num?)?.toDouble() ?? _teaReferencial;
    _precargaCompleta = true;
    notifyListeners();
  }

  void recuperarBorradorCompleto(Map<String, dynamic> borrador) {
    _borradorId = borrador['id']?.toString();
    final datosRaw = borrador['datos_json'];
    final Map<String, dynamic> datos = datosRaw is String
        ? jsonDecode(datosRaw) as Map<String, dynamic>
        : Map<String, dynamic>.from(datosRaw as Map? ?? borrador);

    _pasoActual = (datos['pasoActual'] as num?)?.toInt() ?? 0;
    _clienteId = datos['clienteId']?.toString() ?? '';
    _nombres = datos['nombres']?.toString() ?? '';
    _apellidos = datos['apellidos']?.toString() ?? '';
    _documentoDni = datos['documentoDni']?.toString() ?? '';
    _telefono = datos['telefono']?.toString() ?? '';
    _direccionSolicitante = datos['direccionSolicitante']?.toString() ?? '';
    if (datos['fechaNacimiento'] != null) {
      _fechaNacimiento = DateTime.tryParse(datos['fechaNacimiento'].toString());
    }
    _tipoNegocio = datos['tipoNegocio']?.toString() ?? '';
    _nombreNegocio = datos['nombreNegocio']?.toString() ?? '';
    _direccionNegocio = datos['direccionNegocio']?.toString() ?? '';
    _antiguedadMeses = (datos['antiguedadMeses'] as num?)?.toInt() ?? 6;
    _ingresosMensuales =
        (datos['ingresosMensuales'] as num?)?.toDouble() ?? 0;
    _gastosMensuales = (datos['gastosMensuales'] as num?)?.toDouble() ?? 0;
    _destinoCredito = datos['destinoCredito']?.toString() ?? '';
    _montoSolicitado =
        (datos['montoSolicitado'] as num?)?.toDouble() ?? 5000;
    _plazoMeses = (datos['plazoMeses'] as num?)?.toInt() ?? 12;
    _teaReferencial =
        (datos['teaReferencial'] as num?)?.toDouble() ?? 45.0;
    _tipoGarantia = datos['tipoGarantia']?.toString() ?? 'sin_garantia';
    _declaracionVeracidad = datos['declaracionVeracidad'] == true;
    _precargaCompleta = true;
    notifyListeners();
  }

  Map<String, dynamic> toDatosJson() {
    return {
      'pasoActual': _pasoActual,
      'clienteId': _clienteId,
      'nombres': _nombres,
      'apellidos': _apellidos,
      'documentoDni': _documentoDni,
      'telefono': _telefono,
      'direccionSolicitante': _direccionSolicitante,
      'fechaNacimiento': _fechaNacimiento?.toIso8601String(),
      'tipoNegocio': _tipoNegocio,
      'nombreNegocio': _nombreNegocio,
      'direccionNegocio': _direccionNegocio,
      'antiguedadMeses': _antiguedadMeses,
      'ingresosMensuales': _ingresosMensuales,
      'gastosMensuales': _gastosMensuales,
      'destinoCredito': _destinoCredito,
      'montoSolicitado': _montoSolicitado,
      'plazoMeses': _plazoMeses,
      'teaReferencial': _teaReferencial,
      'tipoGarantia': _tipoGarantia,
      'declaracionVeracidad': _declaracionVeracidad,
    };
  }

  bool get tieneDatosEscritos {
    return _nombres.isNotEmpty ||
        _apellidos.isNotEmpty ||
        _documentoDni.isNotEmpty ||
        _nombreNegocio.isNotEmpty ||
        _montoSolicitado != 5000;
  }

  Future<bool> guardarBorradorLocal() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final asesorId = await AsesorHelper.resolverAsesorIdActual();
      if (asesorId == null) {
        _errorMessage = 'No se pudo identificar al asesor.';
        return false;
      }

      _borradorId ??=
          'borr_${DateTime.now().millisecondsSinceEpoch}';

      await _db.guardarBorradorSolicitud(
        id: _borradorId!,
        asesorId: asesorId,
        clienteNombre: '$_nombres $_apellidos'.trim(),
        pasoActual: _pasoActual,
        montoSolicitado: _montoSolicitado,
        datosJson: toDatosJson(),
      );
      return true;
    } catch (e) {
      _errorMessage = 'Error guardando borrador local: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, String>?> guardarSolicitudBorrador() async {
    if (!validarPasoActual()) return null;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final asesorId = await AsesorHelper.resolverAsesorIdActual();
      if (asesorId == null) {
        _errorMessage = 'No se pudo identificar al asesor.';
        return null;
      }

      await _upsertCliente();
      final sim = simulacionCalculada;
      final numExpediente =
          'EXP-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';

      final inserted = await _supabase.from('solicitudes_credito').insert({
        'numero_expediente': numExpediente,
        'asesor_id': asesorId,
        'cliente_id': _clienteId,
        'tipo_negocio': _tipoNegocio.isNotEmpty ? _tipoNegocio : _nombreNegocio,
        'nombre_negocio': _nombreNegocio,
        'antiguedad_negocio_meses': _antiguedadMeses,
        'ingresos_estimados': _ingresosMensuales,
        'gastos_mensuales': _gastosMensuales,
        'monto_solicitado': _montoSolicitado,
        'plazo_meses': _plazoMeses,
        'destino_credito': _destinoCredito,
        'tipo_garantia': _tipoGarantia,
        'cuota_estimada': sim['cuota'],
        'tea_referencial': sim['tea'],
        'estado': 'borrador',
        'firma_cliente_base64': _serializarFirma(),
        'pendiente_sync': false,
      }).select('id').single();

      final solicitudId = inserted['id'].toString();

      if (_borradorId != null) {
        try {
          await _db.eliminarBorrador(_borradorId!);
        } catch (_) {}
      }

      return {
        'id': solicitudId,
        'numero_expediente': numExpediente,
        'cliente_nombre': '$_nombres $_apellidos'.trim(),
      };
    } catch (e) {
      _errorMessage = 'Fallo al guardar solicitud: $e';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> enviarSolicitudDefinitiva() async {
    if (!validarPasoActual()) return null;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final asesorId = await AsesorHelper.resolverAsesorIdActual();
      if (asesorId == null) {
        _errorMessage = 'No se pudo identificar al asesor.';
        return null;
      }

      await _upsertCliente();
      final sim = simulacionCalculada;
      final numExpediente =
          'EXP-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';

      await _supabase.from('solicitudes_credito').insert({
        'numero_expediente': numExpediente,
        'asesor_id': asesorId,
        'cliente_id': _clienteId,
        'tipo_negocio': _tipoNegocio.isNotEmpty ? _tipoNegocio : _nombreNegocio,
        'nombre_negocio': _nombreNegocio,
        'antiguedad_negocio_meses': _antiguedadMeses,
        'ingresos_estimados': _ingresosMensuales,
        'gastos_mensuales': _gastosMensuales,
        'monto_solicitado': _montoSolicitado,
        'plazo_meses': _plazoMeses,
        'destino_credito': _destinoCredito,
        'tipo_garantia': _tipoGarantia,
        'cuota_estimada': sim['cuota'],
        'tea_referencial': sim['tea'],
        'estado': 'enviado',
        'firma_cliente_base64': _serializarFirma(),
        'pendiente_sync': false,
      });

      if (_borradorId != null) {
        await _db.eliminarBorrador(_borradorId!);
      }

      return numExpediente;
    } catch (e) {
      _errorMessage = 'Fallo al guardar solicitud: $e';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _upsertCliente() async {
    final existente = await _supabase
        .from('clientes')
        .select('id')
        .eq('numero_documento', _documentoDni)
        .maybeSingle();

    final payload = {
      'numero_documento': _documentoDni,
      'nombres': _nombres,
      'apellidos': _apellidos,
      'telefono': _telefono,
      'direccion': _direccionSolicitante.isNotEmpty
          ? _direccionSolicitante
          : _direccionNegocio,
      'fecha_nacimiento':
          _fechaNacimiento?.toIso8601String().substring(0, 10),
      'tipo_negocio': _tipoNegocio.isNotEmpty ? _tipoNegocio : _nombreNegocio,
      'nombre_negocio': _nombreNegocio,
      'antiguedad_negocio_meses': _antiguedadMeses,
      'ingresos_estimados': _ingresosMensuales,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (existente != null) {
      _clienteId = existente['id'].toString();
      await _supabase.from('clientes').update(payload).eq('id', _clienteId);
    } else {
      final nuevo = await _supabase
          .from('clientes')
          .insert({...payload, 'es_prospecto': true})
          .select('id')
          .single();
      _clienteId = nuevo['id'].toString();
    }
  }

  void _aplicarDatosPaso1DesdeCliente(Map<String, dynamic> cliente) {
    _clienteId = cliente['id']?.toString() ?? '';
    _nombres = cliente['nombres']?.toString() ?? '';
    _apellidos = cliente['apellidos']?.toString() ?? '';
    _telefono = cliente['telefono']?.toString() ?? '';
    _direccionSolicitante = cliente['direccion']?.toString() ?? '';
    if (cliente['fecha_nacimiento'] != null) {
      _fechaNacimiento =
          DateTime.tryParse(cliente['fecha_nacimiento'].toString());
    }
  }

  String _serializarFirma() {
    final puntos = _firmaPuntos
        .whereType<Offset>()
        .map((o) => {'x': o.dx, 'y': o.dy})
        .toList();
    return jsonEncode(puntos);
  }
}
