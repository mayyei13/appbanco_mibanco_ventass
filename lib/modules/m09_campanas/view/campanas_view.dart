import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../viewmodel/campanas_viewmodel.dart';

/// M4 — Campañas: catálogo de ofertas vigentes del mes.
class CampanasView extends StatefulWidget {
  const CampanasView({super.key});

  @override
  State<CampanasView> createState() => _CampanasViewState();
}

class _CampanasViewState extends State<CampanasView> {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CampanasViewModel()..cargarCampanas(),
      child: const _CampanasBody(),
    );
  }
}

class _CampanasBody extends ConsumerWidget {
  const _CampanasBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = context.watch<CampanasViewModel>();

    return ModuleScaffold(
      modulo: 'M4',
      titulo: 'Campañas Vigentes',
      descripcion: 'Ofertas del mes · Tasas preferenciales · Aplicar campaña',
      child: vm.isLoading
          ? const Center(child: CircularProgressIndicator(color: MibancoColors.yellow))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: vm.campanas.length,
              itemBuilder: (_, i) => _CampanaCard(
                campana: vm.campanas[i],
                onAplicar: () {
                  ref.read(operadorNavProvider.notifier)
                      .selectItem(OperadorNavItem.preevaluacion);
                },
              ),
            ),
    );
  }
}

class _CampanaCard extends StatelessWidget {
  const _CampanaCard({required this.campana, required this.onAplicar});

  final Map<String, dynamic> campana;
  final VoidCallback onAplicar;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: MibancoColors.card,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: MibancoColors.green.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.campaign_rounded, color: MibancoColors.yellow),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    campana['nombre']?.toString() ?? 'Campaña',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              campana['beneficios']?.toString() ?? '',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _ChipInfo('TEA ${campana['tasa']}%'),
                const SizedBox(width: 8),
                _ChipInfo('Hasta S/ ${campana['montoMax']}'),
                const SizedBox(width: 8),
                _ChipInfo('${campana['plazoMax']} meses'),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: MibancoColors.green),
                onPressed: onAplicar,
                child: const Text('Aplicar Campaña'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipInfo extends StatelessWidget {
  const _ChipInfo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: MibancoColors.dark,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(texto, style: const TextStyle(color: MibancoColors.yellow, fontSize: 11)),
    );
  }
}
