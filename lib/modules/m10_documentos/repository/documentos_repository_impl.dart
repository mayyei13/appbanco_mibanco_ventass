import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/utils/asesor_helper.dart';
import 'documentos_repository.dart';

class DocumentosRepositoryImpl implements DocumentosRepository {
  DocumentosRepositoryImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const int maxBytes = 800 * 1024;
  static const String bucket = 'documentos-expediente';
  static const String tablaDocumentos = 'solicitudes_documentos';

  @override
  Future<List<Map<String, dynamic>>> obtenerSolicitudesPendientesDocumentos(
    String authUserId,
  ) async {
    final asesorId = await AsesorHelper.resolverAsesorId(authUserId);
    if (asesorId == null) return [];

    final response = await _supabase
        .from('solicitudes_credito')
        .select('''
          id,
          numero_expediente,
          monto_solicitado,
          estado,
          created_at,
          clientes (nombres, apellidos, numero_documento),
          solicitudes_documentos (id, tipo_documento)
        ''')
        .eq('asesor_id', asesorId)
        .eq('estado', 'borrador')
        .order('created_at', ascending: false);

    return (response as List).cast<Map<String, dynamic>>();
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerDocumentosDeSolicitud(
    String solicitudId,
  ) async {
    final response = await _supabase
        .from(tablaDocumentos)
        .select('id, tipo_documento, storage_url, tamanio_kb')
        .eq('solicitud_id', solicitudId);
    return (response as List).cast<Map<String, dynamic>>();
  }

  @override
  Future<String> subirDocumento({
    required TipoDocumento tipo,
    required List<int> bytes,
    required String solicitudId,
  }) async {
    final comprimidos = await comprimirImagen(bytes);
    final path = '$solicitudId/${tipo.codigo}.jpg';

    await _supabase.storage.from(bucket).uploadBinary(
          path,
          Uint8List.fromList(comprimidos),
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );

    final url = _supabase.storage.from(bucket).getPublicUrl(path);
    final tamanioKb = (comprimidos.length / 1024).round();

    final existente = await _supabase
        .from(tablaDocumentos)
        .select('id')
        .eq('solicitud_id', solicitudId)
        .eq('tipo_documento', tipo.codigo)
        .maybeSingle();

    final nombreArchivo = '${tipo.codigo}.jpg';
    if (existente != null) {
      await _supabase.from(tablaDocumentos).update({
        'storage_url': url,
        'tamanio_kb': tamanioKb,
        'nombre_archivo': nombreArchivo,
      }).eq('id', existente['id']);
    } else {
      await _insertarDocumentoFlexible({
        'solicitud_id': solicitudId,
        'tipo_documento': tipo.codigo,
        'nombre_archivo': nombreArchivo,
        'storage_url': url,
        'tamanio_kb': tamanioKb,
      });
    }

    return url;
  }

  @override
  Future<void> eliminarDocumento({
    required String solicitudId,
    required TipoDocumento tipo,
  }) async {
    final path = '$solicitudId/${tipo.codigo}.jpg';
    try {
      await _supabase.storage.from(bucket).remove([path]);
    } catch (e) {
      debugPrint('⚠️ [DOCS] no se pudo borrar storage: $e');
    }

    await _supabase
        .from(tablaDocumentos)
        .delete()
        .eq('solicitud_id', solicitudId)
        .eq('tipo_documento', tipo.codigo);
  }

  @override
  Future<List<int>> comprimirImagen(List<int> bytesOriginales) async {
    if (bytesOriginales.length <= maxBytes) return bytesOriginales;

    var quality = 85;
    var result = Uint8List.fromList(bytesOriginales);

    while (result.length > maxBytes && quality >= 25) {
      result = await FlutterImageCompress.compressWithList(
        result,
        quality: quality,
        minWidth: 1280,
        minHeight: 1280,
      );
      quality -= 10;
    }

    if (result.length > maxBytes) {
      result = await FlutterImageCompress.compressWithList(
        result,
        quality: 20,
        minWidth: 800,
        minHeight: 800,
      );
    }

    return result;
  }

  // ✅ CORREGIDO: Se quitó por completo el bloque que insertaba en 'notificaciones'
  @override
  Future<void> enviarSolicitudAlComite(String solicitudId) async {
    try {
      await _supabase.from('solicitudes_credito').update({
        'estado': 'enviado',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', solicitudId);
      
      debugPrint('🚀 Solicitud $solicitudId actualizada a estado "enviado" con éxito.');
    } catch (e) {
      throw Exception('Error al enviar la solicitud al comité: $e');
    }
  }

  Future<void> _insertarDocumentoFlexible(Map<String, dynamic> payload) async {
    const tablas = ['solicitudes_documento', 'solicitudes_documentos'];
    PostgrestException? ultimoError;

    for (final tabla in tablas) {
      try {
        await _supabase.from(tabla).insert(payload);
        return;
      } on PostgrestException catch (e) {
        ultimoError = e;
        if (e.message.toLowerCase().contains('nombre_archivo') ||
            e.message.toLowerCase().contains('column')) {
          final fallback = Map<String, dynamic>.from(payload)
            ..remove('nombre_archivo');
          try {
            await _supabase.from(tabla).insert(fallback);
            return;
          } on PostgrestException catch (e2) {
            ultimoError = e2;
          }
        }
      }
    }

    if (ultimoError != null) throw ultimoError;
  }
}