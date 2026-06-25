import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import 'web_data_helpers.dart';

class ReportesPage extends StatelessWidget {
  const ReportesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final asesorId = currentAsesorId(context);
    final future = _loadReport(asesorId);

    return FutureBuilder<_ReportData>(
      future: future,
      builder: (context, snapshot) {
        final data = snapshot.data ?? _ReportData.empty();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _MetricCard(
                  label: 'Cartera hoy',
                  value: data.carteraHoy.toString(),
                  icon: Icons.people_alt_rounded,
                  color: MibancoColors.green,
                ),
                _MetricCard(
                  label: 'Visitados',
                  value: data.visitados.toString(),
                  icon: Icons.task_alt_rounded,
                  color: Colors.teal.shade700,
                ),
                _MetricCard(
                  label: 'Solicitudes',
                  value: data.solicitudesClientes.toString(),
                  icon: Icons.inbox_rounded,
                  color: Colors.indigo.shade700,
                ),
                _MetricCard(
                  label: 'Evaluaciones',
                  value: data.evaluaciones.toString(),
                  icon: Icons.fact_check_rounded,
                  color: Colors.orange.shade700,
                ),
                _MetricCard(
                  label: 'Cobranza',
                  value: data.accionesCobranza.toString(),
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
                      'Resumen del asesor',
                      style: TextStyle(
                        color: MibancoColors.dark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ProgressRow(
                      label: 'Avance de visitas',
                      value: data.carteraHoy == 0
                          ? 0
                          : data.visitados / data.carteraHoy,
                    ),
                    _ProgressRow(
                      label: 'Asignacion de solicitudes externas',
                      value: data.solicitudesClientes == 0
                          ? 0
                          : data.solicitudesAsignadas /
                                data.solicitudesClientes,
                    ),
                    _ProgressRow(
                      label: 'Aprobacion de creditos',
                      value: data.evaluaciones == 0
                          ? 0
                          : data.aprobadas / data.evaluaciones,
                    ),
                    const Spacer(),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator(color: MibancoColors.green),
                    if (snapshot.hasError)
                      Text(
                        'Error al cargar reporte: ${snapshot.error}',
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

  static Future<_ReportData> _loadReport(String? asesorId) async {
    final supabase = Supabase.instance.client;
    final carteraQuery = supabase
        .from('cartera_diaria')
        .select('id, estado_visita')
        .eq('fecha_asignacion', todayIsoDate());
    final evaluacionQuery = supabase
        .from('solicitudes_credito')
        .select('id, estado');
    final cobranzaQuery = supabase.from('acciones_cobranza').select('id');

    final cartera = asesorId == null
        ? await carteraQuery
        : await carteraQuery.eq('asesor_id', asesorId);
    final evaluaciones = asesorId == null
        ? await evaluacionQuery
        : await evaluacionQuery.eq('asesor_id', asesorId);
    final acciones = asesorId == null
        ? await cobranzaQuery
        : await cobranzaQuery.eq('asesor_id', asesorId);
    final solicitudes = await supabase
        .from('solicitudes_cliente')
        .select('id, estado');

    final carteraList = (cartera as List).cast<Map<String, dynamic>>();
    final evaluacionList = (evaluaciones as List).cast<Map<String, dynamic>>();
    final solicitudList = (solicitudes as List).cast<Map<String, dynamic>>();

    return _ReportData(
      carteraHoy: carteraList.length,
      visitados: carteraList
          .where((item) => item['estado_visita']?.toString() != 'pendiente')
          .length,
      solicitudesClientes: solicitudList.length,
      solicitudesAsignadas: solicitudList
          .where((item) => item['estado']?.toString() == 'asignada')
          .length,
      evaluaciones: evaluacionList.length,
      aprobadas: evaluacionList
          .where((item) => item['estado']?.toString() == 'aprobado')
          .length,
      accionesCobranza: (acciones as List).length,
    );
  }
}

class _ReportData {
  const _ReportData({
    required this.carteraHoy,
    required this.visitados,
    required this.solicitudesClientes,
    required this.solicitudesAsignadas,
    required this.evaluaciones,
    required this.aprobadas,
    required this.accionesCobranza,
  });

  factory _ReportData.empty() => const _ReportData(
    carteraHoy: 0,
    visitados: 0,
    solicitudesClientes: 0,
    solicitudesAsignadas: 0,
    evaluaciones: 0,
    aprobadas: 0,
    accionesCobranza: 0,
  );

  final int carteraHoy;
  final int visitados;
  final int solicitudesClientes;
  final int solicitudesAsignadas;
  final int evaluaciones;
  final int aprobadas;
  final int accionesCobranza;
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
      width: 220,
      height: 122,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MibancoColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: MibancoColors.dark,
                      fontSize: 26,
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
