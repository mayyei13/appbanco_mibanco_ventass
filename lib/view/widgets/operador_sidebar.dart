import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/mibanco_colors.dart';
import '../../core/navigation/operador_nav_item.dart';
import '../../core/navigation/operador_nav_provider.dart';
import '../../core/navigation/solicitud_flow_provider.dart';

/// Navigation Drawer con las 10 pestañas operativas en orden estricto.
class OperadorSidebar extends ConsumerWidget {
  const OperadorSidebar({
    super.key,
    required this.nombreUsuario,
    required this.rolUsuario,
    required this.onLogout,
  });

  final String nombreUsuario;
  final String rolUsuario;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(operadorNavProvider);

    return Drawer(
      backgroundColor: MibancoColors.dark,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: MibancoColors.card),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: MibancoColors.green,
              child: Icon(
                Icons.person_rounded,
                color: MibancoColors.yellow,
                size: 35,
              ),
            ),
            accountName: Text(
              nombreUsuario,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            accountEmail: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: MibancoColors.dark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: MibancoColors.yellow.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                rolUsuario.toUpperCase(),
                style: const TextStyle(
                  color: MibancoColors.yellow,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'MÓDULOS OPERATIVOS',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: OperadorNavItem.ordered.length,
              itemBuilder: (context, i) {
                final item = OperadorNavItem.ordered[i];
                final isSelected = selectedIndex == item.tabIndex;

                return _SidebarTile(
                  item: item,
                  isSelected: isSelected,
                  onTap: () {
                    if (item == OperadorNavItem.solicitud) {
                      ref.read(solicitudDniSeleccionadoProvider.notifier).state =
                          null;
                    }
                    ref.read(operadorNavProvider.notifier).selectItem(item);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: const Text(
              'Cerrar sesión',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              onLogout();
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final OperadorNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected
            ? MibancoColors.green.withValues(alpha: 0.2)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: MibancoColors.green.withValues(alpha: 0.5))
            : null,
      ),
      child: ListTile(
        dense: true,
        leading: Icon(
          item.icon,
          color: isSelected ? MibancoColors.yellow : Colors.white70,
        ),
        title: Text(
          item.label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          item.modulo,
          style: TextStyle(
            color: isSelected ? MibancoColors.yellow : Colors.white38,
            fontSize: 10,
          ),
        ),
        trailing: isSelected
            ? const Icon(Icons.chevron_right_rounded, color: MibancoColors.yellow)
            : null,
        onTap: onTap,
      ),
    );
  }
}
