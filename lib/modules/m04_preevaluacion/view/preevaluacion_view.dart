import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../core/navigation/solicitud_flow_provider.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../viewmodel/preevaluacion_viewmodel.dart';

/// M4 — Pre-evaluación: filtro rápido de prospección con rúbrica adaptada a MiBanco.
class PreevaluacionView extends StatelessWidget {
  const PreevaluacionView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PreevaluacionViewModel(),
      child: const _PreevaluacionBody(),
    );
  }
}

class _PreevaluacionBody extends ConsumerWidget {
  const _PreevaluacionBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = context.watch<PreevaluacionViewModel>();

    // Configuración dinámica de estilos basada en el color del semáforo financiero obtenido
    Color bannerBackground = Colors.transparent;
    Color bannerBorder = Colors.transparent;
    IconData bannerIcon = Icons.info_outline;

    if (vm.esApto) {
      bannerBackground = MibancoColors.green.withValues(alpha: 0.12); // Verde MiBanco sutil
      bannerBorder = MibancoColors.green;
      bannerIcon = Icons.check_circle_rounded;
    } else if (vm.esRevisar) {
      bannerBackground = MibancoColors.yellow.withValues(alpha: 0.12); // Amarillo MiBanco sutil
      bannerBorder = MibancoColors.yellow;
      bannerIcon = Icons.warning_amber_rounded;
    }

