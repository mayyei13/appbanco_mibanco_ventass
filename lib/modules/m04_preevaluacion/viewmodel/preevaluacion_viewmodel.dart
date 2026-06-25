import 'package:flutter/foundation.dart';
import '../repository/preevaluacion_repository.dart';

class PreevaluacionViewModel extends ChangeNotifier {
  PreevaluacionViewModel({PreevaluacionRepository? repository})
      : _repository = repository ?? PreevaluacionRepositoryImpl();

  final PreevaluacionRepository _repository;

  String dni = '';
  String nombres = '';
  String apellidos = '';
  DateTime? fechaNacimiento;
  String tipoNegocio = '';
  int antiguedadMeses = 6;
  double ingresosEstimados = 0;
  double montoSolicitado = 500;
  String destinoCredito = '';

  bool _isLoading = false;
  ResultadoPreevaluacion? _resultado;
  String _motivoResultado = '';
  int? _scoreConfianzaPrevio;

  bool get isLoading => _isLoading;
  ResultadoPreevaluacion? get resultado => _resultado;
  String get motivoResultado => _motivoResultado;
  int? get scoreConfianzaPrevio => _scoreConfianzaPrevio;
  bool get esApto => _resultado == ResultadoPreevaluacion.apto;
  bool get esRevisar => _resultado == ResultadoPreevaluacion.revisar;
  bool get esRechazado => _resultado == ResultadoPreevaluacion.noProcede;

  Future<void> preEvaluar() async {
    _isLoading = true;
    _resultado = null;
    _motivoResultado = '';
    _scoreConfianzaPrevio = null;
    notifyListeners();

    try {
      final respuesta = await _repository.evaluarProspecto(
        dni: dni.trim(),
        nombres: nombres.trim(),
        apellidos: apellidos.trim(),
        fechaNacimiento: fechaNacimiento,
        tipoNegocio: tipoNegocio.trim(),
        antiguedadMeses: antiguedadMeses,
        ingresosEstimados: ingresosEstimados,
        montoSolicitado: montoSolicitado,
        destinoCredito: destinoCredito.trim(),
      );

      _resultado = respuesta.resultado;
      _motivoResultado = respuesta.motivo;
      _scoreConfianzaPrevio = respuesta.scoreConfianzaPrevio;

      if (_resultado == ResultadoPreevaluacion.apto) {
        final clienteId = await _repository.marcarComoProspecto(
          dni: dni.trim(),
          nombres: nombres.trim(),
          apellidos: apellidos.trim(),
          fechaNacimiento: fechaNacimiento,
          tipoNegocio: tipoNegocio.trim(),
          antiguedadMeses: antiguedadMeses,
          ingresosEstimados: ingresosEstimados,
        );
        await _repository.crearCreditoPreaprobado(
          clienteId: clienteId,
          montoSolicitado: montoSolicitado,
        );
      }
    } catch (e) {
      _resultado = ResultadoPreevaluacion.noProcede;
      _motivoResultado = 'Error al procesar la pre-evaluación: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void actualizarMontoSolicitado(double valor) {
    montoSolicitado = valor;
    notifyListeners();
  }

  void setFechaNacimiento(DateTime fecha) {
    fechaNacimiento = fecha;
    notifyListeners();
  }

  void limpiarResultado() {
    _resultado = null;
    _motivoResultado = '';
    _scoreConfianzaPrevio = null;
    notifyListeners();
  }
}
