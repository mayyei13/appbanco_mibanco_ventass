import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../core/navigation/solicitud_flow_provider.dart';
import '../../../model/cliente_cartera_model.dart';
import '../../../viewmodel/mi_cartera_viewmodel.dart';
import '../viewmodel/ficha_cliente_viewmodel.dart';

class FichaClienteView extends StatelessWidget {
  const FichaClienteView({super.key, required this.oficialId});

  final String oficialId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => FichaClienteViewModel(),
      child: _FichaClienteBody(oficialId: oficialId),
    );
  }
}

class _FichaClienteBody extends ConsumerStatefulWidget {
  const _FichaClienteBody({required this.oficialId});

  final String oficialId;

  @override
  ConsumerState<_FichaClienteBody> createState() => _FichaClienteBodyState();
}

class _FichaClienteBodyState extends ConsumerState<_FichaClienteBody> {
  ClienteCartera? _seleccionado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _abrirClienteDesdeRuta());
  }

  void _abrirClienteDesdeRuta() {
    final clienteId = ref.read(fichaClienteIdProvider);
    if (clienteId == null) return;

    final carteraVM = context.read<MiCarteraViewModel>();
    final fichaVM = context.read<FichaClienteViewModel>();
    final cliente = carteraVM.clientes
        .where((c) => c.clienteId == clienteId)
        .firstOrNull;

    if (cliente != null) {
      setState(() => _seleccionado = cliente);
      fichaVM.cargarFicha(cliente.clienteId);
    } else {
      fichaVM.cargarFicha(clienteId);
      setState(() => _seleccionado = ClienteCartera(
        id: '',
        clienteId: clienteId,
        nombre: 'Cliente',
        documento: '',
        tipoGestion: '',
        montoCredito: 0,
        scorePrioridad: 0,
      ));
    }
    ref.read(fichaClienteIdProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(fichaClienteIdProvider, (prev, next) {
      if (next != null) _abrirClienteDesdeRuta();
    });

    final carteraVM = context.watch<MiCarteraViewModel>();
    final fichaVM = context.watch<FichaClienteViewModel>();

    if (_seleccionado == null) {
      return _ListaClientesDia(
        clientes: carteraVM.clientes,
        isLoading: carteraVM.isLoading,
        onSeleccionar: (c) async {
          setState(() => _seleccionado = c);
          await fichaVM.cargarFicha(c.clienteId);
        },
        onRefrescar: () => carteraVM.refrescarCartera(widget.oficialId),
      );
    }

    return _FichaDetalle(
      cliente: _seleccionado!,
      viewModel: fichaVM,
      oficialId: widget.oficialId,
      onVolver: () {
        fichaVM.limpiar();
        setState(() => _seleccionado = null);
      },
    );
  }
}

class _ListaClientesDia extends StatelessWidget {
  const _ListaClientesDia({
    required this.clientes,
    required this.isLoading,
    required this.onSeleccionar,
    required this.onRefrescar,
  });

