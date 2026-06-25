import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../view/home/mi_cartera_screen.dart';
import '../../../view/widgets/operador_dashboard_header.dart';
import '../../../viewmodel/mi_cartera_viewmodel.dart';

/// M1 — Cartera con Panel del Día integrado (solo en esta pestaña).
class CarteraModuleView extends StatelessWidget {
  const CarteraModuleView({super.key, required this.oficialId});

  final String oficialId;

  @override
  Widget build(BuildContext context) {
    final carteraVM = context.watch<MiCarteraViewModel>();

    return Column(
      children: [
        OperadorDashboardHeader(
          totalAsignados: carteraVM.totalClientes,
          visitados: carteraVM.visitadosCount,
          pendientes: carteraVM.pendientesCount,
          efectividad: (carteraVM.progresoAvance * 100).toInt(),
        ),
        Expanded(child: MiCarteraScreen(oficialId: oficialId)),
      ],
    );
  }
}
