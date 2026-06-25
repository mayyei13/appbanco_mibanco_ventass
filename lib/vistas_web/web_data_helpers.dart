import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../viewmodel/auth_oficial_viewmodel.dart';

String? currentAsesorId(BuildContext context) {
  final authVM = context.read<AuthOficialViewModel>();
  final asesorId = authVM.usuarioActual?.asesorId.trim();
  if (asesorId != null && asesorId.isNotEmpty) return asesorId;
  return Supabase.instance.client.auth.currentUser?.id;
}

String todayIsoDate() => DateTime.now().toIso8601String().substring(0, 10);

String fullNameFromRelation(Object? relation) {
  if (relation is Map) {
    final nombres = relation['nombres']?.toString() ?? '';
    final apellidos = relation['apellidos']?.toString() ?? '';
    final fullName = '$nombres $apellidos'.trim();
    if (fullName.isNotEmpty) return fullName;
    return relation['nombre_completo']?.toString() ?? '-';
  }
  return '-';
}

String documentFromRelation(Object? relation) {
  if (relation is Map) {
    return relation['numero_documento']?.toString() ??
        relation['documento']?.toString() ??
        '-';
  }
  return '-';
}

String moneyLabel(Object? value) {
  if (value == null) return '-';
  final number = num.tryParse(value.toString());
  if (number == null) return 'S/ $value';
  return 'S/ ${number.toStringAsFixed(2)}';
}

String labelFromSnake(String value) {
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
