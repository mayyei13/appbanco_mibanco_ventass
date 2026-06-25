import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../core/navigation/solicitud_flow_provider.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../viewmodel/mis_solicitudes_viewmodel.dart';
import 'solicitud_detalle_view.dart';

/// M8/M9 — Mis Solicitudes: tablero por estado, indicadores HU-20 y detalle M9.
class MisSolicitudesView extends StatefulWidget {
  const MisSolicitudesView({super.key});

  @override
  State<MisSolicitudesView> createState() => _MisSolicitudesViewState();
}

class _MisSolicitudesViewState extends State<MisSolicitudesView> {
  late final MisSolicitudesViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = MisSolicitudesViewModel();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recargar());
  }

  Future<void> _recargar() async {
    final authId = Supabase.instance.client.auth.currentUser?.id ?? '';
    await _viewModel.cargarSolicitudes(authId);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MisSolicitudesViewModel>.value(
      value: _viewModel,
      child: const _MisSolicitudesBody(),
    );
  }
}

class _MisSolicitudesBody extends StatelessWidget {
  const _MisSolicitudesBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MisSolicitudesViewModel>();
    const verdeOscuro = Color(0xFF114D2C);

    return DefaultTabController(
      length: MisSolicitudesViewModel.tabLabels.length,
      child: ModuleScaffold(
        modulo: 'M8/M9',
        titulo: 'Mis Solicitudes',
        descripcion: 'Borradores · Enviadas · Comité · Aprobadas · Rechazadas',
        child: Column(
          children: [
            _IndicadoresHeader(indicadores: vm.indicadores),
            Container(
              color: verdeOscuro,
              child: TabBar(
                isScrollable: true,
                indicatorColor: MibancoColors.yellow,
                labelColor: MibancoColors.yellow,
                unselectedLabelColor: Colors.white70,
                onTap: vm.cambiarTab,
                tabs: MisSolicitudesViewModel.tabLabels.map((l) => Tab(text: l)).toList(),
              ),
            ),
            Expanded(
              child: Container(
                color: const Color(0xFFF3F4F6),
                child: vm.isLoading
                    ? const Center(child: CircularProgressIndicator(color: verdeOscuro))
                    : vm.semanasAgrupadas.isEmpty
                        ? _buildEmpty(vm.tabIndex)
                        : RefreshIndicator(
                            onRefresh: () async {
                              final authId =
                                  Supabase.instance.client.auth.currentUser?.id ?? '';
                              await vm.cargarSolicitudes(authId);
                            },
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: vm.semanasAgrupadas.length,
                              itemBuilder: (_, i) {
                                final semana = vm.semanasAgrupadas[i];
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Row(
                                        children: [
                                          Text(
                                            semana.etiqueta,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: verdeOscuro,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          ...semana.contadores.entries.map(
                                            (e) => Padding(
                                              padding: const EdgeInsets.only(right: 6),
                                              child: Chip(
                                                label: Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 10)),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...semana.solicitudes.map(
                                      (s) => _SolicitudCard(
                                        solicitud: s,
                                        mostrarEnviar: vm.tabIndex == 1,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(int tabIndex) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open_rounded, color: Colors.grey.shade500, size: 56),
          const SizedBox(height: 12),
          Text(
            'Sin solicitudes en "${MisSolicitudesViewModel.tabLabels[tabIndex]}"',
            style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _IndicadoresHeader extends StatelessWidget {
  const _IndicadoresHeader({required this.indicadores});

  final IndicadoresSolicitudes indicadores;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF114D2C),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _Indicador(label: 'Enviadas', valor: '${indicadores.totalEnviadas}'),
          _Indicador(label: 'Aprobadas', valor: '${indicadores.totalAprobadas}'),
          _Indicador(label: 'Desembolsadas', valor: '${indicadores.totalDesembolsadas}'),
          _Indicador(label: 'Monto mes', valor: 'S/ ${indicadores.montoMes.toStringAsFixed(0)}'),
        ],
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({required this.label, required this.valor});

  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(valor, style: const TextStyle(color: MibancoColors.yellow, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }
}

class _SolicitudCard extends ConsumerWidget {
  const _SolicitudCard({required this.solicitud, required this.mostrarEnviar});

  final Map<String, dynamic> solicitud;
  final bool mostrarEnviar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const verdeOscuro = Color(0xFF114D2C);
    final id = solicitud['id']?.toString() ?? '';
    final esLocal = solicitud['es_local'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: id.isEmpty
            ? null
            : () {
                if (esLocal) {
                  ref.read(solicitudBorradorProvider.notifier).state = solicitud;
                  ref.read(operadorNavProvider.notifier).selectItem(OperadorNavItem.solicitud);
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: context.read<MisSolicitudesViewModel>(),
                      child: SolicitudDetalleView(solicitudId: id),
                    ),
                  ),
                );
              },
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFE8F5E9),
            child: Icon(Icons.person_outline_rounded, color: verdeOscuro),
          ),
          title: Text(
            solicitud['cliente']?.toString() ?? 'Solicitud',
            style: const TextStyle(color: verdeOscuro, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            'Exp: ${solicitud['numero_expediente'] ?? '—'}\n'
            'Monto: S/ ${solicitud['monto'] ?? solicitud['monto_solicitado'] ?? '—'} · '
            'Estado: ${solicitud['estado'] ?? '—'}',
          ),
          trailing: mostrarEnviar
              ? ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeOscuro,
                    foregroundColor: MibancoColors.yellow,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  onPressed: () {
                    context.read<MisSolicitudesViewModel>().enviarAlComite(id);
                  },
                  child: const Text('Al comité', style: TextStyle(fontSize: 11)),
                )
              : const Icon(Icons.chevron_right_rounded, color: verdeOscuro),
        ),
      ),
    );
  }
}
