class ClienteCartera {
  final String id;
  final String clienteId;
  final String nombre;
  final String documento;
  final String tipoGestion;
  final String prioridad;
  final double montoCredito;
  final int scorePrioridad;
  String estadoVisita;
  String? resultadoVisita;
  String observacionVisita;

  final String direccion;
  final String telefono;
  final String tipoNegocio;
  final String nombreNegocio;
  final String calificacionSbs;
  final int antiguedadNegocioMeses;
  final double latNegocio;
  final double lngNegocio;

  final double saldoCapital;
  final double deudaTotal;
  final List<Map<String, dynamic>> creditos;
  final List<Map<String, dynamic>> ofertasPreaprobadas;

  ClienteCartera({
    required this.id,
    required this.clienteId,
    required this.nombre,
    required this.documento,
    required this.tipoGestion,
    this.prioridad = 'normal',
    required this.montoCredito,
    required this.scorePrioridad,
    this.estadoVisita = 'pendiente',
    this.resultadoVisita,
    this.observacionVisita = '',
    this.direccion = 'Sin dirección',
    this.telefono = 'Sin teléfono',
    this.tipoNegocio = 'No especificado',
    this.nombreNegocio = '',
    this.calificacionSbs = 'Normal',
    this.antiguedadNegocioMeses = 0,
    this.latNegocio = 0,
    this.lngNegocio = 0,
    this.saldoCapital = 0,
    this.deudaTotal = 0,
    this.creditos = const [],
    this.ofertasPreaprobadas = const [],
  });

  bool get estaVisitado {
    final e = estadoVisita.toLowerCase();
    return e != 'pendiente';
  }

  String get documentoCensurado {
    if (documento.length >= 4) {
      return '***${documento.substring(documento.length - 4)}';
    }
    return '***';
  }

  String get nivelPrioridad {
    switch (prioridad.toLowerCase()) {
      case 'alta':
        return 'ALTA';
      case 'media':
        return 'MEDIA';
      default:
        if (scorePrioridad >= 70) return 'ALTA';
        if (scorePrioridad >= 30) return 'MEDIA';
        return 'NORMAL';
    }
  }

  static String _nombreCompleto(Map<String, dynamic> clienteData) {
    final nombres = clienteData['nombres']?.toString() ?? '';
    final apellidos = clienteData['apellidos']?.toString() ?? '';
    final completo = '$nombres $apellidos'.trim();
    if (completo.isNotEmpty) return completo;
    return clienteData['nombre_completo']?.toString() ?? 'Sin nombre';
  }

  static String _documento(Map<String, dynamic> clienteData) {
    return clienteData['numero_documento']?.toString() ??
        clienteData['documento']?.toString() ??
        'Sin DNI';
  }

  static double _resolverMonto(Map<String, dynamic> clienteData, Map<String, dynamic> json) {
    if (json['monto_credito'] != null) {
      return (json['monto_credito'] as num).toDouble();
    }

    final creditos = (clienteData['cr_creditos'] as List<dynamic>? ??
            clienteData['creditos'] as List<dynamic>? ??
            [])
        .cast<Map<String, dynamic>>();

    final vigentes = creditos
        .where((c) => c['estado']?.toString().toLowerCase() == 'vigente')
        .toList();
    if (vigentes.isNotEmpty) {
      return (vigentes.first['monto_desembolsado'] ?? 0).toDouble();
    }

    final preaprobados =
        (clienteData['creditos_preaprobados'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
    final ofertasVigentes =
        preaprobados.where((p) => p['vigente'] == true).toList();
    if (ofertasVigentes.isNotEmpty) {
      ofertasVigentes.sort((a, b) =>
          (b['score_confianza'] ?? 0).compareTo(a['score_confianza'] ?? 0));
      return (ofertasVigentes.first['monto_maximo'] ?? 0).toDouble();
    }
    return 0;
  }

  factory ClienteCartera.fromJson(Map<String, dynamic> json) {
    final clienteData =
        (json['clientes'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    final creditos = (clienteData['cr_creditos'] as List<dynamic>? ??
            clienteData['creditos'] as List<dynamic>? ??
            [])
        .cast<Map<String, dynamic>>();
    final ofertas = (clienteData['creditos_preaprobados'] as List<dynamic>? ??
            [])
        .cast<Map<String, dynamic>>();

    final vigentes = creditos
        .where((c) => c['estado']?.toString().toLowerCase() == 'vigente')
        .toList();
    final saldo = vigentes.isEmpty
        ? 0.0
        : (vigentes.first['saldo_capital'] ?? 0).toDouble();

    final rawEstado =
        json['estado_visita']?.toString().toLowerCase() ?? 'pendiente';

    return ClienteCartera(
      id: json['id']?.toString() ?? '',
      clienteId: json['cliente_id']?.toString() ??
          clienteData['id']?.toString() ??
          '',
      nombre: _nombreCompleto(clienteData),
      documento: _documento(clienteData),
      direccion: clienteData['direccion']?.toString() ?? 'Sin dirección',
      telefono: clienteData['telefono']?.toString() ?? 'Sin teléfono',
      tipoNegocio: clienteData['tipo_negocio']?.toString() ?? 'No especificado',
      nombreNegocio: clienteData['nombre_negocio']?.toString() ?? '',
      calificacionSbs:
          clienteData['calificacion_sbs']?.toString() ?? 'Normal',
      antiguedadNegocioMeses:
          (clienteData['antiguedad_negocio_meses'] as num?)?.toInt() ?? 0,
      latNegocio: (clienteData['lat'] ?? clienteData['lat_negocio'] ?? 0)
          .toDouble(),
      lngNegocio: (clienteData['lng'] ?? clienteData['lng_negocio'] ?? 0)
          .toDouble(),
      tipoGestion: json['tipo_gestion']?.toString() ?? 'SEGUIMIENTO',
      prioridad: json['prioridad']?.toString() ?? 'normal',
      montoCredito: _resolverMonto(clienteData, json),
      scorePrioridad: (json['score_prioridad'] as num?)?.toInt() ?? 0,
      estadoVisita: rawEstado,
      resultadoVisita: json['resultado_visita']?.toString(),
      observacionVisita: json['observacion_visita']?.toString() ?? '',
      saldoCapital: saldo,
      deudaTotal: saldo,
      creditos: creditos,
      ofertasPreaprobadas: ofertas,
    );
  }
}
