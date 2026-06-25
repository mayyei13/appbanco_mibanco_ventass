import 'package:flutter/material.dart';

class DashboardSuperOperadorView extends StatelessWidget {
  const DashboardSuperOperadorView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Super Operador')),
      body: const Center(
        child: Text(
          'Pantalla de Super Operador\nAcceso a: Cartera, Ruta, Ficha, Solicitud, Documentos y Reportes de supervisión Web.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}