  final List<ClienteCartera> clientes;
  final bool isLoading;
  final ValueChanged<ClienteCartera> onSeleccionar;
  final VoidCallback onRefrescar;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MibancoColors.listBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: MibancoColors.surface,
            child: const Text(
              'Seleccione un cliente de su cartera del día',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: MibancoColors.textPrimary),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator(color: MibancoColors.green))
                : clientes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Sin clientes asignados hoy'),
                            TextButton(onPressed: onRefrescar, child: const Text('Actualizar')),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: clientes.length,
                        itemBuilder: (_, i) {
                          final c = clientes[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _colorSbs(c.calificacionSbs).withValues(alpha: 0.2),
                                child: Text(
                                  c.nombre.isNotEmpty ? c.nombre[0].toUpperCase() : '?',
                                  style: TextStyle(color: _colorSbs(c.calificacionSbs)),
                                ),
                              ),
                              title: Text(c.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${c.tipoGestion} · S/ ${c.montoCredito.toStringAsFixed(0)}'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => onSeleccionar(c),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FichaDetalle extends ConsumerWidget {
  const _FichaDetalle({
    required this.cliente,
    required this.viewModel,
    required this.oficialId,
    required this.onVolver,
  });

  final ClienteCartera cliente;
  final FichaClienteViewModel viewModel;
  final String oficialId;
  final VoidCallback onVolver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ficha = viewModel.ficha;
    final colorSbs = _colorSbs(ficha?['calificacion_sbs']?.toString() ?? cliente.calificacionSbs);

    if (viewModel.isLoading || ficha == null) {
      return Container(
        color: MibancoColors.listBg,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: MibancoColors.green),
              SizedBox(height: 16),
              Text('Consultando ficha extendida en tiempo real...', 
                style: TextStyle(color: MibancoColors.textSecondary, fontSize: 13, decoration: TextDecoration.none)
              )
            ],
          ),
        ),
      );
    }

    final sbs = ficha['calificacion_sbs']?.toString() ?? cliente.calificacionSbs;

    return Container(
      color: colorSbs.withValues(alpha: 0.06),
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: colorSbs,
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: onVolver,
            ),
            title: Text(ficha['nombre_completo']?.toString() ?? cliente.nombre, style: const TextStyle(fontSize: 16)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SeccionCard(
                    titulo: 'Encabezado del Cliente',
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: colorSbs.withValues(alpha: 0.2),
                          child: Text(
                            cliente.nombre.isNotEmpty ? cliente.nombre.substring(0, 1).toUpperCase() : '?',
                            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: colorSbs),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ficha['nombre_completo']?.toString() ?? cliente.nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              Text('DNI: ${ficha['documento'] ?? ficha['numero_documento'] ?? cliente.documento}'),
                              _SbsBadge(calificacion: sbs),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _SeccionCard(
                    titulo: 'Contacto y Negocio',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _InfoRow('Dirección', ficha['direccion']?.toString() ?? cliente.direccion),
                        _InfoRow('Teléfono', ficha['telefono']?.toString() ?? cliente.telefono),
                        _InfoRow('Tipo negocio', ficha['tipo_negocio']?.toString() ?? cliente.tipoNegocio),
                        _InfoRow('Nombre negocio', ficha['nombre_negocio']?.toString() ?? cliente.nombreNegocio),
                        _InfoRow('Antigüedad', '${ficha['antiguedad_negocio_meses'] ?? cliente.antiguedadNegocioMeses} meses'),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: MibancoColors.green, foregroundColor: Colors.white),
                            onPressed: () => _llamar(ficha['telefono']?.toString() ?? cliente.telefono),
                            icon: const Icon(Icons.phone_rounded),
                            label: const Text('Llamar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _SeccionCard(
                    titulo: 'Posición en el Sistema',
                    child: _buildPosicion(ficha),
                  ),
                  _SeccionCard(
                    titulo: 'Historial Crediticio',
                    child: _buildHistorial(ficha),
                  ),
                  _SeccionCard(
                    titulo: 'Comportamiento de Pagos',
                    child: viewModel.sinPagosRegistrados
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Aún no hay pagos registrados.',
                              style: TextStyle(color: MibancoColors.textSecondary),
                            ),
                          )
                        : Column(
                            children: [
                              SizedBox(
                                height: 140,
                                child: _GraficoPagosReal(meses: viewModel.mesesGrafico),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _IndicadorMini(
                                    label: 'Puntualidad',
                                    value: '${viewModel.porcentajePuntual.toStringAsFixed(1)}%',
                                  ),
                                  _IndicadorMini(
                                    label: 'Promedio Mora',
                                    value: '${viewModel.diasPromedioMora.toStringAsFixed(1)} días',
                                  ),
                                  _IndicadorMini(
                                    label: 'Total Pagado',
                                    value: 'S/ ${viewModel.montoTotalPagado.toStringAsFixed(0)}',
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                  _SeccionCard(
                    titulo: 'Oferta Vigente',
                    child: _buildOferta(context, ref, ficha, cliente.clienteId),
                  ),
                  _SeccionCard(
                    titulo: 'Acciones de Campo',
                    child: _AccionesCampo(
                      cliente: cliente,
                      oficialId: oficialId,
                      fichaViewModel: viewModel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPosicion(Map<String, dynamic> data) {
    final buroList = data['consultas_buro'] as List<dynamic>? ?? [];
    final buro = buroList.isNotEmpty
        ? Map<String, dynamic>.from(buroList.first as Map)
        : <String, dynamic>{};

    final deudaTotal =
        (buro['deuda_total_pen'] as num?)?.toDouble() ?? 0.0;

    final creditos = (data['cr_creditos'] as List<dynamic>? ??
            data['creditos'] as List<dynamic>? ??
            [])
        .cast<Map<String, dynamic>>();

    var cuotasPagadas = 0;
    var cuotasTotales = 0;
    var diasMoraMax = 0;

    for (final c in creditos) {
      cuotasPagadas += (c['cuotas_pagadas'] as num?)?.toInt() ?? 0;
      cuotasTotales += (c['cuotas_total'] as num?)?.toInt() ?? 0;
      final dias = (c['dias_mora'] as num?)?.toInt() ?? 0;
      if (dias > diasMoraMax) diasMoraMax = dias;
    }

    return Column(
      children: [
        _InfoRow('Deuda Total Sistema', 'S/ ${deudaTotal.toStringAsFixed(2)}'),
        _InfoRow('Cuotas pagadas', '$cuotasPagadas de $cuotasTotales'),
        _InfoRow('Días de mora (máx.)', '$diasMoraMax días'),
        _InfoRow(
          'Ubicación GPS',
          '${data['lat'] ?? '-'}, ${data['lng'] ?? '-'}',
        ),
      ],
    );
  }

  Widget _buildHistorial(Map<String, dynamic> data) {
    final creditosRaw = (data['cr_creditos'] as List<dynamic>? ??
        data['creditos'] as List<dynamic>? ??
        []);

    if (creditosRaw.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8.0),
        child: Text('Sin historial crediticio registrado en el sistema.', style: TextStyle(color: MibancoColors.textSecondary)),
      );
    }

    return Column(
      children: creditosRaw.take(5).map((cred) {
        final c = Map<String, dynamic>.from(cred as Map);
        final monto = (c['monto_desembolsado'] as num?)?.toDouble() ?? 0;
        final plazo = (c['cuotas_total'] as num?)?.toInt() ?? 0;
        final tasa = (c['tea'] as num?)?.toDouble() ?? 0;
        final estado = c['estado']?.toString() ?? 'Desconocido';
        final pagadas = (c['cuotas_pagadas'] as num?)?.toInt() ?? 0;
        final totales = (c['cuotas_total'] as num?)?.toInt() ?? 0;
        final puntualidad = totales > 0
            ? '${(pagadas / totales * 100).toStringAsFixed(0)}%'
            : '100%';

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200)
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Monto: S/ ${monto.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: MibancoColors.textPrimary)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: estado.toLowerCase() == 'vigente' ? Colors.green.shade50 : Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(6)
                    ),
                    child: Text(estado, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: estado.toLowerCase() == 'vigente' ? Colors.green.shade700 : Colors.amber.shade800)),
                  )
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Plazo: $plazo cuotas', style: const TextStyle(fontSize: 12, color: MibancoColors.textSecondary)),
                  Text('TEA referencial: $tasa%', style: const TextStyle(fontSize: 12, color: MibancoColors.textSecondary)),
                  Text('Puntualidad: $puntualidad', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: MibancoColors.green)),
                ],
              )
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOferta(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> data,
    String clienteId,
  ) {
    final List<Map<String, dynamic>> ofertas = (data['creditos_preaprobados'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .where((o) => o['vigente'] == true)
            .toList() ?? [];

    if (ofertas.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sin oferta vigente evaluada en este momento.', style: TextStyle(color: MibancoColors.textSecondary)),
          const SizedBox(height: 12),
          viewModel.isCalculandoOferta 
            ? const Center(child: CircularProgressIndicator(color: MibancoColors.green))
            : OutlinedButton(
                onPressed: () => viewModel.generarNuevaSolicitudScoring(clienteId),
                child: const Text('Iniciar solicitud nueva'),
              ),
        ],
      );
    }

    ofertas.sort((a, b) => (b['score_confianza'] ?? 0).compareTo(a['score_confianza'] ?? 0));
    final mejor = ofertas.first;
    final confianza = (mejor['score_confianza'] ?? 0) as int;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MibancoColors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MibancoColors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('S/ ${(mejor['monto_maximo'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: MibancoColors.green)),
          const SizedBox(height: 4),
          Text('Plazo sugerido: ${mejor['plazo_sugerido_meses']} meses', style: const TextStyle(fontWeight: FontWeight.w500)),
          Text('TEA referencial: ${mejor['tea_referencial'] ?? mejor['tasa_tea_referencial']}%'),
          Text('Fecha vencimiento: ${mejor['fecha_vencimiento']}'),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: confianza / 100, backgroundColor: Colors.grey.shade200, color: MibancoColors.green),
          const SizedBox(height: 4),
          Text('Score de Confianza: $confianza%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Row(
            children: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: MibancoColors.green),
                onPressed: () {
                  ref.read(solicitudPrecargaPaso1Provider.notifier).state = {
                    'nombres': data['nombres'],
                    'apellidos': data['apellidos'],
                    'dni': data['numero_documento'] ?? data['documento'],
                    'documentoDni': data['numero_documento'] ?? data['documento'],
                    'telefono': data['telefono'],
                    'direccion': data['direccion'],
                    'fechaNacimiento': data['fecha_nacimiento'],
                    'clienteId': clienteId,
                    'tipoNegocio': data['tipo_negocio'],
                    'nombreNegocio': data['nombre_negocio'],
                  };
                  ref.read(solicitudPrecargaSimuladorProvider.notifier).state = {
                    'monto': mejor['monto_maximo'],
                    'plazoMeses': mejor['plazo_sugerido_meses'],
                    'tea': mejor['tea_referencial'],
                    'dni': data['numero_documento'] ?? data['documento'],
                  };
                  ref.read(solicitudDniSeleccionadoProvider.notifier).state =
                      data['numero_documento']?.toString() ??
                          data['documento']?.toString();
                  ref.read(operadorNavProvider.notifier).selectItem(OperadorNavItem.solicitud);
                },
                child: const Text('Usar esta oferta', style: TextStyle(color: Colors.white)),
              ),
              const Spacer(),
              if (!viewModel.isCalculandoOferta)
                TextButton(
                  onPressed: () => viewModel.generarNuevaSolicitudScoring(clienteId),
                  child: const Text('Recalcular Scoring'),
                )
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _llamar(String telefono) async {
    final uri = Uri.parse('tel:$telefono');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}

class _SeccionCard extends StatelessWidget {
  const _SeccionCard({required this.titulo, required this.child});
  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const Divider(),
          child,
        ]),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 155, child: Text(label, style: const TextStyle(color: MibancoColors.textSecondary))),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, color: MibancoColors.textPrimary))),
      ]),
    );
  }
}

