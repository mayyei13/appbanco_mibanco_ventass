import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import 'web_data_helpers.dart';

class EvaluacionPage extends StatefulWidget {
  const EvaluacionPage({super.key});

  @override
  State<EvaluacionPage> createState() => _EvaluacionPageState();
}

class _EvaluacionPageState extends State<EvaluacionPage> {
  late Future<List<Map<String, dynamic>>> _futureSolicitudes;

  static const estados = [
    'enviado',
    'aprobado',
    'rechazado',
    'condicionado',
    'desembolsado',
  ];

  static const _selectSolicitudes = '''
    id,
    numero_expediente,
    asesor_id,
    cliente_id,
    tipo_negocio,
    nombre_negocio,
    monto_solicitado,
    plazo_meses,
    destino_credito,
    cuota_estimada,
    tea_referencial,
    estado,
    monto_aprobado,
    motivo_rechazo,
    condicion_adicional,
    analista_asignado,
    created_at,
    updated_at,
    clientes (
      nombres,
      apellidos,
      numero_documento,
      telefono
    ),
    asesores (
      nombres,
      apellidos,
      codigo_empleado,
      perfil
    )
  ''';

  @override
  void initState() {
    super.initState();
    _futureSolicitudes = _cargarSolicitudes();
  }

  Future<List<Map<String, dynamic>>> _cargarSolicitudes() async {
    final asesorId = currentAsesorId(context);
    var query = Supabase.instance.client
        .from('solicitudes_credito')
        .select(_selectSolicitudes);

    if (asesorId != null) {
      query = query.eq('asesor_id', asesorId);
    }

    final response = await query.order('created_at', ascending: false);
    return (response as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  void _recargarSolicitudes() {
    setState(() {
      _futureSolicitudes = _cargarSolicitudes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: MibancoColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureSolicitudes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error al cargar evaluaciones: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: MibancoColors.green),
            );
          }

          final solicitudes = snapshot.data ?? [];
          if (solicitudes.isEmpty) {
            return const Center(
              child: Text('No hay evaluaciones registradas.'),
            );
          }

          return Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    MibancoColors.listBg,
                  ),
                  columns: const [
                    DataColumn(label: Text('Expediente')),
                    DataColumn(label: Text('Cliente')),
                    DataColumn(label: Text('Documento')),
                    DataColumn(label: Text('Negocio')),
                    DataColumn(label: Text('Monto')),
                    DataColumn(label: Text('Plazo')),
                    DataColumn(label: Text('Estado')),
                    DataColumn(label: Text('Cambiar estado')),
                  ],
                  rows: solicitudes.map((solicitud) {
                    final estado = _estadoNormalizado(solicitud['estado']);
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            solicitud['numero_expediente']?.toString() ??
                                solicitud['id']?.toString() ??
                                '-',
                          ),
                        ),
                        DataCell(
                          Text(fullNameFromRelation(solicitud['clientes'])),
                        ),
                        DataCell(
                          Text(documentFromRelation(solicitud['clientes'])),
                        ),
                        DataCell(
                          Text(solicitud['nombre_negocio']?.toString() ?? '-'),
                        ),
                        DataCell(
                          Text(moneyLabel(solicitud['monto_solicitado'])),
                        ),
                        DataCell(
                          Text('${solicitud['plazo_meses'] ?? '-'} meses'),
                        ),
                        DataCell(_EstadoChip(estado: estado)),
                        DataCell(
                          DropdownButton<String>(
                            value: estados.contains(estado) ? estado : null,
                            hint: const Text('Estado'),
                            items: estados
                                .map(
                                  (estado) => DropdownMenuItem(
                                    value: estado,
                                    child: Text(_labelEstado(estado)),
                                  ),
                                )
                                .toList(),
                            onChanged: (nuevoEstado) async {
                              if (nuevoEstado == null ||
                                  nuevoEstado == estado) {
                                return;
                              }
                              await _actualizarEstado(
                                context,
                                solicitud['id'],
                                nuevoEstado,
                              );
                              if (context.mounted) _recargarSolicitudes();
                            },
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static String _estadoNormalizado(Object? value) {
    return value?.toString().trim().toLowerCase() ?? 'enviado';
  }

  static String _labelEstado(String estado) {
    return switch (estado) {
      'enviado' => 'Enviado',
      'aprobado' => 'Aprobado',
      'rechazado' => 'Rechazado',
      'condicionado' => 'Condicionado',
      'desembolsado' => 'Desembolsado',
      _ => labelFromSnake(estado),
    };
  }

  static Future<void> _actualizarEstado(
    BuildContext context,
    Object? id,
    String estado,
  ) async {
    if (id == null) return;

    try {
      await Supabase.instance.client
          .from('solicitudes_credito')
          .update({
            'estado': estado,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Evaluacion actualizada a ${_labelEstado(estado)}'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al actualizar evaluacion: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }
}

class _EstadoChip extends StatelessWidget {
  const _EstadoChip({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final color = switch (estado) {
      'aprobado' => Colors.green.shade100,
      'condicionado' => Colors.orange.shade100,
      'rechazado' => Colors.red.shade100,
      'desembolsado' => Colors.blue.shade100,
      _ => Colors.grey.shade200,
    };

    final textColor = switch (estado) {
      'aprobado' => Colors.green.shade900,
      'condicionado' => Colors.orange.shade900,
      'rechazado' => Colors.red.shade900,
      'desembolsado' => Colors.blue.shade900,
      _ => Colors.grey.shade900,
    };

    return Chip(
      label: Text(
        _EvaluacionPageState._labelEstado(estado),
        style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
      ),
      backgroundColor: color,
      side: BorderSide.none,
    );
  }
}
