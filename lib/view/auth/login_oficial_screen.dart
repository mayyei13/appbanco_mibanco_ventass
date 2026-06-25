import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../viewmodel/auth_oficial_viewmodel.dart';
import '../../navigation/app_router.dart';

class LoginOficialScreen extends StatefulWidget {
  const LoginOficialScreen({super.key});

  @override
  State<LoginOficialScreen> createState() => _LoginOficialScreenState();
}

class _LoginOficialScreenState extends State<LoginOficialScreen> {
  final TextEditingController employeeController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;

  // REQUERIMIENTO RF-04: Variables de bloqueo de seguridad e intentos fallidos
  int _failedAttempts = 0;
  bool _isLockedOut = false;
  int _secondsRemaining = 0;
  Timer? _lockoutTimer;

  // Paleta de colores oficial e institucional (MiBanco / FieldIQ)
  static const Color mibancoGreen = Color(0xFF00A859);
  static const Color mibancoDark = Color(0xFF002E18);
  static const Color mibancoCard = Color(0xFF063B22);
  static const Color mibancoYellow = Color(0xFFFFD100);

  @override
  void initState() {
    super.initState();
    _checkLockoutStatus(); // Verificar bloqueos previos persistentes en el disco local al iniciar
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    employeeController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ── RF-04: Persistencia Física del Bloqueo de Seguridad ─────────────────
  Future<void> _checkLockoutStatus() async {
    final prefs = await SharedPreferences.getInstance();
    _failedAttempts = prefs.getInt('failed_attempts') ?? 0;
    final int? lockEndTimeMillis = prefs.getInt('lockout_end_time');

    if (lockEndTimeMillis != null) {
      final int currentTimeMillis = DateTime.now().millisecondsSinceEpoch;
      if (currentTimeMillis < lockEndTimeMillis) {
        // Aún se encuentra dentro del rango de penalización de 30 minutos
        final int remainingSeconds = ((lockEndTimeMillis - currentTimeMillis) / 1000).round();
        if (!mounted) return;
        setState(() {
          _isLockedOut = true;
          _secondsRemaining = remainingSeconds;
        });
        _startLockoutCountdown();
      } else {
        // El tiempo ya expiró de forma pasiva, limpiamos logs de bloqueo
        await prefs.remove('lockout_end_time');
        await prefs.setInt('failed_attempts', 0);
        if (!mounted) return;
        setState(() {
          _failedAttempts = 0;
          _isLockedOut = false;
        });
      }
    }
  }

  void _startLockoutCountdown() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_secondsRemaining > 1) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          _secondsRemaining--;
        });
      } else {
        // Fin del bloqueo de seguridad de 30 minutos
        timer.cancel();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('lockout_end_time');
        await prefs.setInt('failed_attempts', 0);
        if (!mounted) return;
        setState(() {
          _failedAttempts = 0;
          _isLockedOut = false;
          _secondsRemaining = 0;
        });
      }
    });
  }

  Future<void> _handleFailedAttempt() async {
    _failedAttempts++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('failed_attempts', _failedAttempts);

    if (_failedAttempts >= 5) {
      // 30 minutos expresados en milisegundos = 30 * 60 * 1000
      const int lockDurationMillis = 30 * 60 * 1000;
      final int lockoutEndTime = DateTime.now().millisecondsSinceEpoch + lockDurationMillis;
      
      await prefs.setInt('lockout_end_time', lockoutEndTime);
      
      if (!mounted) return;
      setState(() {
        _isLockedOut = true;
        _secondsRemaining = 30 * 60;
      });
      _startLockoutCountdown();
    }
  }

  Future<void> _resetFailedAttempts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('lockout_end_time');
    await prefs.setInt('failed_attempts', 0);
    _failedAttempts = 0;
  }

  // Formateador visual elegante para la cuenta regresiva mm:ss
  String _formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthOficialViewModel>(context);

    return Scaffold(
      backgroundColor: mibancoDark,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // CABECERA VERDE INSTITUCIONAL CON CURVA PERSONALIZADA
            Stack(
              children: [
                ClipPath(
                  clipper: CustomCurveClipper(),
                  child: Container(
                    width: double.infinity,
                    height: 320,
                    decoration: const BoxDecoration(
                      color: mibancoGreen,
                    ),
                  ),
                ),
                Positioned(
                  top: 60,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/logo_mibanco.png',
                        height: 90,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.account_balance,
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: mibancoYellow.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: mibancoYellow,
                            width: 1.5,
                          ),
                        ),
                        child: const Text(
                          "PORTAL OFICIAL",
                          style: TextStyle(
                            color: mibancoYellow,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        "GESTIÓN DE CRÉDITO",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Ingreso Institucional",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 25),
                  _buildLabel("Código de Empleado"),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: employeeController,
                    hint: "Ej: 0009",
                    icon: Icons.badge_rounded,
                    enabled: !_isLockedOut,
                  ),
                  const SizedBox(height: 20),
                  _buildLabel("Contraseña"),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: passwordController,
                    hint: "Clave de acceso",
                    icon: Icons.vpn_key_outlined,
                    isPassword: true,
                    enabled: !_isLockedOut, 
                  ),
                  const SizedBox(height: 30),
                  
                  // MENSAJE DE ERROR EMITIDO POR SUPABASE CLOUD
                  if (authVM.errorMessage != null && authVM.errorMessage!.isNotEmpty && !_isLockedOut)
                    _buildErrorMessage(authVM.errorMessage!),

                  // BANNER REQUERIMIENTO RF-04: Alerta visual de Cuenta Bloqueada Temporalmente
                  if (_isLockedOut)
                    Container(
                      padding: const EdgeInsets.all(15),
                      margin: const EdgeInsets.only(bottom: 15),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.15),
                        border: Border.all(color: mibancoYellow),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_clock, color: mibancoYellow, size: 26),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Acceso Bloqueado Temporalmente",
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Superó el límite de 5 intentos fallidos. Intente de nuevo en: ${_formatDuration(_secondsRemaining)}",
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 10),
                  
                  // BOTÓN DE ACCESO ADAPTATIVO ASÍNCRONO
                  authVM.isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: mibancoYellow,
                          ),
                        )
                      : SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isLockedOut ? Colors.grey.shade800 : mibancoYellow,
                              foregroundColor: _isLockedOut ? Colors.white38 : mibancoDark,
                              elevation: _isLockedOut ? 0 : 8,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            onPressed: _isLockedOut ? null : () async {
                              if (employeeController.text.trim().isEmpty || 
                                  passwordController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Por favor complete todos los campos."))
                                );
                                return;
                              }

                              // Ejecución de la autenticación pasándole el código limpio
                              bool result = await authVM.loginPorCodigo(
                                employeeController.text.trim(),
                                passwordController.text.trim(),
                              );

                              if (!mounted) return;

                              if (result) {
                                await _resetFailedAttempts(); 
                                if (!mounted) return;
                                
                                // ── CORRECCIÓN CRÍTICA DE ROLES (COMPATIBILIDAD CON MINÚSCULAS) ──
                                // Forzamos minúsculas para evaluar correctamente los strings de la base de datos
                                final String perfilUsuario = authVM.role.trim().toLowerCase();

                                if (perfilUsuario == 'operador') {
                                  Navigator.pushReplacementNamed(context, AppRouter.cartera);
                                } 
                                else if (perfilUsuario == 'super_operador' || perfilUsuario == 'super operador') {
                                  Navigator.pushReplacementNamed(context, '/dashboard_super_operador');
                                } 
                                else if (perfilUsuario == 'supervisor') {
                                  Navigator.pushReplacementNamed(context, '/dashboard_supervisor');
                                } 
                                else if (perfilUsuario == 'administrador') {
                                  Navigator.pushReplacementNamed(context, '/dashboard_administrador');
                                } 
                                else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text("Rol institucional '$perfilUsuario' no mapeado en el sistema móvil."),
                                      backgroundColor: Colors.orange,
                                    ),
                                  );
                                }
                              } else {
                                await _handleFailedAttempt();
                              }
                            },
                            child: Text(
                              _isLockedOut ? 'SISTEMA BLOQUEADO' : 'INGRESAR AL SISTEMA',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),
                  
                  const SizedBox(height: 20),

                  // ENLACE DIRECTO A SOPORTE TI DE ACUERDO A LA NORMATIVA
                  Center(
                    child: TextButton(
                      onPressed: () => _showSupportDialog(context),
                      child: const Text(
                        "Problemas para ingresar",
                        style: TextStyle(
                          color: mibancoYellow,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: mibancoCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: mibancoGreen.withOpacity(0.4),
                      ),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.security,
                          color: mibancoYellow,
                          size: 35,
                        ),
                        SizedBox(height: 10),
                        Text(
                          "Acceso seguro para oficiales de crédito",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  const Center(
                    child: Opacity(
                      opacity: 0.6,
                      child: Text(
                        "Sistemas Internos - MiBanco",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: mibancoCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: mibancoYellow),
            SizedBox(width: 10),
            Text(
              "Soporte Técnico TI", 
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)
            ),
          ],
        ),
        content: const Text(
          "De acuerdo a las políticas de seguridad de FieldIQ y MiBanco, las cuentas del personal son creadas estrictamente por el Administrador del Sistema.\n\nSi olvidó sus credenciales o su cuenta fue bloqueada permanentemente, comuníquese con el área de TI o su supervisor de agencia.",
          style: TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ENTENDIDO", style: TextStyle(color: mibancoYellow, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildErrorMessage(String msg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.15),
        border: Border.all(color: Colors.red.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: mibancoYellow,
        fontSize: 11,
        letterSpacing: 1,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool enabled = true,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword ? _obscurePassword : false,
      enabled: enabled,
      style: TextStyle(color: enabled ? Colors.white : Colors.white30),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: enabled ? Colors.white54 : Colors.white24),
        prefixIcon: Icon(icon, color: enabled ? mibancoYellow : Colors.grey),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: enabled ? mibancoYellow : Colors.grey,
                ),
                onPressed: enabled
                    ? () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      }
                    : null,
              )
            : null,
        filled: true,
        fillColor: enabled ? mibancoCard : mibancoCard.withOpacity(0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: mibancoGreen.withOpacity(0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: mibancoYellow, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.white10.withOpacity(0.1)),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
      ),
    );
  }
}

class CustomCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 60);
    path.quadraticBezierTo(
      size.width / 2,
      size.height,
      size.width,
      size.height - 60,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
