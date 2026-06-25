import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/mibanco_colors.dart';
import '../../../view/widgets/firma_canvas.dart';
import '../repository/documentos_repository.dart';
import '../repository/documentos_repository_impl.dart';

class BuroConsultaView extends StatefulWidget {
  const BuroConsultaView({
    super.key,
    required this.solicitudId,
    required this.clienteNombre,
    required this.numeroExpediente,
    required this.onFinalizado,
  });

  final String solicitudId;
  final String clienteNombre;
  final String numeroExpediente;
  final VoidCallback onFinalizado;

  @override
  State<BuroConsultaView> createState() => _BuroConsultaViewState();
}

class _BuroConsultaViewState extends State<BuroConsultaView> {
  final _supabase = Supabase.instance.client;
  final _documentosRepository = DocumentosRepositoryImpl();
  final List<Offset?> _firmaPuntos = [];

  bool _loading = true;
  bool _guardandoFirma = false;
  bool _firmaGuardadaExito = false; 
  bool _consultando = false;
  
  Map<String, dynamic>? _solicitud;
  Map<String, dynamic>? _buroRegistro; 
  Map<String, dynamic>? _resultado;
  String? _interpretacion;
  String? _error;

  static const _textoLegal = '''
AUTORIZACION PARA CONSULTA DE BURO Y TRATAMIENTO DE DATOS PERSONALES

El cliente autoriza expresamente a Mi Banco y a sus representantes a consultar, recopilar, verificar, conservar y tratar su informacion personal, financiera, crediticia and comercial en centrales de riesgo, bureaus de credito, registros publicos, fuentes privadas y bases internas, con la finalidad de evaluar la presente solicitud de credito, medir su capacidad de pago, validar su identidad, prevenir fraude, cumplir obligaciones regulatorias y sustentar la decision del comite de credito.

El cliente declara que la informacion entregada es verdadera, completa y actualizada. Asimismo, reconoce que el resultado de la consulta podra formar parte del expediente crediticio y ser usado como evidencia de evaluacion. Esta autorizacion incluye la conservacion de la firma digital, fecha, hora y resultado de consulta asociados a esta solicitud.
''';

  @override
  void initState() {
    super.initState();
    _cargarSolicitud();
  }

