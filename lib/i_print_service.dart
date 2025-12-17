/// Resultado de una operación de impresión
abstract class PrintResult {
  bool get success;
  String get message;
  String? get errorCode;
}

/// Implementación concreta del resultado de impresión
class PrintResultImpl implements PrintResult {
  @override
  final bool success;

  @override
  final String message;

  @override
  final String? errorCode;

  const PrintResultImpl({
    required this.success,
    required this.message,
    this.errorCode,
  });

  factory PrintResultImpl.success(String message) {
    return PrintResultImpl(success: true, message: message);
  }

  factory PrintResultImpl.failure(String message, {String? errorCode}) {
    return PrintResultImpl(
      success: false,
      message: message,
      errorCode: errorCode,
    );
  }
}

/// Interfaz común para todos los servicios de impresión
abstract class IPrintService {
  /// Imprime un voucher/ticket con el contenido especificado
  Future<PrintResult> printVoucher(String content);

  /// Realiza un test de conexión/funcionamiento de la impresora
  Future<PrintResult> testConnection();

  /// Obtiene el estado actual del servicio de impresión
  Future<bool> isAvailable();

  /// Nombre identificativo del servicio
  String get serviceName;
}

/// Servicio nulo para cuando no hay impresión disponible
class NullPrintService implements IPrintService {
  @override
  String get serviceName => 'No Printer';

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<PrintResult> printVoucher(String content) async {
    return PrintResultImpl.failure(
      'No hay servicio de impresión configurado',
      errorCode: 'NO_PRINTER_SERVICE',
    );
  }

  @override
  Future<PrintResult> testConnection() async {
    return PrintResultImpl.failure(
      'No hay impresora para probar',
      errorCode: 'NO_PRINTER_SERVICE',
    );
  }
}
