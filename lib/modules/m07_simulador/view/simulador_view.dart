import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../core/navigation/solicitud_flow_provider.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../viewmodel/simulador_viewmodel.dart';

/// M5 — Simulador: calculadora independiente con amortización francesa.
class SimuladorView extends StatelessWidget {
  const SimuladorView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SimuladorViewModel()..simular(),
      child: const _SimuladorBody(),
    );
  }
}

class _SimuladorBody extends ConsumerWidget {
  const _SimuladorBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = context.watch<SimuladorViewModel>();

    // Paleta de colores de alto contraste para fondo claro
    const Color verdeOscuro = Color(0xFF114D2C);
    const Color textoGris = Color(0xFF374151);
    const Color fondoGrisClaro = Color(0xFFF3F4F6);

    return ModuleScaffold(
      modulo: 'M5',
      titulo: 'Simulador Financiero',
      descripcion: 'Amortización francesa · Cronograma en tiempo real',
      child: Container(
        color: fondoGrisClaro, // Fondo general que hace resaltar las tarjetas
        child: Column(
          children: [
            // Sección superior de controles (Sliders)
            Card(
              color: Colors.white,
              elevation: 2,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _SliderCampo(
                      label: 'Monto Solicitado',
                      valorDestacado: 'S/ ${vm.monto.toStringAsFixed(0)}',
                      value: vm.monto,
                      min: 500,
                      max: 50000,
                      onChanged: vm.actualizarMonto,
                      colorTexto: textoGris,
                      colorVerde: verdeOscuro,
                    ),
                    _SliderCampo(
                      label: 'Plazo del Crédito',
                      valorDestacado: '${vm.plazoMeses} meses',
                      value: vm.plazoMeses.toDouble(),
                      min: 3,
                      max: 36,
                      divisions: 33,
                      onChanged: (v) => vm.actualizarPlazo(v.toInt()),
                      colorTexto: textoGris,
                      colorVerde: verdeOscuro,
                    ),
                    _SliderCampo(
                      label: 'Tasa de Interés (TEA)',
                      valorDestacado: '${vm.tea.toStringAsFixed(1)}%',
                      value: vm.tea,
                      min: 10,
                      max: 80,
                      onChanged: vm.actualizarTea,
                      colorTexto: textoGris,
                      colorVerde: verdeOscuro,
                    ),
                    const SizedBox(height: 8),
                    
                    // Contenedor de la Cuota Mensual Estimada
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      decoration: BoxDecoration(
                        color: verdeOscuro, // Fondo corporativo oscuro
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'CUOTA MENSUAL ESTIMADA',
                            style: TextStyle(
                              color: Colors.white70, // CORREGIDO: whiteBF cambiado a white70
                              fontSize: 11, 
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'S/ ${vm.cuotaMensual.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: MibancoColors.yellow, 
                              fontSize: 32,
                              fontWeight: FontWeight.w900, // CORREGIDO: FontWeight.black cambiado a w900
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Encabezado del Cronograma
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'CRONOGRAMA DE PAGOS',
                  style: TextStyle(
                    color: verdeOscuro.withOpacity(0.8),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),

            // Lista del Cronograma de Pagos
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: vm.cronograma.length,
                itemBuilder: (_, i) {
                  final cuota = vm.cronograma[i];
                  return Card(
                    color: Colors.white,
                    elevation: 0.5,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200, width: 1),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: CircleAvatar(
                        backgroundColor: fondoGrisClaro,
                        radius: 18,
                        child: Text(
                          '${cuota.numero}',
                          style: const TextStyle(
                            color: verdeOscuro,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      title: Text(
                        'Cuota N° ${cuota.numero}',
                        style: const TextStyle(
                          color: verdeOscuro,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Capital: S/ ${cuota.capital.toStringAsFixed(2)}  ·  Int: S/ ${cuota.interes.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: textoGris.withOpacity(0.8), 
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      trailing: Text(
                        'S/ ${cuota.cuota.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: verdeOscuro,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeOscuro,
                    foregroundColor: MibancoColors.yellow,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    ref.read(solicitudPrecargaSimuladorProvider.notifier).state = {
                      'monto': vm.monto,
                      'plazoMeses': vm.plazoMeses,
                      'tea': vm.tea,
                    };
                    ref.read(solicitudDniSeleccionadoProvider.notifier).state = null;
                    ref.read(operadorNavProvider.notifier).selectItem(OperadorNavItem.solicitud);
                  },
                  icon: const Icon(Icons.description_outlined),
                  label: const Text(
                    'Hacer una solicitud formal',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderCampo extends StatelessWidget {
  const _SliderCampo({
    required this.label,
    required this.valorDestacado,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.colorTexto,
    required this.colorVerde,
    this.divisions,
  });

  final String label;
  final String valorDestacado;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final Color colorTexto;
  final Color colorVerde;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween, // CORREGIDO: MainAxisAlignment.between cambiado a spaceBetween
            children: [
              Text(
                label, 
                style: TextStyle(
                  color: colorTexto, 
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
              Text(
                valorDestacado, 
                style: TextStyle(
                  color: colorVerde, 
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              activeColor: colorVerde,
              inactiveColor: Colors.grey.shade300,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
