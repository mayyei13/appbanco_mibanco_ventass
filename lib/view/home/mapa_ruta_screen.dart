import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/mibanco_colors.dart';
import '../../core/navigation/operador_nav_item.dart';
import '../../core/navigation/operador_nav_provider.dart';
import '../../core/navigation/solicitud_flow_provider.dart';
import '../../model/cliente_cartera_model.dart';
import '../../viewmodel/mi_cartera_viewmodel.dart';

class MapaRutaScreen extends ConsumerStatefulWidget {
  final List<ClienteCartera> clientes;
  final MiCarteraViewModel? carteraViewModel;

  const MapaRutaScreen({
    super.key,
    required this.clientes,
    this.carteraViewModel,
  });

  @override
  ConsumerState<MapaRutaScreen> createState() => _MapaRutaScreenState();
}

class _MapaRutaScreenState extends ConsumerState<MapaRutaScreen> {
  final MapController _mapController = MapController();
  LatLng? _posicionActual;
  bool _tienePermiso = true;
  bool _rutaOptimizada = false;
  late List<ClienteCartera> _clientesOrdenados;
  final List<Marker> _markers = [];
  final List<LatLng> _rutaPuntos = [];

  @override
  void initState() {
    super.initState();
    _clientesOrdenados = List.from(widget.clientes);
    _inicializarMapa();
  }

  Future<void> _inicializarMapa() async {
    await _solicitarPermisoUbicacion();
    await _obtenerPosicionActual();
    _construirMarcadores();
    if (mounted) setState(() {});
  }

  Future<void> _solicitarPermisoUbicacion() async {
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    setState(() {
      _tienePermiso = permiso != LocationPermission.denied &&
          permiso != LocationPermission.deniedForever;
    });
  }

  Future<void> _obtenerPosicionActual() async {
    if (!_tienePermiso) {
      _usarCentroPorDefecto();
      return;
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      _posicionActual = LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      _usarCentroPorDefecto();
    }
  }

  void _usarCentroPorDefecto() {
    final conCoords = _clientesOrdenados
        .where((c) => c.latNegocio != 0 && c.lngNegocio != 0)
        .toList();
    if (conCoords.isNotEmpty) {
      _posicionActual = LatLng(conCoords.first.latNegocio, conCoords.first.lngNegocio);
    } else {
      _posicionActual = const LatLng(-12.0662, -75.2031);
    }
  }

