import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/mibanco_colors.dart';
import '../viewmodel/mis_solicitudes_viewmodel.dart';

/// Detalle M9 — estado, timeline, documentos, notas internas y PDF.
class SolicitudDetalleView extends StatefulWidget {
  const SolicitudDetalleView({super.key, required this.solicitudId});

  final String solicitudId;

  @override
  State<SolicitudDetalleView> createState() => _SolicitudDetalleViewState();
}

class _SolicitudDetalleViewState extends State<SolicitudDetalleView> {
  Map<String, dynamic>? _detalle;
  List<Map<String, dynamic>> _notas = [];
  bool _loading = true;
  final _notaCtrl = TextEditingController();

  static const _etapas = [
    ('borrador', 'Borrador'),
    ('enviado', 'Enviada'),
    ('recibido_comite', 'Recibida comité'),
    ('en_evaluacion', 'En evaluación'),
    ('aprobado', 'Aprobada'),
    ('condicionado', 'Condicionada'),
    ('desembolsado', 'Desembolsada'),
    ('rechazado', 'Rechazada'),
  ];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    final vm = context.read<MisSolicitudesViewModel>();
    _detalle = await vm.obtenerDetalle(widget.solicitudId);
    _notas = await vm.obtenerNotas(widget.solicitudId);
    if (mounted) setState(() => _loading = false);
  }

  int _indiceEstado(String estado) {
    final idx = _etapas.indexWhere((e) => e.$1 == estado);
    return idx >= 0 ? idx : 0;
  }

  Future<void> _compartirPdf() async {
    if (_detalle == null) return;
    final d = _detalle!;
    final cliente = d['clientes'] as Map<String, dynamic>? ?? {};
    final nombre = '${cliente['nombres'] ?? ''} ${cliente['apellidos'] ?? ''}'.trim();

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('MiBanco — Estado de Solicitud', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Text('Expediente: ${d['numero_expediente'] ?? '—'}'),
            pw.Text('Cliente: $nombre'),
            pw.Text('DNI: ${cliente['numero_documento'] ?? '—'}'),
            pw.Text('Monto: S/ ${d['monto_solicitado'] ?? '—'}'),
            pw.Text('Plazo: ${d['plazo_meses'] ?? '—'} meses'),
            pw.Text('Cuota estimada: S/ ${d['cuota_estimada'] ?? '—'}'),
            pw.Text('Estado actual: ${d['estado'] ?? '—'}'),
            pw.SizedBox(height: 16),
            pw.Text('Generado: ${DateTime.now()}', style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );

    final bytes = await pdf.save();
    final dir = Directory.systemTemp;
    final file = File('${dir.path}/estado_solicitud_${widget.solicitudId}.pdf');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Estado de solicitud MiBanco — $nombre',
    );
  }

  Future<void> _guardarNota() async {
    final texto = _notaCtrl.text.trim();
    if (texto.isEmpty) return;
    final authId = Supabase.instance.client.auth.currentUser?.id ?? '';
    await context.read<MisSolicitudesViewModel>().agregarNota(
          solicitudId: widget.solicitudId,
          authUserId: authId,
          contenido: texto,
        );
    _notaCtrl.clear();
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MibancoColors.listBg,
      appBar: AppBar(
        title: const Text('Detalle de solicitud'),
        backgroundColor: const Color(0xFF114D2C),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Compartir estado',
            onPressed: _compartirPdf,
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _detalle == null
              ? const Center(child: Text('No se encontró la solicitud'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildTarjetaSolicitante(),
                    const SizedBox(height: 12),
                    _buildTarjetaCredito(),
                    const SizedBox(height: 12),
                    _buildDocumentos(),
                    const SizedBox(height: 12),
                    _buildTimeline(),
                    const SizedBox(height: 12),
                    _buildNotas(),
                  ],
                ),
    );
  }

  Widget _buildTarjetaSolicitante() {
    final cliente = _detalle!['clientes'] as Map<String, dynamic>? ?? {};
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text('${cliente['nombres'] ?? ''} ${cliente['apellidos'] ?? ''}'.trim()),
        subtitle: Text('DNI: ${cliente['numero_documento'] ?? '—'}\nTel: ${cliente['telefono'] ?? '—'}'),
      ),
    );
  }

  Widget _buildTarjetaCredito() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Condiciones del crédito', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Monto: S/ ${_detalle!['monto_solicitado'] ?? '—'}'),
            Text('Plazo: ${_detalle!['plazo_meses'] ?? '—'} meses'),
            Text('TEA: ${_detalle!['tea_referencial'] ?? '—'}%'),
            Text('Cuota: S/ ${_detalle!['cuota_estimada'] ?? '—'}'),
            Text('Destino: ${_detalle!['destino_credito'] ?? '—'}'),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentos() {
    final docs = (_detalle!['solicitudes_documento'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Documentos adjuntos', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (docs.isEmpty)
              const Text('Sin documentos registrados')
            else
              Wrap(
                spacing: 8,
                children: docs.map((d) {
                  return Chip(
                    avatar: const Icon(Icons.image_outlined, size: 18),
                    label: Text(d['tipo_documento']?.toString() ?? 'Doc'),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline() {
    final estadoActual = _detalle!['estado']?.toString() ?? 'borrador';
    final idxActual = _indiceEstado(estadoActual);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Línea de tiempo del proceso', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...List.generate(_etapas.length, (i) {
              final completado = i <= idxActual;
              final futuro = i > idxActual;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        completado ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: futuro ? Colors.grey : MibancoColors.green,
                        size: 20,
                      ),
                      if (i < _etapas.length - 1)
                        Container(
                          width: 2,
                          height: 24,
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          decoration: BoxDecoration(
                            color: futuro ? Colors.grey.shade400 : MibancoColors.green,
                            border: futuro ? Border.all(color: Colors.grey.shade400, style: BorderStyle.solid) : null,
                          ),
                          child: futuro
                              ? CustomPaint(painter: _DottedLinePainter())
                              : null,
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _etapas[i].$2,
                        style: TextStyle(
                          color: futuro ? Colors.grey : Colors.black87,
                          fontWeight: completado ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildNotas() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Notas internas (privadas)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _notaCtrl,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Agregar nota privada para el equipo...',
                border: OutlineInputBorder(),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(onPressed: _guardarNota, child: const Text('Guardar nota')),
            ),
            const Divider(),
            ..._notas.map((n) => ListTile(
                  dense: true,
                  title: Text(n['contenido']?.toString() ?? ''),
                  subtitle: Text(n['created_at']?.toString() ?? ''),
                )),
          ],
        ),
      ),
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 2;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 3), paint);
      y += 6;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
