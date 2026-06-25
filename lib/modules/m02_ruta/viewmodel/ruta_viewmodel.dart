import 'package:flutter/foundation.dart';
import '../repository/ruta_repository.dart';

class RutaViewModel extends ChangeNotifier {
  RutaViewModel({RutaRepository? repository})
      : _repository = repository ?? RutaRepositoryImpl();

  final RutaRepository _repository;

  bool _isLoading = false;
  bool _rutaOptimizada = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get rutaOptimizada => _rutaOptimizada;
  String? get errorMessage => _errorMessage;

  Future<void> optimizarRuta({
    required double latOrigen,
    required double lngOrigen,
    required List<String> clienteIds,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.optimizarRuta(
        latOrigen: latOrigen,
        lngOrigen: lngOrigen,
        clienteIds: clienteIds,
      );
      _rutaOptimizada = true;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
