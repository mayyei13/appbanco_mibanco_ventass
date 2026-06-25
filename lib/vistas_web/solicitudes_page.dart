import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/mibanco_colors.dart';
import 'web_data_helpers.dart';

class SolicitudesPage extends StatefulWidget {
  const SolicitudesPage({super.key});

  @override
  State<SolicitudesPage> createState() => _SolicitudesPageState();
}

class _SolicitudEdit {
  _SolicitudEdit({required this.estado, this.fechaVisita});

  String estado;
  DateTime? fechaVisita;
}

class _SolicitudesPageState extends State<SolicitudesPage> {
  late Future<List<Map<String, dynamic>>> _futureSolicitudes;
  final Map<String, _SolicitudEdit> _ediciones = {};
  bool _saving = false;

  static const _estados = ['pendiente_asignacion', 'asignada', 'cancelada'];

  static const _selectSolicitudes = '''
    id,
    cliente_id,
    monto_solicitado,
    plazo_meses,
    destino_credito,
    observaciones,
    estado,
    created_at,
    updated_at,
    clientes (
      id,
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
    _futureSolicitudes = _cargarSolicitudes();
  }

  Future<List<Map<String, dynamic>>> _cargarSolicitudes() async {
    final response = await Supabase.instance.client
        .from('solicitudes_cliente')
        .select(_selectSolicitudes)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  void _recargar() {
    setState(() {
      _ediciones.clear();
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
              child: Text('Error al cargar solicitudes: ${snapshot.error}'),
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
            return const Center(child: Text('No hay solicitudes pendientes.'));
          }

          return Column(
            children: [
              Expanded(
                child: Scrollbar(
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
                          DataColumn(label: Text('Monto')),
                          DataColumn(label: Text('Plazo')),
                          DataColumn(label: Text('Destino')),
                          DataColumn(label: Text('Observaciones')),
                          DataColumn(label: Text('Estado')),
                          DataColumn(label: Text('Fecha visita')),
                        ],
                        rows: solicitudes.map(_rowForSolicitud).toList(),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                height: 72,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: Row(
                  children: [
                    Text('${_ediciones.length} cambios pendientes'),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: _saving ? null : _recargar,
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _saving || _ediciones.isEmpty
                          ? null
                          : () => _guardarCambios(solicitudes),
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_rounded),
                      label: const Text('Guardar'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  DataRow _rowForSolicitud(Map<String, dynamic> solicitud) {
    final id = solicitud['id']?.toString() ?? '';
    final edit = _ediciones[id];
    final estado = edit?.estado ?? _estadoNormalizado(solicitud['estado']);
    final cliente = solicitud['clientes'];

    return DataRow(
      cells: [
        DataCell(Text(fullNameFromRelation(cliente))),
        DataCell(Text(documentFromRelation(cliente))),
        DataCell(
          Text(cliente is Map ? cliente['telefono']?.toString() ?? '-' : '-'),
        ),
        DataCell(Text(moneyLabel(solicitud['monto_solicitado']))),
        DataCell(Text('${solicitud['plazo_meses'] ?? '-'} meses')),
        DataCell(Text(solicitud['destino_credito']?.toString() ?? '-')),
        DataCell(
          SizedBox(
            width: 220,
            child: Text(
              solicitud['observaciones']?.toString() ?? '-',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        DataCell(
          DropdownButton<String>(
            value: _estados.contains(estado) ? estado : 'pendiente_asignacion',
            items: _estados
                .map(
                  (estado) => DropdownMenuItem(
                    value: estado,
                    child: Text(_labelEstado(estado)),
                  ),
                )
                .toList(),
            onChanged: (value) async {
              if (value == null) return;
              DateTime? fecha = edit?.fechaVisita;
              if (value == 'asignada' && fecha == null) {
                fecha = await _pickFechaVisita();
                if (fecha == null) return;
              }
              setState(() {
                _ediciones[id] = _SolicitudEdit(
                  estado: value,
                  fechaVisita: value == 'asignada' ? fecha : null,
                );
              });
            },
          ),
        ),
        DataCell(
          TextButton.icon(
            onPressed: estado == 'asignada'
                ? () async {
                    final fecha = await _pickFechaVisita(
                      initialDate: edit?.fechaVisita,
                    );
                    if (fecha == null) return;
                    setState(() {
                      _ediciones[id] = _SolicitudEdit(
                        estado: estado,
                        fechaVisita: fecha,
                      );
                    });
                  }
                : null,
            icon: const Icon(Icons.event_rounded),
            label: Text(_fechaLabel(edit?.fechaVisita)),
          ),
        ),
      ],
    );
  }

  Future<DateTime?> _pickFechaVisita({DateTime? initialDate}) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initialDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
  }

  Future<void> _guardarCambios(List<Map<String, dynamic>> solicitudes) async {
    final asesorId = currentAsesorId(context);
    if (asesorId == null || asesorId.isEmpty) {
      _showError('No se pudo identificar el asesor actual.');
      return;
    }

    final byId = {
      for (final solicitud in solicitudes)
        if (solicitud['id'] != null) solicitud['id'].toString(): solicitud,
    };

    for (final entry in _ediciones.entries) {
      if (entry.value.estado == 'asignada' && entry.value.fechaVisita == null) {
        _showError('Seleccione fecha de visita para todas las asignadas.');
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final asesor = await Supabase.instance.client
          .from('asesores')
          .select('id, agencia_id')
          .eq('id', asesorId)
          .maybeSingle();

      for (final entry in _ediciones.entries) {
        final solicitud = byId[entry.key];
        if (solicitud == null) continue;

        await Supabase.instance.client
            .from('solicitudes_cliente')
            .update({
              'estado': entry.value.estado,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', entry.key);

        if (entry.value.estado == 'asignada') {
          final payload = <String, dynamic>{
            'asesor_id': asesorId,
            'cliente_id': solicitud['cliente_id'],
            'fecha_asignacion': _dateOnly(entry.value.fechaVisita!),
            'tipo_gestion': 'NUEVA_SOLICITUD',
            'prioridad': 'normal',
            'score_prioridad': 50,
            'monto_credito': solicitud['monto_solicitado'],
            'estado_visita': 'pendiente',
            'pendiente_sync': false,
          };
          final agenciaId = asesor?['agencia_id'];
          if (agenciaId != null) payload['agencia_id'] = agenciaId;

          await Supabase.instance.client.from('cartera_diaria').insert(payload);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Solicitudes actualizadas.')),
      );
      _recargar();
    } catch (e) {
      if (mounted) _showError('Error al guardar solicitudes: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  static String _estadoNormalizado(Object? value) {
    return value?.toString().trim().toLowerCase() ?? 'pendiente_asignacion';
  }

  static String _labelEstado(String estado) {
    return switch (estado) {
      'pendiente_asignacion' => 'Pendiente',
      'asignada' => 'Asignada',
      'cancelada' => 'Cancelada',
      _ => labelFromSnake(estado),
    };
  }

  static String _fechaLabel(DateTime? date) {
    if (date == null) return 'Elegir';
    return _dateOnly(date);
  }

  static String _dateOnly(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}
