import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../../../core/navigation/documentos_flow_provider.dart';
import '../../../core/navigation/operador_nav_item.dart';
import '../../../core/navigation/operador_nav_provider.dart';
import '../../../view/widgets/module_scaffold.dart';
import '../../../viewmodel/auth_oficial_viewmodel.dart';
import '../repository/documentos_repository.dart';
import '../view/buro_consulta_view.dart';
import '../viewmodel/documentos_viewmodel.dart';

/// M10 — Documentos: lista de solicitudes guardadas + captura con cámara.
class DocumentosView extends ConsumerStatefulWidget {
  const DocumentosView({super.key});

  @override
  ConsumerState<DocumentosView> createState() => _DocumentosViewState();
}

class _DocumentosViewState extends ConsumerState<DocumentosView> {
  late final DocumentosViewModel _vm;
  String? _ultimaSolicitudId;

  @override
  void initState() {
    super.initState();
    _vm = DocumentosViewModel();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _sincronizarSolicitud(String? solicitudId, String? clienteNombre, String? expediente) {
    if (solicitudId != null && solicitudId.isNotEmpty) {
      if (_ultimaSolicitudId != solicitudId) {
        _ultimaSolicitudId = solicitudId;
        _vm.configurarSolicitud(
          solicitudId: solicitudId,
          clienteNombre: clienteNombre,
          numeroExpediente: expediente,
        );
      }
    } else {
      _ultimaSolicitudId = null;
      _vm.limpiarSolicitud();
    }
  }

  @override
  Widget build(BuildContext context) {
    final solicitudId = ref.watch(documentosSolicitudIdProvider);
    final clienteNombre = ref.watch(documentosClienteNombreProvider);
    final expediente = ref.watch(documentosExpedienteProvider);

    _sincronizarSolicitud(solicitudId, clienteNombre, expediente);

    return ChangeNotifierProvider.value(
      value: _vm,
      child: _DocumentosBody(
        onAbrirSolicitud: _abrirSolicitud,
        onVolverLista: _volverLista,
      ),
    );
  }

  void _abrirSolicitud({
    required String solicitudId,
    required String clienteNombre,
    required String expediente,
  }) {
    ref.read(documentosSolicitudIdProvider.notifier).state = solicitudId;
    ref.read(documentosClienteNombreProvider.notifier).state = clienteNombre;
    ref.read(documentosExpedienteProvider.notifier).state = expediente;
  }

  void _volverLista() {
    ref.read(documentosSolicitudIdProvider.notifier).state = null;
    ref.read(documentosClienteNombreProvider.notifier).state = null;
    ref.read(documentosExpedienteProvider.notifier).state = null;
    _ultimaSolicitudId = null;
    _vm.limpiarSolicitud();
    final userId = context.read<AuthOficialViewModel>().usuarioActual?.id ?? '';
    if (userId.isNotEmpty) {
      _vm.cargarSolicitudesPendientes(userId);
    }
  }
}

class _DocumentosBody extends StatefulWidget {
  const _DocumentosBody({
    required this.onAbrirSolicitud,
    required this.onVolverLista,
  });

  final void Function({
    required String solicitudId,
    required String clienteNombre,
    required String expediente,
  }) onAbrirSolicitud;
  final VoidCallback onVolverLista;

