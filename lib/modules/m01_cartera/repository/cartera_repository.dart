import '../../../model/cliente_cartera_model.dart';

/// Contrato de acceso a datos de Cartera Diaria (offline-first).
abstract class CarteraRepository {
  Future<List<ClienteCartera>> obtenerCarteraDelDia(String oficialId);
  Future<void> registrarVisita({
    required String idCliente,
    required String estado,
    String? observacion,
    double? latitud,
    double? longitud,
  });
}

/// Implementación Supabase — delega al ViewModel existente por ahora.
class CarteraRepositoryImpl implements CarteraRepository {
  @override
  Future<List<ClienteCartera>> obtenerCarteraDelDia(String oficialId) async {
    throw UnimplementedError('Conectar con MiCarteraViewModel / Supabase');
  }

  @override
  Future<void> registrarVisita({
    required String idCliente,
    required String estado,
    String? observacion,
    double? latitud,
    double? longitud,
  }) async {
    throw UnimplementedError('Persistir visita en Supabase');
  }
}
