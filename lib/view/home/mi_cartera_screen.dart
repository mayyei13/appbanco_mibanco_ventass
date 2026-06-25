import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/mibanco_colors.dart';
import '../../model/cliente_cartera_model.dart';
import '../../viewmodel/mi_cartera_viewmodel.dart';

class MiCarteraScreen extends StatefulWidget {
  final String oficialId;

  const MiCarteraScreen({super.key, required this.oficialId});

  @override
  State<MiCarteraScreen> createState() => _MiCarteraScreenState();
}

class _MiCarteraScreenState extends State<MiCarteraScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<MiCarteraViewModel>();
      if (widget.oficialId.isNotEmpty &&
          !vm.isLoading &&
          vm.totalClientes == 0) {
        vm.cargarCarteraDesdeServidor(widget.oficialId);
      }
    });
  }

  Color _obtenerColorGestion(String tipo) {
    switch (tipo.toUpperCase()) {
      case 'RENOVACION':
        return const Color(0xFF007BFF);
      case 'AMPLIACION':
        return MibancoColors.green;
      case 'NUEVA_SOLICITUD':
      case 'NUEVA SOLICITUD':
        return const Color(0xFFFF8000);
      case 'RECUPERACION MORA':
        return Colors.redAccent;
      case 'DESERTOR':
        return Colors.purple;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MiCarteraViewModel>();

    return Container(
      color: MibancoColors.listBg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: viewModel.actualizarBusqueda,
                    style: const TextStyle(color: MibancoColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre o últimos 4 dígitos...',
                      hintStyle: const TextStyle(
                        color: MibancoColors.textSecondary,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(Icons.search, color: MibancoColors.green),
                      filled: true,
                      fillColor: MibancoColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => viewModel.refrescarCartera(widget.oficialId),
                  icon: const Icon(Icons.sync_rounded, color: MibancoColors.green),
                  style: IconButton.styleFrom(
                    backgroundColor: MibancoColors.surface,
                  ),
                ),
              ],
            ),
          ),
          _buildFilaFiltros(viewModel),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Última actualización: ${viewModel.ultimaActualizacion}',
                style: const TextStyle(
                  color: MibancoColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: viewModel.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: MibancoColors.green),
                  )
                : viewModel.clientes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'No se encontraron clientes asignados',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: MibancoColors.textSecondary),
                              ),
                              if (viewModel.errorCarga.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  viewModel.errorCarga,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: MibancoColors.green,
                        onRefresh: () =>
                            viewModel.refrescarCartera(widget.oficialId),
                        child: ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: viewModel.clientes.length,
                          onReorder: viewModel.reordenarElementosManual,
                          itemBuilder: (context, index) {
                            final cliente = viewModel.clientes[index];
                            return _buildTarjetaCliente(
                              context,
                              cliente,
                              viewModel,
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilaFiltros(MiCarteraViewModel viewModel) {
    const filtros = ['Todos', 'Renovaciones', 'Nuevas', 'En mora', 'Visitados'];
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filtros.length,
        itemBuilder: (context, index) {
          final item = filtros[index];
          final esActivo = viewModel.filtroActivo == item;
          return GestureDetector(
            onTap: () => viewModel.cambiarFiltro(item),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: esActivo ? MibancoColors.yellow : MibancoColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: esActivo
                      ? MibancoColors.yellow
                      : MibancoColors.green.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                item,
                style: TextStyle(
                  color: esActivo
                      ? MibancoColors.dark
                      : MibancoColors.textSecondary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTarjetaCliente(
    BuildContext context,
    ClienteCartera cliente,
    MiCarteraViewModel viewModel,
  ) {
    final visitado = cliente.estaVisitado;

    return Container(
      key: ValueKey(cliente.id),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: MibancoColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: visitado
              ? Colors.grey.shade300
              : MibancoColors.green.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        onTap: () => _mostrarPanelResultadoVisita(context, cliente, viewModel),
        title: Row(
          children: [
            Expanded(
              child: Text(
                cliente.nombre,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: visitado
                      ? MibancoColors.textSecondary
                      : MibancoColors.textPrimary,
                  fontSize: 15,
                ),
              ),
            ),
            if (visitado)
              const Icon(Icons.check_circle_rounded, color: MibancoColors.green, size: 20)
            else
              const Icon(Icons.drag_indicator_rounded, color: Colors.grey),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  'DNI: ${cliente.documentoCensurado}',
                  style: const TextStyle(
                    color: MibancoColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'S/ ${cliente.montoCredito.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: MibancoColors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _obtenerColorGestion(cliente.tipoGestion),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    cliente.tipoGestion,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _PrioridadChip(prioridad: cliente.nivelPrioridad),
                if (visitado && cliente.resultadoVisita != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cliente.resultadoVisita!,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarPanelResultadoVisita(
    BuildContext context,
    ClienteCartera cliente,
    MiCarteraViewModel viewModel,
  ) {
    String? estadoSeleccionado = cliente.resultadoVisita;
    final obsController =
        TextEditingController(text: cliente.observacionVisita);
    const opciones = ['Visitado', 'No encontrado', 'Reagendar', 'Negocio cerrado'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: MibancoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Registrar Gestión: ${cliente.nombre}',
                    style: const TextStyle(
                      color: MibancoColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 8,
                    children: opciones.map((opc) {
                      final seleccionado = estadoSeleccionado == opc;
                      return ChoiceChip(
                        label: Text(opc),
                        selected: seleccionado,
                        selectedColor: MibancoColors.yellow,
                        onSelected: (_) {
                          setModalState(() => estadoSeleccionado = opc);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: obsController,
                    maxLength: 200,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Observación de la visita (máx. 200 caracteres)',
                      filled: true,
                      fillColor: MibancoColors.listBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (cliente.estaVisitado)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await viewModel.rehacerVisita(cliente.id);
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'Visita restaurada. Estado: Pendiente.'
                                    : 'No se pudo restaurar la visita.'),
                                backgroundColor:
                                    ok ? MibancoColors.green : Colors.redAccent,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Rehacer — volver a Visitar'),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MibancoColors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        if (estadoSeleccionado == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Seleccione un resultado de visita.'),
                            ),
                          );
                          return;
                        }

                        final exito = await viewModel.registrarResultadoVisita(
                          idCliente: cliente.id,
                          resultado: estadoSeleccionado!,
                          observacion: obsController.text,
                        );

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(exito
                                  ? 'Gestión guardada correctamente.'
                                  : 'No se pudo guardar. Intente nuevamente.'),
                              backgroundColor:
                                  exito ? MibancoColors.green : Colors.redAccent,
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'CONFIRMAR GESTIÓN',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PrioridadChip extends StatelessWidget {
  const _PrioridadChip({required this.prioridad});

  final String prioridad;

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (prioridad) {
      case 'ALTA':
        color = Colors.red;
        break;
      case 'MEDIA':
        color = Colors.amber.shade700;
        break;
      default:
        color = MibancoColors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        'P: $prioridad',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
