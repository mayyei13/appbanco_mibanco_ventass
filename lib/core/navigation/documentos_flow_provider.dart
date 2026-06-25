import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Solicitud activa en el módulo de documentos (captura o envío).
final documentosSolicitudIdProvider = StateProvider<String?>((ref) => null);

/// Nombre del cliente para mostrar en la pantalla de captura.
final documentosClienteNombreProvider = StateProvider<String?>((ref) => null);

/// Número de expediente asociado a la solicitud en captura.
final documentosExpedienteProvider = StateProvider<String?>((ref) => null);
