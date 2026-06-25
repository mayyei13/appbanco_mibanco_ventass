import 'package:flutter/material.dart';

class DashboardAdministradorView extends StatelessWidget {
  const DashboardAdministradorView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Administrador')),
      body: const Center(
        child: Text(
          'Pantalla de Administrador Total\nAcceso a: Gestión de usuarios, Formularios, Configuración global y control del sistema.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}