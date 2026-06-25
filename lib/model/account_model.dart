class UsuarioModel {
  final String id;
  final String asesorId;
  final String email;
  final String nombre;
  // Mantiene el nombre 'rol' para no romper tus vistas/screens.
  final String rol;
  final String codigoEmpleado;

  UsuarioModel({
    required this.id,
    required this.asesorId,
    required this.email,
    required this.nombre,
    required this.rol,
    required this.codigoEmpleado,
  });

  factory UsuarioModel.fromDbAndAuth({
    required String id,
    required String email,
    required Map<String, dynamic> userMetadata,
    required Map<String, dynamic> dbData,
  }) {
    // 1. SOLUCIÓN CORREGIDA: Primero intentamos leer de la Base de Datos (dbData)
    // que es donde insertamos 'nombres' y 'apellidos'. Si no existen, busca en Auth.
    final String nombres = dbData['nombres'] ?? userMetadata['nombres'] ?? '';
    final String apellidos =
        dbData['apellidos'] ?? userMetadata['apellidos'] ?? '';
    final String nombreCompleto = '$nombres $apellidos'.trim();

    // Extrae 'perfil' de la tabla asesores
    final String perfilDb = dbData['perfil'] ?? 'operador';

    // Mapeo exacto de los 4 tipos de perfiles según tu restricción CHECK de Postgres
    String rolFormateado;
    switch (perfilDb) {
      case 'operador':
        rolFormateado = 'Operador';
        break;
      case 'super_operador':
        rolFormateado = 'Super Operador';
        break;
      case 'supervisor':
        rolFormateado = 'Supervisor';
        break;
      case 'administrador':
        rolFormateado = 'Administrador';
        break;
      default:
        rolFormateado = 'Operador';
    }

    return UsuarioModel(
      id: id,
      asesorId: dbData['id']?.toString() ?? id,
      email: email,
      // Si ambos lados están vacíos, te pondrá "Asesor sin Nombre" o el que prefieras
      nombre: nombreCompleto.isEmpty ? 'Asesor Institucional' : nombreCompleto,
      rol: rolFormateado,
      codigoEmpleado: dbData['codigo_empleado'] ?? 'SIN_CODIGO',
    );
  }
}
