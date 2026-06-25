import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../view/home/mapa_ruta_screen.dart';
import '../../../viewmodel/mi_cartera_viewmodel.dart';

/// M2 — Ruta: Google Maps con marcadores, optimización y navegación.
class RutaModuleView extends StatelessWidget {
  const RutaModuleView({super.key, required this.oficialId});

  final String oficialId;

  @override
  Widget build(BuildContext context) {
    final carteraVM = context.watch<MiCarteraViewModel>();

    if (carteraVM.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: MibancoColors.green),
      );
    }

    if (carteraVM.clientes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.map_outlined, color: MibancoColors.textSecondary, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Sin clientes en cartera para mostrar en el mapa',
              style: TextStyle(color: MibancoColors.textSecondary),
            ),
            if (oficialId.isNotEmpty) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => carteraVM.cargarCarteraDesdeServidor(oficialId),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Cargar cartera'),
              ),
            ],
          ],
        ),
      );
    }

    return MapaRutaScreen(
      clientes: carteraVM.clientes,
      carteraViewModel: carteraVM,
    );
  }
}