class _IndicadorMini extends StatelessWidget {
  const _IndicadorMini({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: MibancoColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: MibancoColors.textPrimary)),
      ],
    );
  }
}

class _SbsBadge extends StatelessWidget {
  const _SbsBadge({required this.calificacion});
  final String calificacion;

  @override
  Widget build(BuildContext context) {
    final color = _colorSbs(calificacion);
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8), border: Border.all(color: color)),
      child: Text('SBS: $calificacion', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}

class _GraficoPagosReal extends StatelessWidget {
  const _GraficoPagosReal({required this.meses});
  final List<Map<String, dynamic>> meses;

  @override
  Widget build(BuildContext context) {
    if (meses.isEmpty) return const SizedBox();

    return BarChart(
      BarChartData(
        maxY: 100,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final index = v.toInt();
                if (index >= 0 && index < meses.length) {
                  return Text(meses[index]['mes'], style: const TextStyle(fontSize: 9));
                }
                return const Text('');
              },
            ),
          ),
        ),
        barGroups: List.generate(
          meses.length,
          (i) {
            final estado = meses[i]['estado'];
            final Color colorBarra = switch (estado) {
              'P' => MibancoColors.green,
              'M' => Colors.red,
              _ => Colors.grey.shade400,
            };

            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: meses[i]['value'] ?? 15.0,
                  color: colorBarra,
                  width: 11,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

Color _colorSbs(String calificacion) {
  switch (calificacion.toLowerCase().trim()) {
    case 'normal':
      return MibancoColors.green;
    case 'cpp':
      return MibancoColors.yellow;
    case 'deficiente':
      return Colors.orange;
    case 'dudoso':
      return Colors.red;
    case 'pérdida':
    case 'perdida':
      return const Color(0xFF424242);
    default:
      return MibancoColors.green;
  }
}

class _AccionesCampo extends StatelessWidget {
  const _AccionesCampo({
    required this.cliente,
    required this.oficialId,
    required this.fichaViewModel,
  });

  final ClienteCartera cliente;
  final String oficialId;
  final FichaClienteViewModel fichaViewModel;

  Future<void> _guardarUbicacion(
    BuildContext context, {
    required double latitud,
    required double longitud,
  }) async {
    final ok = await fichaViewModel.actualizarUbicacion(
      clienteId: cliente.clienteId,
      latitud: latitud,
      longitud: longitud,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Ubicación actualizada: $latitud, $longitud'
                : 'Error al actualizar ubicación',
          ),
          backgroundColor: ok ? MibancoColors.green : Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _mostrarDialogoUbicacionManual(BuildContext context) async {
    final latCtrl = TextEditingController(
      text: fichaViewModel.ficha?['lat']?.toString() ?? '',
    );
    final lngCtrl = TextEditingController(
      text: fichaViewModel.ficha?['lng']?.toString() ?? '',
    );

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubicación manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: latCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: const InputDecoration(labelText: 'Latitud'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: lngCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: const InputDecoration(labelText: 'Longitud'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    final lat = double.tryParse(latCtrl.text.trim());
    final lng = double.tryParse(lngCtrl.text.trim());
    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingrese coordenadas válidas'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await _guardarUbicacion(context, latitud: lat, longitud: lng);
  }

  @override
  Widget build(BuildContext context) {
    final carteraVM = context.read<MiCarteraViewModel>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Registrar resultado de visita',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['Visitado', 'No encontrado', 'Reprogramado', 'Negocio cerrado']
              .map((opc) => ActionChip(
                    label: Text(opc),
                    onPressed: () async {
                      final ok = await carteraVM.registrarResultadoVisita(
                        idCliente: cliente.id,
                        resultado: opc,
                        observacion: '',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? 'Resultado registrado: $opc'
                                : 'No se pudo registrar'),
                            backgroundColor:
                                ok ? MibancoColors.green : Colors.redAccent,
                          ),
                        );
                      }
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () async {
              final pos = await Geolocator.getCurrentPosition(
                locationSettings:
                    const LocationSettings(accuracy: LocationAccuracy.high),
              );
              await _guardarUbicacion(
                context,
                latitud: pos.latitude,
                longitud: pos.longitude,
              );
              await carteraVM.actualizarUbicacionNegocio(
                clienteId: cliente.clienteId,
                latitud: pos.latitude,
                longitud: pos.longitude,
              );
            },
            icon: const Icon(Icons.my_location_rounded),
            label: const Text('Registrar ubicación GPS'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _mostrarDialogoUbicacionManual(context),
            icon: const Icon(Icons.edit_location_alt_rounded),
            label: const Text('Ingresar ubicación manualmente'),
          ),
        ),
      ],
    );
  }
}