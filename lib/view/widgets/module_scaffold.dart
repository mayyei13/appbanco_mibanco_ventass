import 'package:flutter/material.dart';
import '../../core/constants/mibanco_colors.dart';

/// Scaffold base reutilizable para cada módulo del sidebar.
class ModuleScaffold extends StatelessWidget {
  const ModuleScaffold({
    super.key,
    required this.modulo,
    required this.titulo,
    required this.descripcion,
    required this.child,
    this.actions,
    this.floatingActionButton,
  });

  final String modulo;
  final String titulo;
  final String descripcion;
  final Widget child;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MibancoColors.listBg,
      floatingActionButton: floatingActionButton,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ModuleHeader(
            modulo: modulo,
            titulo: titulo,
            descripcion: descripcion,
            actions: actions,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _ModuleHeader extends StatelessWidget {
  const _ModuleHeader({
    required this.modulo,
    required this.titulo,
    required this.descripcion,
    this.actions,
  });

  final String modulo;
  final String titulo;
  final String descripcion;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: MibancoColors.surface,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: MibancoColors.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: MibancoColors.green.withValues(alpha: 0.4)),
            ),
            child: Text(
              modulo,
              style: const TextStyle(
                color: MibancoColors.green,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: MibancoColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descripcion,
                  style: const TextStyle(color: MibancoColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}
