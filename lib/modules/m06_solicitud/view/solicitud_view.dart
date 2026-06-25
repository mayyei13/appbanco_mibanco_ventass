import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/navigation/documentos_flow_provider.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../core/navigation/solicitud_flow_provider.dart';
import '../../../core/utils/asesor_helper.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../../../data/database_helper.dart';
import '../viewmodel/solicitud_viewmodel.dart';
import '../../../view/widgets/firma_canvas.dart';

class SolicitudEntryView extends ConsumerWidget {
  const SolicitudEntryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dni = ref.watch(solicitudDniSeleccionadoProvider);
    final borrador = ref.watch(solicitudBorradorProvider);
    final paso1 = ref.watch(solicitudPrecargaPaso1Provider);
    final simulador = ref.watch(solicitudPrecargaSimuladorProvider);

    if (borrador != null) {
      return SolicitudView(
        key: ValueKey('borr_${borrador['id']}'),
        borradorRecuperado: borrador,
      );
    }

    if (simulador != null && (dni == null || dni.trim().isEmpty)) {
      return SolicitudView(
        key: const ValueKey('simulador'),
        simuladorPrecargado: simulador,
      );
    }

    if (dni != null && dni.trim().isNotEmpty) {
      return SolicitudView(
        key: ValueKey(dni),
        dniPrecargado: dni,
        prospectoPrecargado: paso1,
        simuladorPrecargado: simulador,
      );
    }

    return const ProspectosAptosView();
  }
}

class SolicitudView extends StatelessWidget {
  final String? dniPrecargado;
  final Map<String, dynamic>? prospectoPrecargado;
  final Map<String, dynamic>? simuladorPrecargado;
  final Map<String, dynamic>? borradorRecuperado;

  const SolicitudView({
    super.key,
    this.dniPrecargado,
    this.prospectoPrecargado,
    this.simuladorPrecargado,
    this.borradorRecuperado,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final vm = SolicitudViewModel();
        if (borradorRecuperado != null) {
          vm.recuperarBorradorCompleto(borradorRecuperado!);
        } else {
          if (prospectoPrecargado != null) {
            vm.precargarDesdePreEvaluacion(prospectoPrecargado!);
          } else if (dniPrecargado != null && dniPrecargado!.trim().isNotEmpty) {
            vm.precargarDesdeDni(dniPrecargado!);
          }
          if (simuladorPrecargado != null) {
            vm.precargarDesdeSimulador(simuladorPrecargado!);
          }
        }
        return vm;
      },
      child: const _SolicitudBody(),
    );
  }
}

class _SolicitudBody extends ConsumerWidget {
  const _SolicitudBody();

  static const Color colorVerdeOscuro = Color(0xFF0A3A20); 
  static const Color colorVerdeContenedor = Color(0xFF114D2C);
  static const Color colorVerdeVivo = Color(0xFF22C55E); 
  static const Color colorAmarilloMibanco = Color(0xFFFACC15);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = context.watch<SolicitudViewModel>();

