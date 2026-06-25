import 'package:flutter_riverpod/flutter_riverpod.dart';

final solicitudDniSeleccionadoProvider = StateProvider<String?>((ref) => null);

/// Datos del Paso 1 provenientes de preevaluación o ficha cliente.
final solicitudPrecargaPaso1Provider =
    StateProvider<Map<String, dynamic>?>((ref) => null);

/// Datos del Paso 3 provenientes del simulador.
final solicitudPrecargaSimuladorProvider =
    StateProvider<Map<String, dynamic>?>((ref) => null);

/// Borrador recuperado desde SQLite local.
final solicitudBorradorProvider =
    StateProvider<Map<String, dynamic>?>((ref) => null);

/// Cliente seleccionado desde Ruta u otro módulo para abrir Ficha Cliente.
final fichaClienteIdProvider = StateProvider<String?>((ref) => null);
