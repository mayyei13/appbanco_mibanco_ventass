import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../repository/cliente_desertor_repository.dart';

class ClienteDesertorViewModel extends ChangeNotifier {
  ClienteDesertorViewModel({ClienteDesertorRepository? repository})
      : _repository = repository ?? ClienteDesertorRepositoryImpl();

  final ClienteDesertorRepository _repository;
  final _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool _isSaving = false;
  List<Map<String, dynamic>> _desertores = [];
  Map<String, dynamic>? _clienteSeleccionado;

  String? _motivoSeleccionado;
  String? _institucionMigrada;
  String? _probabilidadRetorno;
  String? _observaciones;

  final List<String> _motivosDisponibles = [
    'Tasa de interés alta',
    'Competencia ofreció más línea',
    'Mal servicio / Atención lenta',
    'Problemas familiares / Salud',
    'Cierre o cambio de giro del negocio',
    'Prefiere trabajar sin deudas',
    'Otro',
  ];

  final List<String> _probabilidadesDisponibles = ['Baja', 'Media', 'Alta'];

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  List<Map<String, dynamic>> get desertores => _desertores;
  Map<String, dynamic>? get clienteSeleccionado => _clienteSeleccionado;

  String? get motivoSeleccionado => _motivoSeleccionado;
  String? get institucionMigrada => _institucionMigrada;
  String? get probabilidadRetorno => _probabilidadRetorno;
  String? get observaciones => _observaciones;

  List<String> get motivosDisponibles => _motivosDisponibles;
  List<String> get probabilidadesDisponibles => _probabilidadesDisponibles;

  set institucionMigrada(String? value) {
    _institucionMigrada = value;
    notifyListeners();
  }

  set observaciones(String? value) {
    _observaciones = value;
    notifyListeners();
  }

  void seleccionarMotivo(String? motivo) {
    _motivoSeleccionado = motivo;
    notifyListeners();
  }

  void seleccionarProbabilidad(String probabilidad) {
    _probabilidadRetorno = probabilidad;
    notifyListeners();
  }

  void seleccionarCliente(Map<String, dynamic>? item) {
    _clienteSeleccionado = item;
    if (item == null) {
      _motivoSeleccionado = null;
      _institucionMigrada = null;
      _probabilidadRetorno = null;
      _observaciones = null;
    }
    notifyListeners();
  }

  /// Abre el formulario seleccionando automáticamente el primer desertor.
  void abrirFormularioInmediato() {
    if (_desertores.isNotEmpty && _clienteSeleccionado == null) {
      seleccionarCliente(_desertores.first);
    }
  }

  Future<void> cargarDesertores(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _desertores = await _repository.obtenerDesertores(userId);
    } catch (_) {
      _desertores = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  int _probabilidadANumero(String? prob) {
    switch (prob) {
      case 'Baja':
        return 25;
      case 'Media':
        return 50;
      case 'Alta':
        return 85;
      default:
        return 50;
    }
  }

  Future<bool> guardarRegistro() async {
    if (_motivoSeleccionado == null || _clienteSeleccionado == null) {
      return false;
    }

    _isSaving = true;
    notifyListeners();

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      final asesor = await _supabase
          .from('asesores')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      if (asesor == null) return false;

      final cliente = _clienteSeleccionado!['clientes'] as Map<String, dynamic>?;
      final clienteId = cliente?['id']?.toString() ??
          _clienteSeleccionado!['cliente_id']?.toString();
      if (clienteId == null) return false;

      final ok = await _repository.registrarDesertor(
        clienteId: clienteId,
        asesorId: asesor['id'].toString(),
        motivo: _motivoSeleccionado!,
        institucionMigro: _institucionMigrada,
        probabilidadRetorno: _probabilidadANumero(_probabilidadRetorno),
        observaciones: _observaciones,
      );

      if (ok) {
        _desertores.removeWhere((e) => e['id'] == _clienteSeleccionado!['id']);
        if (_desertores.isNotEmpty) {
          seleccionarCliente(_desertores.first);
        } else {
          seleccionarCliente(null);
        }
      }

      return ok;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
