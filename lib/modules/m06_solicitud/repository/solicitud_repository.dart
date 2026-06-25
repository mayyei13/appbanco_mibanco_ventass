import 'dart:async';

/// CONTRATO / INTERFAZ DEL REPOSITORIO
/// Define las operaciones exactas que el ViewModel puede solicitar.
abstract class SolicitudRepository {
  /// Almacena un borrador en el almacenamiento persistente local del dispositivo.
  Future<void> guardarBorradorLocal(Map<String, dynamic> data);

  /// Transmite la solicitud finalizada al servidor remoto o API central.
  Future<String> enviarSolicitudFinal(Map<String, dynamic> data);
}

/// IMPLEMENTACIÓN REAL DEL REPOSITORIO
/// Aquí es donde se escribe la lógica de conexión de datos (Local y Supabase/API).
class SolicitudRepositoryImpl implements SolicitudRepository {
  
  @override
  Future<void> guardarBorradorLocal(Map<String, dynamic> data) async {
    try {
      // TODO: Aquí integrarás tu almacenamiento local físico (ej: Hive, SharedPreferences, Isar o SQLite)
      // Ejemplo conceptual de guardado:
      // final box = await Hive.openBox('borradores_box');
      // await box.put(data['dni_solicitante'], data);

      // Simulación de delay de escritura en disco
      await Future.delayed(const Duration(milliseconds: 600));
      
      print("💾 [Repository] Borrador respaldado localmente con éxito para el DNI: ${data['dni_solicitante']}");
    } catch (e) {
      print("❌ [Repository] Error al guardar el borrador local: $e");
      rethrow;
    }
  }

  @override
  Future<String> enviarSolicitudFinal(Map<String, dynamic> data) async {
    try {
      // TODO: Aquí realizarás la petición HTTP o la llamada SDK a tu Base de Datos remota (ej: Supabase, Firebase o REST API)
      // Ejemplo conceptual con Supabase:
      // final response = await Supabase.instance.client.from('solicitudes').insert(data).select().single();
      // return response['id_expediente'];

      // Simulación de tiempo de respuesta de la red en campo (1.2 segundos)
      await Future.delayed(const Duration(milliseconds: 1200));
      
      // Generación de un código de expediente correlativo único para control de Mibanco
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final idExpedienteFormateado = "EXP-${timestamp.substring(timestamp.length - 6)}";
      
      print("🚀 [Repository] Solicitud transmitida exitosamente. Expediente generado: $idExpedienteFormateado");
      return idExpedienteFormateado;
      
    } catch (e) {
      // COLA OFFLINE (Contingencia en campo): 
      // Si la petición falla por falta de internet, puedes capturar el error de red aquí,
      // meter la solicitud en una cola local de reintentos y lanzar una excepción controlada:
      
      // print("📡 [Repository] Error de red detectado. Activando cola de contingencia offline.");
      // final tokenContingencia = "OFFLINE-${DateTime.now().millisecondsSinceEpoch.substring(9)}";
      // throw Exception('OFFLINE_QUEUE_TRIGGERED:$tokenContingencia');
      
      print("❌ [Repository] Error crítico en la transmisión de la solicitud final: $e");
      rethrow;
    }
  }
}