  @override
  State<_DocumentosBody> createState() => _DocumentosBodyState();
}

class _DocumentosBodyState extends State<_DocumentosBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargarLista());
  }

  void _cargarLista() {
    final userId = context.read<AuthOficialViewModel>().usuarioActual?.id ?? '';
    if (userId.isNotEmpty) {
      context.read<DocumentosViewModel>().cargarSolicitudesPendientes(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DocumentosViewModel>();

    if (vm.enModoCaptura && vm.solicitudId != null && vm.solicitudId!.isNotEmpty) {
      return _CapturaDocumentosView(
        vm: vm,
        onVolver: widget.onVolverLista,
      );
    }

    return ModuleScaffold(
      modulo: 'M10',
      titulo: 'Documentos del Expediente',
      descripcion: 'Solicitudes guardadas pendientes de documentación',
      child: vm.isLoading
          ? const Center(child: CircularProgressIndicator(color: MibancoColors.yellow))
          : vm.solicitudesPendientes.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No hay solicitudes guardadas pendientes de documentos.\n'
                      'Complete una solicitud y presione Guardar para registrar documentos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, height: 1.5),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: vm.solicitudesPendientes.length,
                  itemBuilder: (_, i) {
                    final sol = vm.solicitudesPendientes[i];
                    final cliente = sol['clientes'] as Map<String, dynamic>?;
                    final nombres = cliente?['nombres']?.toString() ?? '';
                    final apellidos = cliente?['apellidos']?.toString() ?? '';
                    final nombre = '$nombres $apellidos'.trim();
                    final docs = (sol['solicitudes_documento'] as List?)?.length ?? 0;

                    return Card(
                      color: MibancoColors.card,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: MibancoColors.dark,
                          child: Text(
                            nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                            style: const TextStyle(color: MibancoColors.yellow, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(
                          nombre.isNotEmpty ? nombre : 'Cliente',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Exp: ${sol['numero_expediente'] ?? '—'}\n'
                          'Monto: S/ ${sol['monto_solicitado']}\n'
                          'Documentos: $docs / ${TipoDocumento.values.length}',
                          style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.4),
                        ),
                        trailing: const Icon(Icons.camera_alt_rounded, color: MibancoColors.yellow),
                        onTap: () => widget.onAbrirSolicitud(
                          solicitudId: sol['id'].toString(),
                          clienteNombre: nombre,
                          expediente: sol['numero_expediente']?.toString() ?? '',
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _CapturaDocumentosView extends ConsumerWidget {
  const _CapturaDocumentosView({
    required this.vm,
    required this.onVolver,
  });

  final DocumentosViewModel vm;
  final VoidCallback onVolver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ModuleScaffold(
      modulo: 'M10',
      titulo: 'Captura de Documentos',
      descripcion: vm.clienteNombre ?? 'Expediente ${vm.numeroExpediente ?? ''}',
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onVolver,
              icon: const Icon(Icons.arrow_back_rounded, color: MibancoColors.yellow),
              label: const Text('Volver a solicitudes', style: TextStyle(color: MibancoColors.yellow)),
            ),
          ),
          if (vm.capturasConMiniatura.isNotEmpty) ...[
            SizedBox(
              height: 110,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: vm.capturasConMiniatura.length,
                itemBuilder: (_, i) {
                  final tipo = vm.capturasConMiniatura[i];
                  return GestureDetector(
                    onTap: () => _abrirVisor(context, vm, tipo),
                    child: Container(
                      width: 80,
                      margin: const EdgeInsets.only(right: 10),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: _miniatura(vm, tipo, 60),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tipo.etiqueta,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white54, fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: TipoDocumento.values.length,
              itemBuilder: (_, i) => _buildFilaDocumento(context, vm, TipoDocumento.values[i]),
            ),
          ),
          if (vm.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(vm.errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: MibancoColors.dark,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: vm.obligatoriosCompletos ? MibancoColors.yellow : Colors.white24,
                foregroundColor: const Color(0xFF0A3A20),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: vm.obligatoriosCompletos && !vm.isEnviando
                  ? () async {
                      if (vm.solicitudId == null) return;
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => BuroConsultaView(
                            solicitudId: vm.solicitudId!,
                            clienteNombre: vm.clienteNombre ?? 'Cliente',
                            numeroExpediente: vm.numeroExpediente ?? '',
                            onFinalizado: () {
                              onVolver();
                              ref
                                  .read(operadorNavProvider.notifier)
                                  .selectItem(OperadorNavItem.misSolicitudes);
                            },
                          ),
                        ),
                      );
                    }
                  : null,
              icon: vm.isEnviando
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.arrow_forward_rounded),
              label: Text(
                vm.obligatoriosCompletos
                    ? 'Guardar y continuar'
                    : 'Complete documentos obligatorios',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilaDocumento(BuildContext context, DocumentosViewModel vm, TipoDocumento tipo) {
    final estado = vm.estadoDe(tipo);
    final capturado = estado == EstadoDocumento.listo;

    Color colorEstado;
    String textoEstado;
    switch (estado) {
      case EstadoDocumento.listo:
        colorEstado = MibancoColors.green;
        textoEstado = 'LISTO';
      case EstadoDocumento.pendiente:
        colorEstado = Colors.white38;
        textoEstado = 'PENDIENTE';
      case EstadoDocumento.obligatorio:
        colorEstado = Colors.orangeAccent;
        textoEstado = 'OBLIGATORIO';
    }

    return Card(
      color: MibancoColors.card,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: capturado
                  ? _miniatura(vm, tipo, 48)
                  : Container(
                      width: 48,
                      height: 48,
                      color: MibancoColors.dark,
                      child: const Icon(Icons.image_outlined, color: Colors.white24),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tipo.etiqueta, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorEstado.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colorEstado.withValues(alpha: 0.5)),
                    ),
                    child: Text(textoEstado, style: TextStyle(color: colorEstado, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: vm.isLoading
                  ? null
                  : () async {
                      final ok = await vm.capturarDesdeCamara(tipo);
                      if (context.mounted && ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: MibancoColors.card2,
                            content: Text('${tipo.etiqueta} capturado'),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.camera_alt_rounded, color: MibancoColors.yellow),
              tooltip: 'Tomar foto',
            ),
            if (capturado)
              IconButton(
                onPressed: () => _abrirVisor(context, vm, tipo),
                icon: const Icon(Icons.visibility_rounded, color: MibancoColors.green),
              ),
          ],
        ),
      ),
    );
  }

  Widget _miniatura(DocumentosViewModel vm, TipoDocumento tipo, double size) {
    final local = vm.capturaDe(tipo);
    if (local != null) {
      return Image.memory(local, width: size, height: size, fit: BoxFit.cover);
    }
    final url = vm.urlDe(tipo);
    if (url != null) {
      return Image.network(url, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder(size));
    }
    return _placeholder(size);
  }

  Widget _placeholder(double size) => Container(
        width: size,
        height: size,
        color: MibancoColors.dark,
        child: const Icon(Icons.broken_image, color: Colors.white24, size: 20),
      );

  void _abrirVisor(BuildContext context, DocumentosViewModel vm, TipoDocumento tipo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _VisorDocumentoPage(vm: vm, tipo: tipo),
      ),
    );
  }
}

class _VisorDocumentoPage extends StatefulWidget {
  const _VisorDocumentoPage({required this.vm, required this.tipo});

  final DocumentosViewModel vm;
  final TipoDocumento tipo;

  @override
  State<_VisorDocumentoPage> createState() => _VisorDocumentoPageState();
}

class _VisorDocumentoPageState extends State<_VisorDocumentoPage> {
  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final tipo = widget.tipo;
    final local = vm.capturaDe(tipo);
    final url = vm.urlDe(tipo);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(tipo.etiqueta, style: const TextStyle(fontSize: 14)),
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5.0,
              child: Center(
                child: local != null
                    ? Image.memory(local, fit: BoxFit.contain)
                    : url != null
                        ? Image.network(url, fit: BoxFit.contain)
                        : const Text('Sin imagen', style: TextStyle(color: Colors.white54)),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: MibancoColors.dark,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await vm.capturarDesdeCamara(tipo);
                      if (mounted && ok) setState(() {});
                    },
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Retomar'),
                    style: OutlinedButton.styleFrom(foregroundColor: MibancoColors.yellow),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: MibancoColors.card,
                          title: const Text('Eliminar foto', style: TextStyle(color: Colors.white)),
                          content: Text(
                            '¿Eliminar la foto de ${tipo.etiqueta}?',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Eliminar', style: TextStyle(color: Colors.redAccent)),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await vm.eliminarCaptura(tipo);
                        if (mounted) Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Eliminar'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
