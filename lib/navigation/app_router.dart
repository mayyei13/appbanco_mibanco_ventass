import 'package:flutter/material.dart';
import '../view/auth/login_oficial_screen.dart';
import '../view/auth/splash_screen.dart';
import '../view/operador/operador_shell_screen.dart';

class AppRouter {
  static const String splash = '/';
  static const String login = '/login';
  static const String cartera = '/cartera';

  static Map<String, WidgetBuilder> routes = {
    splash: (context) => const SplashScreen(),
    login: (context) => const LoginOficialScreen(),
    cartera: (context) => const OperadorShellScreen(),
  };
}