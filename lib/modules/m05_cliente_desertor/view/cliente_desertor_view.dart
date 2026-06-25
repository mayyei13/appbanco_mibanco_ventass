import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../../../viewmodel/auth_oficial_viewmodel.dart';
import '../viewmodel/cliente_desertor_viewmodel.dart';

const Color kMibancoBg = Color(0xFF0F172A);
const Color kMibancoCard = Color(0xFF1E293B);
const Color kMibancoAmarillo = Color(0xFFFFD200);
const Color kMibancoVerde = Color(0xFF4ADE80);

class ClienteDesertorView extends StatefulWidget {
  const ClienteDesertorView({super.key});

  @override
  State<ClienteDesertorView> createState() => _ClienteDesertorViewState();
}

class _ClienteDesertorViewState extends State<ClienteDesertorView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final userId = context.read<AuthOficialViewModel>().usuarioActual?.id ?? '';
      if (userId.isNotEmpty) {
        final vm = context.read<ClienteDesertorViewModel>();
        await vm.cargarDesertores(userId);
        vm.abrirFormularioInmediato();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ClienteDesertorViewModel>();

    return ModuleScaffold(
      modulo: 'M5',
      titulo: 'Registro de Cliente Desertor',
      descripcion: 'RF-42: Motivo de deserción y probabilidad de retorno',
      child: Container(
        color: kMibancoBg,
        child: vm.isLoading
            ? const Center(child: CircularProgressIndicator(color: kMibancoAmarillo))
            : ListView(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                children: [
                  if (vm.desertores.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'No hay clientes desertores asignados hoy. Complete el formulario cuando haya asignación en cartera.',
                        style: TextStyle(color: Colors.white54, height: 1.4),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  _buildFormularioRegistro(vm),
                ],
              ),
      ),
    );
  }

  String _nombreCliente(Map<String, dynamic> item) {
    final cliente = item['clientes'] as Map<String, dynamic>? ?? {};
    final nombres = cliente['nombres']?.toString() ?? '';
    final apellidos = cliente['apellidos']?.toString() ?? '';
    return '$nombres $apellidos'.trim();
  }

  Widget _buildFormularioRegistro(ClienteDesertorViewModel vm) {
    final seleccionado = vm.clienteSeleccionado;
    final cliente = seleccionado?['clientes'] as Map<String, dynamic>? ?? {};
    final nombreCompleto = _nombreCliente(seleccionado ?? {});

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kMibancoCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kMibancoAmarillo.withValues(alpha: 0.2), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cliente asignado *',
            style: TextStyle(color: kMibancoVerde, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: vm.desertores.isEmpty ? null : seleccionado?['id']?.toString(),
            dropdownColor: kMibancoCard,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: _inputDecoration('Seleccione el cliente desertor'),
            items: vm.desertores.map((item) {
              final id = item['id'].toString();
              final nombre = _nombreCliente(item);
              final doc = (item['clientes'] as Map?)?['numero_documento']?.toString() ?? '';
              return DropdownMenuItem(
                value: id,
                child: Text('$nombre — DNI $doc'),
              );
            }).toList(),
            onChanged: (id) {
              if (id == null) return;
              final item = vm.desertores.firstWhere((e) => e['id'].toString() == id);
              vm.seleccionarCliente(item);
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.account_circle_outlined, color: kMibancoAmarillo, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  nombreCompleto.isNotEmpty ? nombreCompleto.toUpperCase() : 'CLIENTE',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          if (cliente['tipo_negocio'] != null) ...[
            const SizedBox(height: 4),
            Text(
              'Negocio: ${cliente['tipo_negocio']}',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Colors.white12, thickness: 1),
          ),
          const Text(
            'Motivo de Deserción *',
            style: TextStyle(color: kMibancoVerde, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: vm.motivoSeleccionado,
            dropdownColor: kMibancoCard,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: _inputDecoration('Seleccione el motivo de salida'),
            items: vm.motivosDisponibles
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: vm.seleccionarMotivo,
          ),
          const SizedBox(height: 16),
          const Text(
            'Institución a la que migró (Si se conoce)',
            style: TextStyle(color: kMibancoVerde, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: vm.institucionMigrada,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: _inputDecoration('Ejm: Caja Huancayo, BCP, Compartamos'),
            onChanged: (v) => vm.institucionMigrada = v,
          ),
          const SizedBox(height: 16),
          const Text(
            'Probabilidad de Retorno *',
            style: TextStyle(color: kMibancoVerde, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: vm.probabilidadesDisponibles.map((p) {
              final isSelected = vm.probabilidadRetorno == p;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected ? kMibancoAmarillo : Colors.white10,
                      foregroundColor: isSelected ? const Color(0xFF0F172A) : Colors.white70,
                      elevation: isSelected ? 4 : 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: isSelected ? kMibancoAmarillo : Colors.transparent),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => vm.seleccionarProbabilidad(p),
                    child: Text(
                      p,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text(
            'Observaciones libres',
            style: TextStyle(color: kMibancoVerde, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: vm.observaciones,
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: _inputDecoration('Detalles obtenidos en la visita de campo...'),
            onChanged: (v) => vm.observaciones = v,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kMibancoAmarillo,
                foregroundColor: const Color(0xFF0F172A),
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: (vm.motivoSeleccionado == null || vm.isSaving || seleccionado == null)
                  ? null
                  : () async {
                      final ok = await vm.guardarRegistro();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: ok ? kMibancoVerde : Colors.redAccent,
                            behavior: SnackBarBehavior.floating,
                            content: Text(
                              ok
                                  ? 'Cliente desertor registrado correctamente'
                                  : 'Error al procesar el guardado remoto.',
                              style: TextStyle(
                                color: ok ? const Color(0xFF0F172A) : Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }
                    },
              icon: vm.isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF0F172A)),
                    )
                  : const Icon(Icons.cloud_upload_outlined, size: 22),
              label: const Text(
                'REGISTRAR CLIENTE DESERTOR',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
      filled: true,
      fillColor: kMibancoBg,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kMibancoVerde, width: 1.5),
      ),
    );
  }
}

class _EmptyPlaceholder extends StatelessWidget {
  const _EmptyPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.person_off_outlined, color: kMibancoAmarillo, size: 56),
            SizedBox(height: 14),
            Text(
              'No hay clientes desertores asignados en su cartera diaria de hoy.\n'
              'Verifique registros en cartera_diaria con tipo_gestion = DESERTOR.',
              style: TextStyle(color: Colors.white54, fontSize: 14, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
