/// Contrato de datos para geolocalización y rutas.
abstract class RutaRepository {
  Future<void> actualizarUbicacionNegocio({
    required String clienteId,
    required double latitud,
    required double longitud,
    required String direccionAproximada,
  });

  Future<List<Map<String, dynamic>>> optimizarRuta({
    required double latOrigen,
    required double lngOrigen,
    required List<String> clienteIds,
  });
}

class RutaRepositoryImpl implements RutaRepository {
  @override
  Future<void> actualizarUbicacionNegocio({
    required String clienteId,
    required double latitud,
    required double longitud,
    required String direccionAproximada,
  }) async {
    throw UnimplementedError('Actualizar coordenadas en Supabase');
  }

  @override
  Future<List<Map<String, dynamic>>> optimizarRuta({
    required double latOrigen,
    required double lngOrigen,
    required List<String> clienteIds,
  }) async {
    throw UnimplementedError('Algoritmo de optimización de ruta');
  }
}
