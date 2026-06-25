import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../repository/documentos_repository.dart';
import '../repository/documentos_repository_impl.dart';

class DocumentosViewModel extends ChangeNotifier {
  DocumentosViewModel({
    DocumentosRepository? repository,
    String? solicitudId,
  })  : _repository = repository ?? DocumentosRepositoryImpl(),
        _solicitudId = solicitudId;

  final DocumentosRepository _repository;
  final ImagePicker _picker = ImagePicker();

  String? _solicitudId;
  String? _clienteNombre;
  String? _numeroExpediente;
  bool _isLoading = false;
  bool _isEnviando = false;
  String? _errorMessage;

  final Map<TipoDocumento, Uint8List?> _capturasLocales = {};
  final Map<TipoDocumento, String?> _urlsRemotas = {};
  List<Map<String, dynamic>> _solicitudesPendientes = [];

  String? get solicitudId => _solicitudId;
  String? get clienteNombre => _clienteNombre;
  String? get numeroExpediente => _numeroExpediente;
  bool get isLoading => _isLoading;
  bool get isEnviando => _isEnviando;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get solicitudesPendientes => _solicitudesPendientes;

  bool get enModoCaptura =>
      _solicitudId != null && _solicitudId!.isNotEmpty;

  void configurarSolicitud({
    required String solicitudId,
    String? clienteNombre,
    String? numeroExpediente,
  }) {
    _solicitudId = solicitudId;
    _clienteNombre = clienteNombre;
    _numeroExpediente = numeroExpediente;
    notifyListeners();
    cargarDocumentosExistentes();
  }

  void limpiarSolicitud() {
    _solicitudId = null;
    _clienteNombre = null;
    _numeroExpediente = null;
    _capturasLocales.clear();
    _urlsRemotas.clear();
    _errorMessage = null;
    notifyListeners();
  }

  Uint8List? capturaDe(TipoDocumento tipo) => _capturasLocales[tipo];

  String? urlDe(TipoDocumento tipo) => _urlsRemotas[tipo];

  bool get tieneCaptura => TipoDocumento.values.any((t) => capturaDe(t) != null);

  EstadoDocumento estadoDe(TipoDocumento tipo) {
    if (capturaDe(tipo) != null || urlDe(tipo) != null) {
      return EstadoDocumento.listo;
    }
    return tipo.obligatorio
        ? EstadoDocumento.obligatorio
        : EstadoDocumento.pendiente;
  }

  bool get obligatoriosCompletos => TipoDocumento.values
      .where((t) => t.obligatorio)
      .every((t) => estadoDe(t) == EstadoDocumento.listo);

  List<TipoDocumento> get capturasConMiniatura => TipoDocumento.values
      .where((t) => capturaDe(t) != null || urlDe(t) != null)
      .toList();

  Future<void> cargarSolicitudesPendientes(String authUserId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _solicitudesPendientes =
          await _repository.obtenerSolicitudesPendientesDocumentos(authUserId);
    } catch (e) {
      _errorMessage = 'Error cargando solicitudes: $e';
      _solicitudesPendientes = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> cargarDocumentosExistentes() async {
    if (_solicitudId == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final docs = await _repository.obtenerDocumentosDeSolicitud(_solicitudId!);
      _urlsRemotas.clear();
      for (final doc in docs) {
        final tipo = TipoDocumento.fromCodigo(
          doc['tipo_documento']?.toString() ?? '',
        );
        if (tipo != null) {
          _urlsRemotas[tipo] = doc['storage_url']?.toString();
        }
      }
    } catch (e) {
      _errorMessage = 'Error cargando documentos: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> capturarDesdeCamara(TipoDocumento tipo) async {
    _errorMessage = null;

    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (photo == null) return false;

      final bytes = await photo.readAsBytes();
      return await registrarCaptura(tipo, bytes);
    } catch (e) {
      _errorMessage = 'No se pudo abrir la cámara: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> registrarCaptura(TipoDocumento tipo, List<int> bytes) async {
    if (_solicitudId == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final comprimidos = await _repository.comprimirImagen(bytes);
      _capturasLocales[tipo] = Uint8List.fromList(comprimidos);

      final url = await _repository.subirDocumento(
        tipo: tipo,
        bytes: comprimidos,
        solicitudId: _solicitudId!,
      );
      _urlsRemotas[tipo] = url;
      return true;
    } catch (e) {
      _errorMessage = 'Error al subir ${tipo.etiqueta}: $e';
      _capturasLocales.remove(tipo);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> eliminarCaptura(TipoDocumento tipo) async {
    if (_solicitudId == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      await _repository.eliminarDocumento(
        solicitudId: _solicitudId!,
        tipo: tipo,
      );
      _capturasLocales.remove(tipo);
      _urlsRemotas.remove(tipo);
      return true;
    } catch (e) {
      _errorMessage = 'Error al eliminar: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> enviarSolicitud() async {
    if (_solicitudId == null || !obligatoriosCompletos) return false;

    _isEnviando = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.enviarSolicitudAlComite(_solicitudId!);
      return true;
    } catch (e) {
      _errorMessage = 'Error al enviar solicitud: $e';
      return false;
    } finally {
      _isEnviando = false;
      notifyListeners();
    }
  }
}
