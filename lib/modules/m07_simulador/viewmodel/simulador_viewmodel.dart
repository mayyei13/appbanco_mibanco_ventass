import 'package:flutter/foundation.dart';
import '../repository/simulador_repository.dart';

class SimuladorViewModel extends ChangeNotifier {
  SimuladorViewModel({SimuladorRepository? repository})
      : _repository = repository ?? SimuladorRepositoryImpl();

  final SimuladorRepository _repository;

  double monto = 10000;
  int plazoMeses = 12;
  double tea = 32.5;

  List<CronogramaCuota> _cronograma = [];

  List<CronogramaCuota> get cronograma => _cronograma;
  double get cuotaMensual =>
      _cronograma.isNotEmpty ? _cronograma.first.cuota : 0;

  void simular() {
    _cronograma = _repository.calcularCronograma(
      monto: monto,
      plazoMeses: plazoMeses,
      tea: tea,
    );
    notifyListeners();
  }

  void actualizarMonto(double valor) {
    monto = valor;
    simular();
  }

  void actualizarPlazo(int valor) {
    plazoMeses = valor;
    simular();
  }

  void actualizarTea(double valor) {
    tea = valor;
    simular();
  }
}
