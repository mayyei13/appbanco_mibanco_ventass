import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import '../viewmodel/auth_oficial_viewmodel.dart';
import 'cartera_page.dart';
import 'cobranza_page.dart';
import 'dashboard_desempeno_page.dart';
import 'evaluacion_page.dart';
import 'login_web.dart';
import 'reportes_page.dart';
import 'solicitudes_page.dart';

enum WebSection { home, cartera, solicitudes, evaluacion, cobranza, reporte }

class DashboardWebPage extends StatefulWidget {
  const DashboardWebPage({super.key});

  @override
  State<DashboardWebPage> createState() => _DashboardWebPageState();
}

class _DashboardWebPageState extends State<DashboardWebPage> {
  WebSection _section = WebSection.home;

  @override
  Widget build(BuildContext context) {
    final title = switch (_section) {
      WebSection.home => 'Home',
      WebSection.cartera => 'Cartera',
      WebSection.solicitudes => 'Solicitudes',
      WebSection.evaluacion => 'Evaluacion',
      WebSection.cobranza => 'Cobranza',
      WebSection.reporte => 'Reporte',
    };

    return Scaffold(
      backgroundColor: MibancoColors.listBg,
      body: Row(
        children: [
          _Sidebar(
            selected: _section,
            onSelected: (section) => setState(() => _section = section),
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(title: title),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: switch (_section) {
                      WebSection.home => const DashboardDesempenoPage(),
                      WebSection.cartera => const CarteraPage(),
                      WebSection.solicitudes => const SolicitudesPage(),
                      WebSection.evaluacion => const EvaluacionPage(),
                      WebSection.cobranza => const CobranzaPage(),
                      WebSection.reporte => const ReportesPage(),
                    },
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

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selected, required this.onSelected});

  final WebSection selected;
  final ValueChanged<WebSection> onSelected;

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthOficialViewModel>();

    return Container(
      width: 280,
      color: MibancoColors.dark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 148,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(color: MibancoColors.green),
            child: Image.asset(
              'assets/logo_mibanco.png',
              height: 64,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.account_balance,
                color: Colors.white,
                size: 56,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(
              authVM.role,
              style: const TextStyle(
                color: MibancoColors.yellow,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _NavTile(
            icon: Icons.home_rounded,
            label: 'Home',
            selected: selected == WebSection.home,
            onTap: () => onSelected(WebSection.home),
          ),
          _NavTile(
            icon: Icons.people_alt_rounded,
            label: 'Cartera',
            selected: selected == WebSection.cartera,
            onTap: () => onSelected(WebSection.cartera),
          ),
          _NavTile(
            icon: Icons.assignment_rounded,
            label: 'Solicitudes',
            selected: selected == WebSection.solicitudes,
            onTap: () => onSelected(WebSection.solicitudes),
          ),
          _NavTile(
            icon: Icons.fact_check_rounded,
            label: 'Evaluacion',
            selected: selected == WebSection.evaluacion,
            onTap: () => onSelected(WebSection.evaluacion),
          ),
          _NavTile(
            icon: Icons.payments_rounded,
            label: 'Cobranza',
            selected: selected == WebSection.cobranza,
            onTap: () => onSelected(WebSection.cobranza),
          ),
          _NavTile(
            icon: Icons.bar_chart_rounded,
            label: 'Reporte',
            selected: selected == WebSection.reporte,
            onTap: () => onSelected(WebSection.reporte),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: () async {
                await context.read<AuthOficialViewModel>().logout();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginWebPage()),
                  (_) => false,
                );
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesion'),
              style: OutlinedButton.styleFrom(
                foregroundColor: MibancoColors.yellow,
                side: const BorderSide(color: MibancoColors.yellow),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: selected ? MibancoColors.green : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: selected ? Colors.white : Colors.white70),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthOficialViewModel>();

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: MibancoColors.surface,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: MibancoColors.dark,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          const Icon(Icons.verified_user_outlined, color: MibancoColors.green),
          const SizedBox(width: 10),
          Text(
            authVM.usuarioActual?.nombre.isNotEmpty == true
                ? authVM.usuarioActual!.nombre
                : authVM.role,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class WebAuthGate extends StatefulWidget {
  const WebAuthGate({super.key});

  @override
  State<WebAuthGate> createState() => _WebAuthGateState();
}

class _WebAuthGateState extends State<WebAuthGate> {
  late final Future<bool> _sessionCheck;

  @override
  void initState() {
    super.initState();
    _sessionCheck = _checkSession();
  }

  Future<bool> _checkSession() async {
    final authVM = context.read<AuthOficialViewModel>();
    await authVM.verificarSesionActiva();
    final hasSession = Supabase.instance.client.auth.currentSession != null;
    final role = authVM.role.trim().toLowerCase().replaceAll(' ', '_');
    const rolesPermitidos = {
      'operador',
      'super_operador',
      'supervisor',
      'administrador',
    };
    return hasSession && rolesPermitidos.contains(role);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sessionCheck,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: MibancoColors.dark,
            body: Center(
              child: CircularProgressIndicator(color: MibancoColors.yellow),
            ),
          );
        }

        return snapshot.data == true
            ? const DashboardWebPage()
            : const LoginWebPage();
      },
    );
  }
}