  double _distanciaKm(ClienteCartera a, ClienteCartera b) {
    const r = 6371.0;
    final dLat = _rad(b.latNegocio - a.latNegocio);
    final dLng = _rad(b.lngNegocio - a.lngNegocio);
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(a.latNegocio)) *
            math.cos(_rad(b.latNegocio)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  double _rad(double deg) => deg * math.pi / 180;

  void _optimizarRuta() {
    if (_posicionActual == null) return;

    final pendientes = _clientesOrdenados.where((c) => !c.estaVisitado).toList();
    final visitados = _clientesOrdenados.where((c) => c.estaVisitado).toList();

    final ordenados = <ClienteCartera>[];
    var actual = ClienteCartera(
      id: 'origen',
      clienteId: '',
      nombre: 'Origen',
      documento: '',
      tipoGestion: '',
      montoCredito: 0,
      scorePrioridad: 0,
      latNegocio: _posicionActual!.latitude,
      lngNegocio: _posicionActual!.longitude,
    );

    final restantes = List<ClienteCartera>.from(pendientes);
    while (restantes.isNotEmpty) {
      restantes.sort(
        (a, b) => _distanciaKm(actual, a).compareTo(_distanciaKm(actual, b)),
      );
      final siguiente = restantes.removeAt(0);
      ordenados.add(siguiente);
      actual = siguiente;
    }

    setState(() {
      _clientesOrdenados = [...ordenados, ...visitados];
      _rutaOptimizada = true;
    });
    _construirMarcadores();
    _dibujarRuta();
  }

  void _dibujarRuta() {
    _rutaPuntos.clear();
    if (_posicionActual != null) _rutaPuntos.add(_posicionActual!);

    for (final c in _clientesOrdenados.where((x) => !x.estaVisitado)) {
      if (c.latNegocio != 0 && c.lngNegocio != 0) {
        _rutaPuntos.add(LatLng(c.latNegocio, c.lngNegocio));
      }
    }
    setState(() {});
  }

  Color _colorPrioridad(ClienteCartera cliente) {
    if (cliente.estaVisitado) return Colors.grey;
    switch (cliente.nivelPrioridad) {
      case 'ALTA':
        return Colors.red;
      case 'MEDIA':
        return Colors.amber.shade700;
      default:
        return MibancoColors.green;
    }
  }

  void _construirMarcadores() {
    _markers.clear();
    for (final cliente in _clientesOrdenados) {
      if (cliente.latNegocio == 0 && cliente.lngNegocio == 0) continue;
      final color = _colorPrioridad(cliente);
      _markers.add(
        Marker(
          point: LatLng(cliente.latNegocio, cliente.lngNegocio),
          width: 40,
          height: 50,
          child: GestureDetector(
            onTap: () => _mostrarFichaRapida(cliente),
            child: Column(
              children: [
                Icon(
                  cliente.estaVisitado
                      ? Icons.check_circle
                      : Icons.location_on,
                  color: color,
                  size: 36,
                ),
                if (cliente.estaVisitado)
                  const Text('✓', style: TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
        ),
      );
    }
  }

  void _irAFichaCompleta(ClienteCartera cliente) {
    Navigator.pop(context);
    ref.read(fichaClienteIdProvider.notifier).state = cliente.clienteId;
    ref.read(operadorNavProvider.notifier).selectItem(OperadorNavItem.fichaCliente);
  }

  Future<void> _navegarExterno(ClienteCartera cliente) async {
    final lat = cliente.latNegocio;
    final lng = cliente.lngNegocio;
    final waze = Uri.parse('waze://?ll=$lat,$lng&navigate=yes');
    final maps = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );

    if (await canLaunchUrl(waze)) {
      await launchUrl(waze, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(maps, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _actualizarUbicacion(ClienteCartera cliente) async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final vm = widget.carteraViewModel;
    if (vm == null) return;

    final ok = await vm.actualizarUbicacionNegocio(
      clienteId: cliente.clienteId,
      latitud: pos.latitude,
      longitud: pos.longitude,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Ubicación del negocio actualizada.'
            : 'No se pudo actualizar la ubicación.'),
        backgroundColor: ok ? MibancoColors.green : Colors.redAccent,
      ),
    );
    if (ok) {
      setState(() {
        final idx = _clientesOrdenados.indexWhere((c) => c.id == cliente.id);
        if (idx != -1) {
          _clientesOrdenados[idx] = ClienteCartera(
            id: cliente.id,
            clienteId: cliente.clienteId,
            nombre: cliente.nombre,
            documento: cliente.documento,
            tipoGestion: cliente.tipoGestion,
            prioridad: cliente.prioridad,
            montoCredito: cliente.montoCredito,
            scorePrioridad: cliente.scorePrioridad,
            estadoVisita: cliente.estadoVisita,
            resultadoVisita: cliente.resultadoVisita,
            observacionVisita: cliente.observacionVisita,
            direccion: cliente.direccion,
            telefono: cliente.telefono,
            tipoNegocio: cliente.tipoNegocio,
            nombreNegocio: cliente.nombreNegocio,
            calificacionSbs: cliente.calificacionSbs,
            antiguedadNegocioMeses: cliente.antiguedadNegocioMeses,
            latNegocio: pos.latitude,
            lngNegocio: pos.longitude,
            saldoCapital: cliente.saldoCapital,
            deudaTotal: cliente.deudaTotal,
            creditos: cliente.creditos,
            ofertasPreaprobadas: cliente.ofertasPreaprobadas,
          );
        }
      });
      _construirMarcadores();
    }
  }

  void _mostrarFichaRapida(ClienteCartera cliente) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MibancoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              cliente.nombre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Tipo de gestión: ${cliente.tipoGestion}'),
            Text('Prioridad: ${cliente.nivelPrioridad}'),
            if (cliente.estaVisitado)
              const Chip(
                label: Text('Completado'),
                backgroundColor: Colors.grey,
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _irAFichaCompleta(cliente),
                    child: const Text('Ver ficha completa'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MibancoColors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _navegarExterno(cliente);
                    },
                    icon: const Icon(Icons.navigation_rounded),
                    label: const Text('Navegar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _actualizarUbicacion(cliente);
                },
                icon: const Icon(Icons.my_location_rounded),
                label: const Text('Actualizar ubicación del negocio'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final centro = _posicionActual ?? const LatLng(-12.0662, -75.2031);

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: centro,
            initialZoom: 13,
            onTap: (_, __) {},
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.mibanco.fuerza_ventas',
            ),
            if (_rutaPuntos.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _rutaPuntos,
                    color: MibancoColors.yellow,
                    strokeWidth: 4,
                  ),
                ],
              ),
            MarkerLayer(markers: _markers),
            if (_posicionActual != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _posicionActual!,
                    width: 30,
                    height: 30,
                    child: const Icon(
                      Icons.my_location,
                      color: Colors.blue,
                      size: 28,
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (!_tienePermiso)
          Container(
            color: Colors.black54,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_disabled, color: Colors.white, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Se requiere permiso de ubicación para optimizar la ruta.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
                ElevatedButton(
                  onPressed: _solicitarPermisoUbicacion,
                  child: const Text('Otorgar permiso'),
                ),
              ],
            ),
          ),
        if (_rutaOptimizada)
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: MibancoColors.yellow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Ruta optimizada (vecino más cercano)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MibancoColors.yellow,
                    foregroundColor: MibancoColors.dark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _optimizarRuta,
                  icon: const Icon(Icons.alt_route_rounded),
                  label: const Text(
                    'Optimizar ruta',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MibancoColors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(14),
                ),
                onPressed: () {
                  final destino = _clientesOrdenados
                      .where((c) => !c.estaVisitado)
                      .firstOrNull;
                  if (destino != null) _navegarExterno(destino);
                },
                child: const Icon(Icons.navigation_rounded),
              ),
            ],
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: _LeyendaPrioridades(),
        ),
      ],
    );
  }
}

class _LeyendaPrioridades extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _LeyendaItem(color: Colors.red, label: 'ALTA'),
          _LeyendaItem(color: Colors.amber, label: 'MEDIA'),
          _LeyendaItem(color: MibancoColors.green, label: 'NORMAL'),
          _LeyendaItem(color: Colors.grey, label: 'Visitado'),
        ],
      ),
    );
  }
}

class _LeyendaItem extends StatelessWidget {
  const _LeyendaItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, color: color, size: 10),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}
