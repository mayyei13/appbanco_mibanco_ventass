import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import 'web_data_helpers.dart';

class CarteraPage extends StatefulWidget {
  const CarteraPage({super.key});

  @override
  State<CarteraPage> createState() => _CarteraPageState();
}

class _CarteraPageState extends State<CarteraPage> {
  late Future<List<Map<String, dynamic>>> _futureCartera;

  static const _selectCartera = '''
    id,
    asesor_id,
    cliente_id,
    fecha_asignacion,
    tipo_gestion,
    prioridad,
    score_prioridad,
    monto_credito,
    estado_visita,
    resultado_visita,
    observacion_visita,
    clientes (
      nombres,
      apellidos,
      numero_documento,
      telefono,
      direccion,
      tipo_negocio,
      nombre_negocio
    )
  ''';

  @override
  void initState() {
    super.initState();
    _futureCartera = _cargarCartera();
  }

  Future<List<Map<String, dynamic>>> _cargarCartera() async {
    final asesorId = currentAsesorId(context);
    var query = Supabase.instance.client
        .from('cartera_diaria')
        .select(_selectCartera)
        .eq('fecha_asignacion', todayIsoDate());

    if (asesorId != null) {
      query = query.eq('asesor_id', asesorId);
    }

    final response = await query.order('score_prioridad', ascending: false);
    return (response as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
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
        future: _futureCartera,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error al cargar cartera: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: MibancoColors.green),
            );
          }

          final cartera = snapshot.data ?? [];
          if (cartera.isEmpty) {
            return const Center(
              child: Text('No hay cartera asignada para hoy.'),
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
                    DataColumn(label: Text('Cliente')),
                    DataColumn(label: Text('Documento')),
                    DataColumn(label: Text('Telefono')),
                    DataColumn(label: Text('Negocio')),
                    DataColumn(label: Text('Gestion')),
                    DataColumn(label: Text('Prioridad')),
                    DataColumn(label: Text('Monto')),
                    DataColumn(label: Text('Estado')),
                    DataColumn(label: Text('Resultado')),
                  ],
                  rows: cartera.map((item) {
                    final cliente = item['clientes'];
                    return DataRow(
                      cells: [
                        DataCell(Text(fullNameFromRelation(cliente))),
                        DataCell(Text(documentFromRelation(cliente))),
                        DataCell(
                          Text(
                            cliente is Map
                                ? cliente['telefono']?.toString() ?? '-'
                                : '-',
                          ),
                        ),
                        DataCell(
                          Text(
                            cliente is Map
                                ? cliente['nombre_negocio']?.toString() ?? '-'
                                : '-',
                          ),
                        ),
                        DataCell(
                          Text(
                            labelFromSnake(
                              item['tipo_gestion']?.toString() ?? '-',
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            labelFromSnake(
                              item['prioridad']?.toString() ?? 'normal',
                            ),
                          ),
                        ),
                        DataCell(Text(moneyLabel(item['monto_credito']))),
                        DataCell(
                          _EstadoVisitaChip(
                            estado:
                                item['estado_visita']?.toString() ??
                                'pendiente',
                          ),
                        ),
                        DataCell(
                          Text(item['resultado_visita']?.toString() ?? '-'),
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
}

class _EstadoVisitaChip extends StatelessWidget {
  const _EstadoVisitaChip({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final normalized = estado.toLowerCase();
    final color = switch (normalized) {
      'visitado' => Colors.green.shade100,
      'reagendado' => Colors.orange.shade100,
      'no_encontrado' => Colors.red.shade100,
      _ => Colors.grey.shade200,
    };
    final textColor = switch (normalized) {
      'visitado' => Colors.green.shade900,
      'reagendado' => Colors.orange.shade900,
      'no_encontrado' => Colors.red.shade900,
      _ => Colors.grey.shade900,
    };

    return Chip(
      label: Text(
        labelFromSnake(normalized),
        style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
      ),
      backgroundColor: color,
      side: BorderSide.none,
    );
  }
}
