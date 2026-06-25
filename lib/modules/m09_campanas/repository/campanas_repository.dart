/// Contrato de datos para campañas financieras vigentes.
abstract class CampanasRepository {
  Future<List<Map<String, dynamic>>> obtenerCampanasVigentes();
}

class CampanasRepositoryImpl implements CampanasRepository {
  @override
  Future<List<Map<String, dynamic>>> obtenerCampanasVigentes() async {
    // Datos de demostración hasta conectar Supabase
    return [
      {
        'id': '1',
        'nombre': 'Campaña Escolar',
        'tasa': 28.5,
        'montoMax': 30000,
        'plazoMax': 24,
        'beneficios': 'Tasa preferencial para gastos educativos',
      },
      {
        'id': '2',
        'nombre': 'Campaña Navideña',
        'tasa': 30.0,
        'montoMax': 50000,
        'plazoMax': 36,
        'beneficios': 'Capital de trabajo temporada alta',
      },
    ];
  }
}
