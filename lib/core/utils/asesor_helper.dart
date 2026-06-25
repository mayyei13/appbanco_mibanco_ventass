import 'package:supabase_flutter/supabase_flutter.dart';

/// Resuelve el UUID interno de la tabla `asesores` a partir del auth user id.
class AsesorHelper {
  AsesorHelper._();

  static final _supabase = Supabase.instance.client;

  static Future<String?> resolverAsesorId(String authUserId) async {
    if (authUserId.isEmpty) return null;
    try {
      final data = await _supabase
          .from('asesores')
          .select('id')
          .eq('user_id', authUserId)
          .maybeSingle();
      return data?['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  static Future<String?> resolverAsesorIdActual() async {
    final uid = _supabase.auth.currentUser?.id;
    if (uid == null) return null;
    return resolverAsesorId(uid);
  }
}