    return ModuleScaffold(
      modulo: 'M4',
      titulo: 'Pre-evaluación Financiera',
      descripcion: 'Filtro de riesgo y capacidad crediticia en campo',
      child: Container(
        color: MibancoColors.dark, // Asegura consistencia de fondo oscuro de la app
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          children: [
            // SECCIÓN 1: GENERALES
            _buildEncabezadoSeccion(Icons.badge_outlined, 'Identificación del Solicitante'),
            const SizedBox(height: 12),
            _buildCajaInput(
              label: 'Documento Nacional de Identidad (DNI)',
              child: TextFormField(
                keyboardType: TextInputType.number,
                maxLength: 8,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: Colors.white, fontSize: 14.5),
                decoration: _inputDecoration('Ingrese DNI de 8 dígitos', Icons.credit_card_rounded),
                onChanged: (v) => vm.dni = v,
              ),
            ),
            _buildCajaInput(
              label: 'Nombres',
              child: TextFormField(
                style: const TextStyle(color: Colors.white, fontSize: 14.5),
                decoration: _inputDecoration('Ejm: Juan Carlos', Icons.person_outline_rounded),
                onChanged: (v) => vm.nombres = v,
              ),
            ),
            _buildCajaInput(
              label: 'Apellidos',
              child: TextFormField(
                style: const TextStyle(color: Colors.white, fontSize: 14.5),
                decoration: _inputDecoration('Ejm: Quispe Mendoza', Icons.person_outline_rounded),
                onChanged: (v) => vm.apellidos = v,
              ),
            ),
            _buildCajaInput(
              label: 'Fecha de nacimiento',
              child: InkWell(
                onTap: () async {
                  final fecha = await showDatePicker(
                    context: context,
                    initialDate: vm.fechaNacimiento ?? DateTime(1990),
                    firstDate: DateTime(1940),
                    lastDate: DateTime.now(),
                  );
                  if (fecha != null) vm.setFechaNacimiento(fecha);
                },
                child: InputDecorator(
                  decoration: _inputDecoration('Seleccione fecha', Icons.calendar_today_rounded),
                  child: Text(
                    vm.fechaNacimiento != null
                        ? '${vm.fechaNacimiento!.day}/${vm.fechaNacimiento!.month}/${vm.fechaNacimiento!.year}'
                        : 'Toca para seleccionar',
                    style: TextStyle(
                      color: vm.fechaNacimiento != null ? Colors.white : Colors.white24,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // SECCIÓN 2: DATOS DEL NEGOCIO
            _buildEncabezadoSeccion(Icons.storefront_rounded, 'Información del Negocio'),
            const SizedBox(height: 12),
            _buildCajaInput(
              label: 'Giro o Actividad Económica (CIIU)',
              child: TextFormField(
                style: const TextStyle(color: Colors.white, fontSize: 14.5),
                decoration: _inputDecoration('Descripción o código de actividad', Icons.work_outline_rounded),
                onChanged: (v) => vm.tipoNegocio = v,
              ),
            ),
            
            // Fila de inputs numéricos alineados uniformemente
            Row(
              children: [
                Expanded(
                  child: _buildCajaInput(
                    label: 'Antigüedad (Meses)',
                    child: TextFormField(
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white, fontSize: 14.5),
                      decoration: _inputDecoration('Mín. 6 meses', Icons.calendar_month_rounded),
                      onChanged: (v) => vm.antiguedadMeses = int.tryParse(v) ?? 6,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildCajaInput(
                    label: 'Ingresos Mensuales (S/)',
                    child: TextFormField(
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white, fontSize: 14.5),
                      decoration: _inputDecoration('Ventas netas', Icons.monetization_on_outlined),
                      onChanged: (v) => vm.ingresosEstimados = double.tryParse(v) ?? 0,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            _buildCajaInput(
              label: 'Destino del crédito',
              child: TextFormField(
                maxLines: 2,
                style: const TextStyle(color: Colors.white, fontSize: 14.5),
                decoration: _inputDecoration('Ejm: Ampliación de inventario', Icons.flag_outlined),
                onChanged: (v) => vm.destinoCredito = v,
              ),
            ),

            const SizedBox(height: 14),

            // SECCIÓN 3: REQUERIMIENTO FINANCIERO
            _buildEncabezadoSeccion(Icons.analytics_outlined, 'Monto de Financiamiento'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: MibancoColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.04)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Monto Solicitado:', style: TextStyle(color: Colors.white60, fontSize: 13)),
                      Text(
                        'S/ ${vm.montoSolicitado.toStringAsFixed(0)}',
                        style: TextStyle(color: MibancoColors.yellow, fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: MibancoColors.green,
                      inactiveTrackColor: Colors.white10,
                      thumbColor: MibancoColors.yellow,
                      overlayColor: MibancoColors.yellow.withOpacity(0.15),
                      valueIndicatorColor: MibancoColors.green,
                      valueIndicatorTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    child: Slider(
                      value: vm.montoSolicitado,
                      min: 500,
                      max: 50000,
                      divisions: 99,
                      label: 'S/ ${vm.montoSolicitado.toStringAsFixed(0)}',
                      onChanged: vm.actualizarMontoSolicitado,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // BANNER CORPORATIVO DINÁMICO (Se activa para casos Apto o Revisar)
            if (vm.esApto || vm.esRevisar) ...[
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bannerBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: bannerBorder, width: 1.5),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(bannerIcon, color: bannerBorder, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        vm.motivoResultado,
                        // CORREGIDO: "white" en lugar de "whithe"
                        style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (vm.scoreConfianzaPrevio != null && (vm.esApto || vm.esRevisar)) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MibancoColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MibancoColors.yellow.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.insights_rounded, color: MibancoColors.yellow),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Score de confianza previo registrado: ${vm.scoreConfianzaPrevio}%',
                        style: const TextStyle(color: Colors.white, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // BOTÓN INTEGRAL DE ACCIÓN PRINCIPAL
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MibancoColors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: vm.isLoading ? null : () => _onPreEvaluar(context, vm),
                icon: vm.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.shield_outlined, size: 20),
                label: const Text('Consultar Capacidad Crediticia', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),

            // ACCESO ADICIONAL DIRECTO A LA SOLICITUD EN 4 PASOS (M5)
            if (vm.esApto || vm.esRevisar) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: MibancoColors.yellow, width: 1.8),
                    foregroundColor: MibancoColors.yellow,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    ref.read(solicitudPrecargaPaso1Provider.notifier).state = {
                      'nombres': vm.nombres,
                      'apellidos': vm.apellidos,
                      'dni': vm.dni.trim(),
                      'documentoDni': vm.dni.trim(),
                      'fechaNacimiento': vm.fechaNacimiento,
                    };
                    ref.read(solicitudDniSeleccionadoProvider.notifier).state =
                        vm.dni.trim();
                    ref.read(operadorNavProvider.notifier).selectItem(OperadorNavItem.solicitud);
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(
                    vm.esRevisar ? 'Continuar con Excepciones' : 'Iniciar Solicitud Formal',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Ejecución de la lógica con captura de diálogos de error (No Procede)
  Future<void> _onPreEvaluar(BuildContext context, PreevaluacionViewModel vm) async {
    FocusScope.of(context).unfocus(); // Cierra el teclado de forma prolija antes del cálculo
    await vm.preEvaluar();
    if (!context.mounted) return;

    if (vm.esRechazado) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E2C),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 26),
              SizedBox(width: 8),
              Text('Operación Denegada', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            vm.motivoResultado.isNotEmpty 
                ? vm.motivoResultado 
                : 'El prospecto no cumple los criterios financieros o posee una calificación SBS deficiente.',
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(backgroundColor: Colors.redAccent.withOpacity(0.1)),
              onPressed: () {
                vm.limpiarResultado();
                Navigator.pop(context);
              },
              child: const Text('ENTENDIDO', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  // Helper Widget para etiquetado estructurado
  Widget _buildCajaInput({required String label, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }

  // Subtitulados limpios con iconos descriptivos para estructurar el formulario
  Widget _buildEncabezadoSeccion(IconData icon, String titulo) {
    return Row(
      children: [
        Icon(icon, color: MibancoColors.yellow, size: 18),
        const SizedBox(width: 6),
        Text(
          titulo.toUpperCase(),
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6),
        ),
      ],
    );
  }

  // Estilo unificado para los text fields
  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24, fontSize: 13.5),
      prefixIcon: Icon(icon, color: Colors.white30, size: 18),
      filled: true,
      fillColor: MibancoColors.card,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MibancoColors.green, width: 1.5),
      ),
    );
  }
}
