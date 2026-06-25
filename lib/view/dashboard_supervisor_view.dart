import 'package:flutter/material.dart';

class DashboardSupervisorView extends StatelessWidget {
  const DashboardSupervisorView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Supervisor')),
      body: const Center(
        child: Text(
          'Pantalla de Supervisor (Administrador de Agencia)\nAcceso a: Reportes, Reasignación de tareas y Monitor en mapa.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}