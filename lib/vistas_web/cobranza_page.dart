import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import 'web_data_helpers.dart';

class CobranzaPage extends StatefulWidget {
  const CobranzaPage({super.key});

  @override
  State<CobranzaPage> createState() => _CobranzaPageState();
}

class _CobranzaPageState extends State<CobranzaPage> {
  late Future<List<Map<String, dynamic>>> _futureAcciones;

  static const _selectAcciones = '''
    *,
    clientes (
      nombres,
      apellidos,
      numero_documento,
      telefono
    ),
    asesores (
      nombres,
      apellidos,
      codigo_empleado
    )
  ''';

  @override
  void initState() {
    super.initState();
    _futureAcciones = _cargarAcciones();
  }

  Future<List<Map<String, dynamic>>> _cargarAcciones() async {
    final asesorId = currentAsesorId(context);
    var query = Supabase.instance.client
        .from('acciones_cobranza')
        .select(_selectAcciones);

    if (asesorId != null) {
      query = query.eq('asesor_id', asesorId);
    }

    final response = await query.order('created_at', ascending: false);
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
        future: _futureAcciones,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error al cargar cobranza: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: MibancoColors.green),
            );
          }

          final acciones = snapshot.data ?? [];
          if (acciones.isEmpty) {
            return const Center(child: Text('No hay acciones de cobranza.'));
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
                    DataColumn(label: Text('Tipo')),
                    DataColumn(label: Text('Estado')),
                    DataColumn(label: Text('Fecha')),
                    DataColumn(label: Text('Resultado')),
                    DataColumn(label: Text('Observacion')),
                  ],
                  rows: acciones.map((accion) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(fullNameFromRelation(accion['clientes'])),
                        ),
                        DataCell(
                          Text(documentFromRelation(accion['clientes'])),
                        ),
                        DataCell(
                          Text(
                            _firstValue(accion, [
                              'tipo_accion',
                              'tipo',
                              'canal',
                            ]),
                          ),
                        ),
                        DataCell(
                          Text(
                            labelFromSnake(
                              _firstValue(accion, ['estado', 'estado_accion']),
                            ),
                          ),
                        ),
                        DataCell(Text(_dateValue(accion))),
                        DataCell(
                          Text(
                            _firstValue(accion, [
                              'resultado',
                              'resultado_accion',
                            ]),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 260,
                            child: Text(
                              _firstValue(accion, [
                                'observacion',
                                'observaciones',
                                'comentario',
                              ]),
                              overflow: TextOverflow.ellipsis,
                            ),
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

  static String _firstValue(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '-';
  }

  static String _dateValue(Map<String, dynamic> data) {
    final value = _firstValue(data, [
      'fecha_accion',
      'fecha_programada',
      'created_at',
      'updated_at',
    ]);
    return value.length >= 10 ? value.substring(0, 10) : value;
  }
}