  Future<void> _cargarSolicitud() async {
    try {
      final data = await _supabase
          .from('solicitudes_credito')
          .select('id, cliente_id, asesor_id, numero_expediente, clientes(nombres, apellidos, numero_documento)')
          .eq('id', widget.solicitudId)
          .single();
      setState(() => _solicitud = Map<String, dynamic>.from(data));
    } catch (e) {
      setState(() => _error = 'No se pudo cargar la solicitud: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  String get _dni {
    final cliente = _solicitud?['clientes'];
    if (cliente is Map) {
      return cliente['numero_documento']?.toString() ?? '';
    }
    return '';
  }

  Future<void> _guardarFirmaAceptar() async {
    if (_firmaPuntos.whereType<Offset>().length < 5) {
      setState(() => _error = 'El cliente debe firmar la autorizacion.');
      return;
    }

    setState(() {
      _guardandoFirma = true;
      _error = null;
    });

    try {
      final buro = await _buscarConsultaPorDni(_dni);
      if (buro == null) {
        setState(() => _error = 'No existe una fila de buro previa para vincular esta firma (DNI: $_dni).');
        return;
      }

      _buroRegistro = buro; 

      final firmaJson = jsonEncode(
        _firmaPuntos
            .whereType<Offset>()
            .map((p) => {'x': p.dx, 'y': p.dy})
            .toList(),
      );

      await _supabase.from('consultas_buro').update({
        'solicitud_id': widget.solicitudId,
        'firma_consentimiento_base64': firmaJson,
      }).eq('id', buro['id']);

      setState(() {
        _firmaGuardadaExito = true; 
      });
    } catch (e) {
      setState(() => _error = 'Error al guardar la firma: $e');
    } finally {
      setState(() => _guardandoFirma = false);
    }
  }

  Future<void> _consultarBuro() async {
    if (_buroRegistro == null) return;

    setState(() {
      _consultando = true;
      _error = null;
    });

    try {
      final resultado = _buroRegistro!;
      final interpretacion = _generarInterpretacion(resultado);

      await _supabase.from('consultas_buro').update({
        'resultado_json': jsonEncode(_extraerResultadoJson(resultado)),
      }).eq('id', resultado['id']);

      setState(() {
        _resultado = _extraerResultadoJson(resultado);
        _interpretacion = interpretacion;
      });
    } catch (e) {
      setState(() => _error = 'Error al procesar buro: $e');
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  Future<Map<String, dynamic>?> _buscarConsultaPorDni(String dni) async {
    for (final column in ['dni_consultado', 'dni', 'numero_documento']) {
      try {
        final data = await _supabase
            .from('consultas_buro')
            .select()
            .eq(column, dni)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        if (data != null) return Map<String, dynamic>.from(data);
      } catch (_) {}
    }

    final clienteId = _solicitud?['cliente_id']?.toString();
    if (clienteId == null || clienteId.isEmpty) return null;
    final data = await _supabase
        .from('consultas_buro')
        .select()
        .eq('cliente_id', clienteId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return data == null ? null : Map<String, dynamic>.from(data);
  }

  Future<void> _finalizarEnvio() async {
    if (_resultado == null) return;
    
    final enListaNegra = _boolValue(_resultado!['en_lista_negra']);
    
    if (enListaNegra) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF3B0D0D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.redAccent, width: 2),
          ),
          title: const Row(
            children: [
              Icon(Icons.block_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Text(
                'Cliente en lista negra',
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            _resultado!['motivo_lista_negra']?.toString() ??
                'La consulta de buró bloqueó la solicitud debido a políticas internas de riesgo.',
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      return; 
    }

    try {
      await _documentosRepository.enviarSolicitudAlComite(widget.solicitudId);
      
      if (!mounted) return;
      
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Solicitud registrada'),
          content: const Text('Solicitud registrada, por favor esperar decision del comite.'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      
      if (!mounted) return;
      Navigator.pop(context);
      widget.onFinalizado();
    } catch (e) {
      setState(() => _error = 'Error al enviar la solicitud al comité: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MibancoColors.dark,
      appBar: AppBar(
        backgroundColor: MibancoColors.green,
        foregroundColor: Colors.white,
        title: const Text('Consulta de buro'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: MibancoColors.yellow))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) _ErrorBanner(message: _error!),
                
                _CardSection(
                  title: 'Autorizacion legal',
                  child: const Text(
                    _textoLegal,
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                ),
                
                _CardSection(
                  title: 'Firma del cliente',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${widget.clienteNombre} - DNI $_dni',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      FirmaCanvas(
                        puntos: _firmaPuntos,
                        onDrawStart: (_) => setState(() {}),
                        onPointAdded: (dynamic p) {
                          if (!_firmaGuardadaExito && p is Offset) {
                            setState(() => _firmaPuntos.add(p));
                          }
                        }, 
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _firmaGuardadaExito ? Colors.grey : MibancoColors.green,
                        ),
                        onPressed: (_guardandoFirma || _firmaGuardadaExito) ? null : _guardarFirmaAceptar,
                        icon: _guardandoFirma
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Icon(_firmaGuardadaExito ? Icons.check_circle_outline : Icons.assignment_turned_in_rounded),
                        label: Text(_firmaGuardadaExito ? 'Firma aceptada y guardada' : 'Aceptar y Guardar Firma'),
                      ),
                    ],
                  ),
                ),

                if (_firmaGuardadaExito) ...[
                  _CardSection(
                    title: 'Acciones de consulta',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _consultando ? null : _consultarBuro,
                          icon: _consultando
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.search_rounded),
                          label: const Text('Consultar buro'),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_resultado != null)
                  _CardSection(
                    title: 'Resultado',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _InfoRow('Calificacion SBS', _value(_resultado!, ['calificacion_sbs'])),
                        _InfoRow('Entidades con deuda', _value(_resultado!, ['numero_entidades_deuda'])),
                        _InfoRow('Deuda total', 'S/ ${_numValue(_resultado!, ['deuda_total']).toStringAsFixed(2)}'),
                        _InfoRow('Mayor deuda individual', 'S/ ${_numValue(_resultado!, ['mayor_deuda_individual']).toStringAsFixed(2)}'),
                        _InfoRow('Mayor mora', '${_numValue(_resultado!, ['dias_mayor_mora']).toStringAsFixed(0)} dias'),
                        const SizedBox(height: 12),
                        Text(_interpretacion ?? '', style: const TextStyle(color: Colors.white, height: 1.4)),
                      ],
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: const Color(0xFF072A17),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _resultado == null ? null : _finalEnvioControlado,
                  child: const Text('Siguiente'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _finalEnvioControlado() async {
    await _finalizarEnvio();
  }

  static bool _boolValue(Object? value) {
    if (value is bool) return value;
    return value?.toString().toLowerCase() == 'true';
  }

  static Map<String, dynamic> _extraerResultadoJson(Map<String, dynamic> data) {
    return {
      'calificacion_sbs': _value(data, ['calificacion_sbs', 'calificacionSbs']),
      'numero_entidades_deuda':
          _numValue(data, ['entidades_con_deuda','numero_entidades_deuda', 'entidades_deuda']).toInt(),
      'deuda_total': _numValue(data, ['deuda_total_pen', 'deuda_total']),
      'mayor_deuda_individual': _numValue(data, ['mayor_deuda', 'mayor_deuda_individual']),
      'dias_mayor_mora': _numValue(data, ['dias_mayor_mora', 'dias_mora_max']).toInt(),
      'en_lista_negra': data['en_lista_negra'],
      'motivo_lista_negra': data['motivo_bloqueo'] ?? data['motivo_lista_negra'], 
    };
  }

  static String _generarInterpretacion(Map<String, dynamic> data) {
    final entidades =
        _numValue(data, ['entidades_con_deuda','numero_entidades_deuda', 'entidades_deuda']).toInt();
    final deuda = _numValue(data, ['deuda_total_pen', 'deuda_total']);
    final mora = _numValue(data, ['dias_mayor_mora', 'dias_mora_max']).toInt();
    final moraTexto =
        mora <= 0 ? 'Sin mora histórica.' : 'Mayor mora histórica de $mora días.';
    final recomendacion = _boolValue(data['en_lista_negra'])
        ? 'Recomendación: bloquear la solicitud.'
        : 'Recomendación: proceder con la evaluación.';
    if (entidades <= 0) {
      return 'El cliente no registra deudas en entidades del sistema. $moraTexto $recomendacion';
    }
    final entidadesTexto = entidades == 1 ? 'una entidad' : '$entidades entidades';
    return 'El cliente tiene historial en $entidadesTexto con deuda total de S/ ${deuda.toStringAsFixed(2)}. $moraTexto $recomendacion';
  }

  static String _value(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '-';
  }

  static double _numValue(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.toDouble();
      final parsed = double.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return 0;
  }
}

class _CardSection extends StatelessWidget {
  const _CardSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Card(
      color: MibancoColors.card,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: MibancoColors.yellow, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 170, child: Text(label, style: const TextStyle(color: Colors.white54))),
          Expanded(child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent),
      ),
      child: Text(message, style: const TextStyle(color: Colors.white)),
    );
  }
}