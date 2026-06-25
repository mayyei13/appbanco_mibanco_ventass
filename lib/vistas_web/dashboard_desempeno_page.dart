import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import 'web_data_helpers.dart';

class DashboardDesempenoPage extends StatelessWidget {
  const DashboardDesempenoPage({super.key});

  static const _selectSolicitudes = '''
    id,
    estado,
    monto_solicitado,
    created_at,
    clientes (nombres, apellidos, numero_documento),
    asesores (nombres, apellidos, codigo_empleado, perfil)
  ''';

  @override
  Widget build(BuildContext context) {
    final asesorId = currentAsesorId(context);
    var query = Supabase.instance.client
        .from('solicitudes_credito')
        .select(_selectSolicitudes);

    if (asesorId != null) {
      query = query.eq('asesor_id', asesorId);
    }

    final future = query.order('created_at', ascending: false);

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        final solicitudes = snapshot.data ?? [];
        final total = solicitudes.length;
        final borradores = _countByEstado(solicitudes, 'borrador');
        final enviadas = _countByEstado(solicitudes, 'enviado');
        final comite = _countAnyByEstado(solicitudes, {
          'recibido_comite',
          'en_evaluacion',
        });
        final aprobadas = _countByEstado(solicitudes, 'aprobado');
        final rechazadas = _countByEstado(solicitudes, 'rechazado');
        final desembolsadas = _countByEstado(solicitudes, 'desembolsado');
        final pendientes = borradores + enviadas + comite;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _MetricCard(
                  label: 'Solicitudes totales',
                  value: total.toString(),
                  icon: Icons.assignment_rounded,
                  color: MibancoColors.green,
                ),
                _MetricCard(
                  label: 'En gestion',
                  value: pendientes.toString(),
                  icon: Icons.pending_actions_rounded,
                  color: Colors.orange.shade700,
                ),
                _MetricCard(
                  label: 'En comite',
                  value: comite.toString(),
                  icon: Icons.groups_rounded,
                  color: Colors.indigo.shade700,
                ),
                _MetricCard(
                  label: 'Aprobadas',
                  value: aprobadas.toString(),
                  icon: Icons.check_circle_rounded,
                  color: Colors.teal.shade700,
                ),
                _MetricCard(
                  label: 'Desembolsadas',
                  value: desembolsadas.toString(),
                  icon: Icons.payments_rounded,
                  color: MibancoColors.dark,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: MibancoColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Indicadores de rendimiento',
                      style: TextStyle(
                        color: MibancoColors.dark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ProgressRow(
                      label: 'Tasa de aprobacion',
                      value: total == 0 ? 0 : aprobadas / total,
                    ),
                    _ProgressRow(
                      label: 'Tasa de rechazo',
                      value: total == 0 ? 0 : rechazadas / total,
                    ),
                    _ProgressRow(
                      label: 'Conversion a desembolso',
                      value: total == 0 ? 0 : desembolsadas / total,
                    ),
                    const Spacer(),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator(color: MibancoColors.green),
                    if (snapshot.hasError)
                      Text(
                        'Error al cargar indicadores: ${snapshot.error}',
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static int _countByEstado(List<Map<String, dynamic>> items, String estado) {
    return items
        .where((item) => item['estado']?.toString().toLowerCase() == estado)
        .length;
  }

  static int _countAnyByEstado(
    List<Map<String, dynamic>> items,
    Set<String> estados,
  ) {
    return items
        .where(
          (item) => estados.contains(item['estado']?.toString().toLowerCase()),
        )
        .length;
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 132,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: MibancoColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: MibancoColors.dark,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(color: MibancoColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('${(value * 100).toStringAsFixed(0)}%'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: value.clamp(0, 1),
            minHeight: 10,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: const Color(0xFFE5E7EB),
            color: MibancoColors.green,
          ),
        ],
      ),
    );
  }
}
