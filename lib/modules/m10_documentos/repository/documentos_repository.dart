/// Tipos de documento del expediente digital.
enum TipoDocumento {
  dniAnverso(
    'dni_anverso',
    'DNI Anverso',
    obligatorio: true,
  ),
  dniReverso(
    'dni_reverso',
    'DNI Reverso',
    obligatorio: true,
  ),
  fotoNegocio(
    'foto_negocio',
    'Foto del Negocio',
    obligatorio: true,
  ),
  fotoAsesorCliente(
    'foto_asesor_cliente',
    'Foto Asesor con Cliente',
    obligatorio: true,
  ),
  ruc(
    'ruc',
    'RUC',
    obligatorio: false,
  ),
  reciboServicios(
    'recibo_servicios',
    'Recibo de Servicios',
    obligatorio: false,
  ),
  contratoArriendo(
    'contrato_arriendo',
    'Contrato de Arriendo',
    obligatorio: false,
  );

  const TipoDocumento(this.codigo, this.etiqueta, {required this.obligatorio});

  final String codigo;
  final String etiqueta;
  final bool obligatorio;

  static TipoDocumento? fromCodigo(String codigo) {
    for (final t in TipoDocumento.values) {
      if (t.codigo == codigo) return t;
    }
    return null;
  }
}

/// Estado visual de cada documento en el checklist.
enum EstadoDocumento {
  listo,
  pendiente,
  obligatorio,
}

abstract class DocumentosRepository {
  Future<List<Map<String, dynamic>>> obtenerSolicitudesPendientesDocumentos(
    String authUserId,
  );

  Future<List<Map<String, dynamic>>> obtenerDocumentosDeSolicitud(
    String solicitudId,
  );

  Future<String> subirDocumento({
    required TipoDocumento tipo,
    required List<int> bytes,
    required String solicitudId,
  });

  Future<void> eliminarDocumento({
    required String solicitudId,
    required TipoDocumento tipo,
  });

  Future<List<int>> comprimirImagen(List<int> bytesOriginales);

  Future<void> enviarSolicitudAlComite(String solicitudId);
}
