import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart';

import '../../core/constants/mibanco_colors.dart';
import '../../core/navigation/operador_nav_provider.dart';
import '../../navigation/app_router.dart';
import '../../services/notificaciones_service.dart';
import '../../modules/m01_cartera/view/cartera_module_view.dart';
import '../../modules/m02_ruta/view/ruta_module_view.dart';
import '../../modules/m03_ficha_cliente/view/ficha_cliente_view.dart';
import '../../modules/m04_preevaluacion/view/preevaluacion_view.dart';
import '../../modules/m05_cliente_desertor/view/cliente_desertor_view.dart';
import '../../modules/m06_solicitud/view/solicitud_view.dart';
import '../../modules/m07_simulador/view/simulador_view.dart';
import '../../modules/m08_mis_solicitudes/view/mis_solicitudes_view.dart';
import '../../modules/m09_campanas/view/campanas_view.dart';
import '../../modules/m10_documentos/view/documentos_view.dart';
import '../../viewmodel/auth_oficial_viewmodel.dart';
import '../../viewmodel/mi_cartera_viewmodel.dart';
import '../widgets/operador_sidebar.dart';

/// Shell principal del rol Operador: dashboard + sidebar + IndexedStack (10 módulos).
class OperadorShellScreen extends ConsumerStatefulWidget {
  const OperadorShellScreen({super.key});

  @override
  ConsumerState<OperadorShellScreen> createState() =>
      _OperadorShellScreenState();
}

class _OperadorShellScreenState extends ConsumerState<OperadorShellScreen> {
  final _notifService = NotificacionesService();
  List<Map<String, dynamic>> _notificaciones = [];
  int _notifCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cargarCarteraInicial();
      _cargarNotificaciones();
      _suscribirDecisionesComite();
    });
  }

  void _suscribirDecisionesComite() {
    final authVM = context.read<AuthOficialViewModel>();
    final userId = authVM.usuarioActual?.id;
    if (userId == null) return;

    _notifService.suscribirCambiosSolicitud(
      authUserId: userId,
      onCambio: (notif) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: MibancoColors.green,
            duration: const Duration(seconds: 6),
            content: Text('${notif['titulo']}: ${notif['cuerpo']}'),
          ),
        );
        _cargarNotificaciones();
      },
    );
  }

  Future<void> _cargarNotificaciones() async {
    if (!mounted) return;
    final authVM = context.read<AuthOficialViewModel>();
    final userId = authVM.usuarioActual?.id;
    if (userId == null) return;
    final lista = await _notifService.obtenerAlertas(userId);
    if (!mounted) return;
    setState(() {
      _notificaciones = lista;
      _notifCount = lista.length;
    });
  }

  void _mostrarNotificaciones() {
    showModalBottomSheet(
      context: context,
      backgroundColor: MibancoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Alertas y Notificaciones',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            if (_notificaciones.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Sin alertas pendientes')),
              )
            else
              ..._notificaciones.map((n) {
                final titulo = n['origen'] == 'alerta'
                    ? n['mensaje']?.toString() ?? 'Alerta de cartera'
                    : n['titulo']?.toString() ?? 'Notificación';
                return ListTile(
                  leading: Icon(
                    n['origen'] == 'alerta'
                        ? Icons.warning_amber_rounded
                        : Icons.notifications_rounded,
                    color: MibancoColors.yellow,
                  ),
                  title: Text(titulo, style: const TextStyle(fontSize: 13)),
                  subtitle: n['origen'] == 'notificacion'
                      ? Text(
                          n['cuerpo']?.toString() ?? '',
                          style: const TextStyle(fontSize: 11),
                        )
                      : null,
                  onTap: () async {
                    await _notifService.marcarLeida(
                      n['id'].toString(),
                      n['origen'] as String,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    _cargarNotificaciones();
                  },
                );
              }),
          ],
        ),
      ),
    );
  }

  void _cargarCarteraInicial() {
    if (!mounted) return;
    final authVM = context.read<AuthOficialViewModel>();
    final carteraVM = context.read<MiCarteraViewModel>();
    final oficialId = authVM.usuarioActual?.id ?? '';

    if (oficialId.isNotEmpty &&
        !carteraVM.isLoading &&
        carteraVM.totalClientes == 0) {
      carteraVM.cargarCarteraDesdeServidor(oficialId);
    }
  }

  Future<void> _handleLogout() async {
    final authVM = context.read<AuthOficialViewModel>();
    final carteraVM = context.read<MiCarteraViewModel>();
    final pendingRequests = carteraVM.pendientesCount;

    if (pendingRequests > 0) {
      final confirmClose = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: MibancoColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: MibancoColors.yellow),
                  SizedBox(width: 10),
                  Text(
                    'Alertas Pendientes',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
              content: Text(
                'Tienes $pendingRequests visitas pendientes en tu hoja de ruta.\n'
                '¿Deseas cerrar sesión de todas formas?',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(
                    'CANCELAR',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    'CERRAR DE TODAS FORMAS',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ) ??
          false;

      if (!confirmClose) return;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: MibancoColors.yellow),
      ),
    );

    await authVM.logout();

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRouter.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = ref.watch(operadorNavProvider);
    final authVM = context.watch<AuthOficialViewModel>();
    final carteraVM = context.watch<MiCarteraViewModel>();

    final nombreLogueado = carteraVM.nombreAsesor != 'Cargando...' &&
            carteraVM.nombreAsesor != 'Sin conexión' &&
            !carteraVM.nombreAsesor.contains('Error')
        ? carteraVM.nombreAsesor
        : (authVM.usuarioActual?.nombre ?? 'Asesor Mi Banco');
    final rolLogueado = authVM.role;
    final oficialId = authVM.usuarioActual?.id ?? '';

    return Scaffold(
      backgroundColor: MibancoColors.listBg,
      drawer: OperadorSidebar(
        nombreUsuario: nombreLogueado,
        rolUsuario: rolLogueado,
        onLogout: _handleLogout,
      ),
      appBar: AppBar(
        backgroundColor: MibancoColors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_open_rounded, color: Colors.white, size: 28),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Fuerza de Ventas', style: TextStyle(fontSize: 12, color: Colors.white70)),
            Text(
              'OFICIAL: ${nombreLogueado.toUpperCase()}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_rounded, color: Colors.white),
                onPressed: _mostrarNotificaciones,
              ),
              if (_notifCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: MibancoColors.yellow,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_notifCount',
                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: [
          CarteraModuleView(oficialId: oficialId),
          RutaModuleView(oficialId: oficialId),
          FichaClienteView(oficialId: oficialId),
          const PreevaluacionView(),
          const ClienteDesertorView(),
          const SolicitudEntryView(),
          const SimuladorView(),
          const MisSolicitudesView(),
          const CampanasView(),
          const DocumentosView(),
        ],
      ),
    );
  }
}
