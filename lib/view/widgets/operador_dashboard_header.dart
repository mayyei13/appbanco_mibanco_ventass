import 'package:flutter/material.dart';
import '../../core/constants/mibanco_colors.dart';

/// Panel del día — solo visible en la pestaña Cartera.
class OperadorDashboardHeader extends StatelessWidget {
  const OperadorDashboardHeader({
    super.key,
    required this.totalAsignados,
    required this.visitados,
    required this.pendientes,
    required this.efectividad,
  });

  final int totalAsignados;
  final int visitados;
  final int pendientes;
  final int efectividad;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MibancoColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MibancoColors.green.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MibancoColors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.dashboard_rounded,
                  color: MibancoColors.green,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Panel del Día',
                style: TextStyle(
                  color: MibancoColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$totalAsignados asignados · $visitados visitados · $pendientes pendientes',
            style: const TextStyle(color: MibancoColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: totalAsignados > 0 ? visitados / totalAsignados : 0,
              backgroundColor: MibancoColors.listBg,
              color: MibancoColors.yellow,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MetricChip(
                label: 'Asignados',
                value: totalAsignados.toString(),
                icon: Icons.people_outline_rounded,
              ),
              _MetricChip(
                label: 'Visitados',
                value: visitados.toString(),
                icon: Icons.check_circle_outline_rounded,
              ),
              _MetricChip(
                label: 'Efectividad',
                value: '$efectividad%',
                icon: Icons.trending_up_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: MibancoColors.green, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: MibancoColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: const TextStyle(color: MibancoColors.textSecondary, fontSize: 10)),
      ],
    );
  }
}
