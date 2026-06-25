import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../model/account_model.dart';

class AuthOficialViewModel extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  UsuarioModel? _usuarioActual;
  UsuarioModel? get usuarioActual => _usuarioActual;

  String _role = 'Operador';
  String get role => _role;

  Future<void> verificarSesionActiva() async {
    final session = _supabase.auth.currentSession;
    if (session != null) {
      await _asignarUsuarioReal(session.user);
    }
  }

  Future<bool> _asignarUsuarioReal(User user) async {
    try {
      // 1. Buscamos los datos en la tabla 'asesores' usando el 'user_id'
      final dbResult = await _supabase
          .from('asesores')
          .select('id, codigo_empleado, perfil, activo, nombres, apellidos')
          .eq('user_id', user.id);

      if (dbResult.isEmpty) {
        _errorMessage =
            'El usuario autenticado no está registrado como Asesor en la institución.';
        await _supabase.auth.signOut();
        return false;
      }

      final dataAsesor = dbResult.first;

      if (dataAsesor['activo'] == false) {
        _errorMessage =
            'Su cuenta de asesor se encuentra suspendida o inactiva.';
        await _supabase.auth.signOut();
        return false;
      }

      // 2. Construimos el modelo pasando los metadatos crudos del Auth (donde viven 'nombres' y 'apellidos')
      _usuarioActual = UsuarioModel.fromDbAndAuth(
        id: user.id,
        email: user.email ?? '',
        userMetadata: user.userMetadata ?? {},
        dbData: dataAsesor,
      );

      // 3. Establecemos el rol que tus Screens necesitan leer para redirigir las 4 pantallas
      _role = _usuarioActual!.rol;

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al sincronizar perfil institucional: $e';
      return false;
    }
  }

  /// Login institucional por Código de Empleado
  Future<bool> loginPorCodigo(String codigoEmpleado, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Limpiamos espacios (ej: si escriben "0009 ")
      final codigo = codigoEmpleado.trim();

      // 1. Validamos si existe en la tabla pública 'asesores'
      final asesor = await _supabase
          .from('asesores')
          .select('id, codigo_empleado, perfil, activo, nombres, apellidos')
          .eq('codigo_empleado', codigo)
          .maybeSingle();

      if (asesor == null) {
        _errorMessage = 'Código de empleado no registrado en el sistema.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (asesor['activo'] == false) {
        _errorMessage = 'Su cuenta se encuentra inactiva.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // 2. Ejecutamos la función RPC para obtener el correo oculto (ej: empleado0009@tu-banco.com)
      final dynamic rpcResponse = await _supabase.rpc(
        'obtener_email_por_codigo',
        params: {'codigo_ingresado': codigo},
      );

      final String? emailReal = rpcResponse as String?;

      if (emailReal == null || emailReal.isEmpty) {
        _errorMessage =
            'No se encontró un correo electrónico asociado a este código.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // 3. Autenticamos en Supabase Auth con el email obtenido y la contraseña (ej: '1234')
      final response = await _supabase.auth.signInWithPassword(
        email: emailReal,
        password: password.trim(),
      );

      if (response.user == null) {
        _errorMessage = 'Credenciales institucionales incorrectas.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // 4. Sincronizamos y mapeamos todo hacia el UsuarioModel
      final syncOk = await _asignarUsuarioReal(response.user!);
      _isLoading = false;
      notifyListeners();
      return syncOk;
    } on AuthException catch (e) {
      // 👈 PASO 1: Captura errores de Auth (Contraseña incorrecta o usuario inválido)
      _isLoading = false;
      _errorMessage = e.message.contains('Invalid login credentials')
          ? 'La contraseña ingresada es incorrecta.'
          : e.message;
      notifyListeners();
      return false;
    } on PostgrestException catch (e) {
      // 👈 PASO 2: Captura errores explícitos de la base de datos o fallos del RPC
      _isLoading = false;
      _errorMessage = 'Error de base de datos: ${e.message}';
      notifyListeners();
      return false;
    } catch (e) {
      // 👈 PASO 3: Solo si es un fallo real de red (Timeout, SocketException, etc.)
      _isLoading = false;
      _errorMessage = 'Fallo de conexión con el servidor.';
      notifyListeners();
      return false;
    }
  }

  @deprecated
  Future<bool> login(String email, String password) =>
      loginPorCodigo(email, password);

  Future<void> logout() async {
    await _supabase.auth.signOut();
    _usuarioActual = null;
    _role = 'Operador';
    _errorMessage = null;
    notifyListeners();
  }
}
