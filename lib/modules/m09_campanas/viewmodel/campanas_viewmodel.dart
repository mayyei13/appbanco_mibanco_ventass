import 'package:flutter/foundation.dart';
import '../repository/campanas_repository.dart';

class CampanasViewModel extends ChangeNotifier {
  CampanasViewModel({CampanasRepository? repository})
      : _repository = repository ?? CampanasRepositoryImpl();

  final CampanasRepository _repository;

  List<Map<String, dynamic>> _campanas = [];
  bool _isLoading = false;

  List<Map<String, dynamic>> get campanas => _campanas;
  bool get isLoading => _isLoading;

  Future<void> cargarCampanas() async {
    _isLoading = true;
    notifyListeners();

    try {
      _campanas = await _repository.obtenerCampanasVigentes();
    } catch (_) {
      _campanas = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