    return ModuleScaffold(
      modulo: 'M5',
      titulo: 'Solicitud Formal de Crédito',
      descripcion: 'Formulario Secuencial de Calificación Integrada',
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          if (!vm.tieneDatosEscritos) {
            _salir(context, ref);
            return;
          }

          final action = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: colorVerdeContenedor,
              title: const Text('¿Salir?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: const Text(
                'Hay información sin guardar. ¿Desea guardar un borrador local antes de salir?',
                style: TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, 'CANCEL'), child: const Text('Cancelar', style: TextStyle(color: Colors.white38))),
                TextButton(onPressed: () => Navigator.pop(ctx, 'DISCARD'), child: const Text('Descartar', style: TextStyle(color: Colors.redAccent))),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, 'SAVE'),
                  style: ElevatedButton.styleFrom(backgroundColor: colorAmarilloMibanco),
                  child: const Text('Guardar borrador', style: TextStyle(color: colorVerdeOscuro, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );

          if (!context.mounted) return;

          if (action == 'SAVE') {
            final ok = await vm.guardarBorradorLocal();
            if (context.mounted) {
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Borrador guardado localmente')),
                );
                _salir(context, ref);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(backgroundColor: Colors.redAccent, content: Text(vm.errorMessage ?? 'Error al guardar')),
                );
              }
            }
          } else if (action == 'DISCARD') {
            _salir(context, ref);
          }
        },
        child: Container(
          color: colorVerdeOscuro,
          child: Column(
            children: [
              _buildProgressHeader(vm, colorVerdeVivo, colorAmarilloMibanco),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (vm.isLoading)
                        const LinearProgressIndicator(
                          color: colorAmarilloMibanco,
                        ),
                      if (vm.errorMessage != null) ...[
                        _buildErrorBanner(vm.errorMessage!),
                        const SizedBox(height: 12),
                      ],
                      _buildContenidoPaso(
                        vm,
                        context,
                        colorVerdeContenedor,
                        colorVerdeVivo,
                        colorAmarilloMibanco,
                      ),
                    ],
                  ),
                ),
              ),
              _buildBotonera(context, ref, vm, colorVerdeContenedor, colorAmarilloMibanco),
            ],
          ),
        ),
      ),
    );
  }

  void _salir(BuildContext context, WidgetRef ref) {
    ref.read(solicitudDniSeleccionadoProvider.notifier).state = null;
    ref.read(solicitudPrecargaPaso1Provider.notifier).state = null;
    ref.read(solicitudPrecargaSimuladorProvider.notifier).state = null;
    ref.read(solicitudBorradorProvider.notifier).state = null;
  }

  Widget _buildProgressHeader(SolicitudViewModel vm, Color vivo, Color amarillo) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      color: const Color(0xFF072A17),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(4, (index) {
          bool esCompletado = vm.pasoActual > index;
          bool esActivo = vm.pasoActual == index;

          return Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: esCompletado ? vivo : (esActivo ? amarillo : Colors.transparent),
                  shape: BoxShape.circle,
                  border: Border.all(color: esActivo ? amarillo : (esCompletado ? vivo : Colors.white30), width: 2),
                ),
                child: Center(
                  child: esCompletado
                      ? const Icon(Icons.check, size: 18, color: Color(0xFF0A3A20))
                      : Text('${index + 1}', style: TextStyle(color: esActivo ? const Color(0xFF0A3A20) : Colors.white60, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              ),
              if (index < 3) Container(width: 35, height: 2, color: vm.pasoActual > index ? vivo : Colors.white12)
            ],
          );
        }),
      ),
    );
  }

  Widget _buildContenidoPaso(SolicitudViewModel vm, BuildContext context, Color contenedor, Color vivo, Color amarillo) {
    switch (vm.pasoActual) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('PASO 1: DATOS GENERALES DEL SOLICITANTE', amarillo),
            _buildField('Nombres del Solicitante *', vm.camposConError.contains('nombres'), vivo, TextFormField(
              key: ValueKey('nombres_${vm.nombres}_${vm.precargaCompleta}'),
              initialValue: vm.nombres,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Nombres completos', contenedor),
              onChanged: vm.setNombres,
            )),
            _buildField('Apellidos Completos *', vm.camposConError.contains('apellidos'), vivo, TextFormField(
              key: ValueKey('apellidos_${vm.apellidos}_${vm.precargaCompleta}'),
              initialValue: vm.apellidos,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Apellidos completos', contenedor),
              onChanged: vm.setApellidos,
            )),
            _buildField('Documento Nacional de Identidad (DNI) *', vm.camposConError.contains('dni'), vivo, TextFormField(
              key: ValueKey('dni_${vm.documentoDni}_${vm.precargaCompleta}'),
              initialValue: vm.documentoDni,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('8 dígitos', contenedor),
              onChanged: vm.setDocumento,
            )),
            _buildField('Número de Teléfono Celular *', vm.camposConError.contains('telefono'), vivo, TextFormField(
              key: ValueKey('tel_${vm.telefono}_${vm.precargaCompleta}'),
              initialValue: vm.telefono,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('9 dígitos', contenedor),
              onChanged: vm.setTelefono,
            )),
            _buildField('Dirección del Solicitante', false, vivo, TextFormField(
              key: ValueKey('dir_${vm.direccionSolicitante}_${vm.precargaCompleta}'),
              initialValue: vm.direccionSolicitante,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Dirección registrada', contenedor),
              onChanged: vm.setDireccionSolicitante,
            )),
            const SizedBox(height: 14),
            if (vm.camposConError.contains('fecha_nacimiento'))
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Seleccione la fecha de nacimiento *', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: contenedor, padding: const EdgeInsets.all(16)),
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
                    firstDate: DateTime(1940),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) vm.setFechaNacimiento(date);
                },
                icon: Icon(Icons.calendar_month, color: amarillo),
                label: Text(
                  vm.fechaNacimiento == null ? 'Seleccionar Fecha de Nacimiento *' : 'Fecha: ${vm.fechaNacimiento!.toLocal().toString().split(' ')[0]}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('PASO 2: ACTIVIDAD ECONÓMICA Y ENTORNO', amarillo),
            _buildField('Nombre Comercial del Negocio *', vm.camposConError.contains('nombre_negocio'), vivo, TextFormField(
              key: ValueKey('neg_${vm.nombreNegocio}_${vm.precargaCompleta}'),
              initialValue: vm.nombreNegocio,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Nombre de la microempresa', contenedor),
              onChanged: vm.setNombreNegocio,
            )),
            _buildField('Dirección Fiscal o Local Comercial *', vm.camposConError.contains('direccion_negocio'), vivo, TextFormField(
              key: ValueKey('dirneg_${vm.direccionNegocio}_${vm.precargaCompleta}'),
              initialValue: vm.direccionNegocio,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Ubicación exacta', contenedor),
              onChanged: vm.setDireccionNegocio,
            )),
            _buildField('Ingresos Netos Mensuales Estimados (S/) *', vm.camposConError.contains('ingresos'), vivo, TextFormField(
              key: ValueKey('ing_${vm.ingresosMensuales}_${vm.precargaCompleta}'),
              initialValue: vm.ingresosMensuales > 0 ? vm.ingresosMensuales.toString() : '',
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Flujo mensual neto', contenedor),
              onChanged: (v) => vm.setIngresos(double.tryParse(v) ?? 0.0),
            )),
            _buildField('Gastos Mensuales Operacionales (S/) *', vm.camposConError.contains('gastos'), vivo, TextFormField(
              key: ValueKey('gas_${vm.gastosMensuales}_${vm.precargaCompleta}'),
              initialValue: vm.gastosMensuales > 0 ? vm.gastosMensuales.toString() : '',
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Costos fijos operacionales', contenedor),
              onChanged: (v) => vm.setGastos(double.tryParse(v) ?? 0.0),
            )),
            _buildField('Destino del crédito *', vm.camposConError.contains('destino'), vivo, TextFormField(
              key: ValueKey('dest_${vm.destinoCredito}_${vm.precargaCompleta}'),
              initialValue: vm.destinoCredito,
              maxLines: 2,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Finalidad del financiamiento', contenedor),
              onChanged: vm.setDestinoCredito,
            )),
          ],
        );
      case 2:
        final simulacion = vm.simulacionCalculada;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('PASO 3: CONDICIONES FINANCIERAS', amarillo),
            Text('Monto Solicitado: S/ ${vm.montoSolicitado.toInt()}', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            Slider(
              value: vm.montoSolicitado,
              min: 500,
              max: 150000,
              divisions: 299,
              activeColor: amarillo,
              inactiveColor: Colors.white24,
              onChanged: vm.setMonto,
            ),
            const SizedBox(height: 14),
            Text('Plazo de Amortización', style: TextStyle(color: vivo, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              value: vm.plazoMeses,
              dropdownColor: contenedor,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('', contenedor),
              items: [3, 6, 12, 18, 24, 36, 48, 60].map((p) => DropdownMenuItem(value: p, child: Text('$p Meses'))).toList(),
              onChanged: (v) => vm.setPlazo(v ?? 12),
            ),
            const SizedBox(height: 14),
            Text(
              'Tipo de garantía *',
              style: TextStyle(
                color: vm.camposConError.contains('tipo_garantia') ? Colors.redAccent : vivo,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: vm.tipoGarantia,
              dropdownColor: contenedor,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Seleccione tipo de garantía', contenedor),
              items: SolicitudViewModel.tiposGarantia.entries
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) => vm.setTipoGarantia(v ?? 'sin_garantia'),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: contenedor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: amarillo.withOpacity(0.4), width: 1.5),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.calculate, color: amarillo),
                      const SizedBox(width: 10),
                      const Text('SIMULADOR FINANCIERO FRANCÉS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 24),
                  _rowSimula('Cuota Mensual Estimada:', 'S/ ${simulacion['cuota']!.toStringAsFixed(2)}', amarillo, destacado: true),
                  _rowSimula('TEA Referencial Base:', '${simulacion['tea']!.toStringAsFixed(2)} %', amarillo),
                  _rowSimula('Costo Financiero Puro:', 'S/ ${simulacion['costo']!.toStringAsFixed(2)}', amarillo),
                  _rowSimula('Monto Total a Devolver:', 'S/ ${simulacion['total']!.toStringAsFixed(2)}', amarillo),
                ],
              ),
            )
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('PASO 4: REVISIÓN GENERAL Y FIRMA DIGITAL', amarillo),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: contenedor, borderRadius: BorderRadius.circular(12)),
              width: double.infinity,
              child: Text(
                'Solicitante: ${vm.nombres} ${vm.apellidos}\nDNI de Registro: ${vm.documentoDni}\nLínea Solicitada: S/ ${vm.montoSolicitado.toStringAsFixed(2)}\nEstructura de Cuotas: ${vm.plazoMeses} meses.',
                style: const TextStyle(color: Colors.white, height: 1.6, fontSize: 13.5),
              ),
            ),
            const SizedBox(height: 20),
            Text('Firma Digital del Cliente (Lienzo Táctil) *', style: TextStyle(color: vm.camposConError.contains('firma') ? Colors.redAccent : vivo, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
           FirmaCanvas(
            puntos: vm.firmaPuntos,
            onDrawStart: vm.iniciarTrazoFirma,  // Conecta directo sin quejarse
            onPointAdded: vm.agregarPuntoFirma, // Conecta directo y actualiza la firma en tiempo real
          ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  value: vm.declaracionVeracidad,
                  activeColor: amarillo,
                  checkColor: colorVerdeOscuro,
                  onChanged: (v) => vm.setDeclaracion(v ?? false),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'El cliente declara bajo juramento que los datos económicos proporcionados son veraces.', 
                    style: TextStyle(color: Colors.white70, fontSize: 11.5),
                  ),
                ),
              ],
            )
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _sectionTitle(String text, Color amarillo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text(text, style: TextStyle(color: amarillo, fontSize: 14, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildField(String label, bool hasError, Color vivo, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: hasError ? Colors.redAccent : vivo, fontSize: 12.5, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: hasError ? Colors.redAccent : Colors.transparent, width: 2),
            ),
            child: child,
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String hint, Color contenedor) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
      filled: true,
      fillColor: contenedor,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    );
  }

  Widget _rowSimula(String lbl, String val, Color amarillo, {bool destacado = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              lbl, 
              style: TextStyle(
                color: destacado ? Colors.white : Colors.white70, 
                fontSize: 13.5, 
                fontWeight: destacado ? FontWeight.bold : FontWeight.normal
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            val, 
            style: TextStyle(
              color: destacado ? amarillo : Colors.white, 
              fontSize: destacado ? 16 : 14, 
              fontWeight: FontWeight.bold
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent),
      ),
      child: Text(message, style: const TextStyle(color: Colors.white)),
    );
  }

  Widget _buildBotonera(BuildContext context, WidgetRef ref, SolicitudViewModel vm, Color contenedor, Color amarillo) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: const Color(0xFF072A17),
      child: Row(
        children: [
          if (!vm.esPrimerPaso)
            Expanded(
              child: OutlinedButton(
                onPressed: vm.isLoading ? null : vm.pasoAnterior,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38), padding: const EdgeInsets.symmetric(vertical: 14)),
                child: const Text('Anterior'),
              ),
            ),
          if (!vm.esPrimerPaso) const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: amarillo,
                foregroundColor: const Color(0xFF0A3A20),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
              ),
              onPressed: vm.isLoading 
                ? null 
                : () async {
                    if (vm.esUltimoPaso) {
                      final resultado = await vm.guardarSolicitudBorrador();
                      if (resultado != null && context.mounted) {
                        ref.read(documentosSolicitudIdProvider.notifier).state =
                            resultado['id'];
                        ref.read(documentosClienteNombreProvider.notifier).state =
                            resultado['cliente_nombre'];
                        ref.read(documentosExpedienteProvider.notifier).state =
                            resultado['numero_expediente'];
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF22C55E),
                            content: Text(
                              'Solicitud guardada. Expediente: ${resultado['numero_expediente']}. '
                              'Ahora capture los documentos.',
                            ),
                          ),
                        );
                        _salir(context, ref);
                        ref.read(operadorNavProvider.notifier).selectItem(OperadorNavItem.documentos);
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text(vm.errorMessage ?? 'Complete todos los campos obligatorios.'),
                          ),
                        );
                      }
                    } else {
                      if (!vm.intentarSiguientePaso() && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text('Complete los campos obligatorios resaltados en rojo.'),
                          ),
                        );
                      }
                    }
                  },
              child: vm.isLoading 
                ? const SizedBox(
                    width: 20, 
                    height: 20, 
                    child: CircularProgressIndicator(color: colorVerdeOscuro, strokeWidth: 2.5)
                  )
                : Text(vm.esUltimoPaso ? 'Guardar y Continuar' : 'Siguiente', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class ProspectosAptosView extends ConsumerStatefulWidget {
  const ProspectosAptosView({super.key});

  @override
  ConsumerState<ProspectosAptosView> createState() => _ProspectosAptosViewState();
}

class _ProspectosAptosViewState extends ConsumerState<ProspectosAptosView> {
  List<Map<String, dynamic>> _preaprobados = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarPreaprobados();
  }

  Future<void> _cargarPreaprobados() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final asesorId = await AsesorHelper.resolverAsesorIdActual();
      if (asesorId == null) {
        setState(() {
          _preaprobados = [];
          _loading = false;
          _error = 'No se pudo identificar al asesor.';
        });
        return;
      }

      final response = await Supabase.instance.client
          .from('creditos_preaprobados')
          .select('''
            id,
            monto_maximo,
            plazo_sugerido_meses,
            tea_referencial,
            fecha_calculo,
            clientes (
              id,
              nombres,
              apellidos,
              numero_documento,
              telefono,
              direccion,
              fecha_nacimiento
            )
          ''')
          .eq('asesor_id', asesorId)
          .eq('vigente', true)
          .order('fecha_calculo', ascending: false);

      setState(() {
        _preaprobados = (response as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _mostrarBorradores() async {
    final asesorId = await AsesorHelper.resolverAsesorIdActual();
    if (asesorId == null || !mounted) return;

    final borradores = await DatabaseHelper.instance.obtenerBorradores(asesorId);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _SolicitudBody.colorVerdeContenedor,
        title: const Text('Borradores guardados', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: borradores.isEmpty
              ? const Text('No hay borradores locales.', style: TextStyle(color: Colors.white70))
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: borradores.length,
                  separatorBuilder: (_, __) => const Divider(color: Colors.white24),
                  itemBuilder: (_, i) {
                    final b = borradores[i];
                    return ListTile(
                      title: Text(
                        b['cliente_nombre']?.toString() ?? 'Sin nombre',
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        'Paso ${(b['paso_actual'] ?? 0) + 1} · S/ ${b['monto_solicitado'] ?? 0}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        ref.read(solicitudBorradorProvider.notifier).state = b;
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ModuleScaffold(
      modulo: 'M5',
      titulo: 'Solicitudes',
      descripcion: 'Clientes preaprobados listos para solicitud formal',
      actions: [
        IconButton(
          tooltip: 'Borradores',
          onPressed: _mostrarBorradores,
          icon: const Icon(Icons.folder_open_rounded, color: Color(0xFF114D2C)),
        ),
      ],
      child: Container(
        color: _SolicitudBody.colorVerdeOscuro,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _SolicitudBody.colorAmarilloMibanco))
            : _error != null
                ? Center(child: Text(_error!, style: const TextStyle(color: Colors.white)))
                : _preaprobados.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No hay clientes preaprobados disponibles.\nComplete una pre-evaluación APTO primero.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _cargarPreaprobados,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _preaprobados.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = _preaprobados[index];
                            final cliente = item['clientes'] as Map<String, dynamic>? ?? {};
                            final dni = cliente['numero_documento']?.toString() ?? '';
                            final nombres =
                                '${cliente['nombres'] ?? ''} ${cliente['apellidos'] ?? ''}'.trim();

                            return Card(
                              color: _SolicitudBody.colorVerdeContenedor,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: _SolicitudBody.colorVerdeVivo,
                                  child: Icon(Icons.check_rounded, color: _SolicitudBody.colorVerdeOscuro),
                                ),
                                title: Text(nombres, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                  'DNI: $dni\nMonto preaprobado: S/ ${item['monto_maximo'] ?? '—'}',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                trailing: const Icon(Icons.arrow_forward_rounded, color: _SolicitudBody.colorAmarilloMibanco),
                                onTap: dni.isEmpty
                                    ? null
                                    : () {
                                        ref.read(solicitudPrecargaPaso1Provider.notifier).state = {
                                          'nombres': cliente['nombres'],
                                          'apellidos': cliente['apellidos'],
                                          'dni': dni,
                                          'documentoDni': dni,
                                          'telefono': cliente['telefono'],
                                          'direccion': cliente['direccion'],
                                          'fechaNacimiento': cliente['fecha_nacimiento'],
                                          'clienteId': cliente['id'],
                                        };
                                        ref.read(solicitudDniSeleccionadoProvider.notifier).state = dni;
                                      },
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}