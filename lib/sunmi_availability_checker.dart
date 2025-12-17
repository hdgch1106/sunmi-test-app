import 'dart:developer';

import 'package:sunmi_printer_plus/sunmi_printer_plus.dart';

/// Resultado de la verificación de disponibilidad de Sunmi
class SunmiAvailabilityResult {
  final bool isAvailable;
  final String message;
  final SunmiDeviceInfo? deviceInfo;
  final String? errorCode;

  const SunmiAvailabilityResult({
    required this.isAvailable,
    required this.message,
    this.deviceInfo,
    this.errorCode,
  });

  factory SunmiAvailabilityResult.available(
    String message,
    SunmiDeviceInfo deviceInfo,
  ) {
    return SunmiAvailabilityResult(
      isAvailable: true,
      message: message,
      deviceInfo: deviceInfo,
    );
  }

  factory SunmiAvailabilityResult.unavailable(
    String message, {
    String? errorCode,
  }) {
    return SunmiAvailabilityResult(
      isAvailable: false,
      message: message,
      errorCode: errorCode,
    );
  }
}

/// Información del dispositivo Sunmi
class SunmiDeviceInfo {
  final String? version;
  final String? serialNumber;
  final String? paperSize;
  final String? printerType;
  final PrinterStatus status;

  const SunmiDeviceInfo({
    this.version,
    this.serialNumber,
    this.paperSize,
    this.printerType,
    this.status = PrinterStatus.UNKNOWN,
  });

  @override
  String toString() {
    return 'SunmiDeviceInfo(version: $version, serial: $serialNumber, '
        'paper: $paperSize, type: $printerType, status: $status)';
  }
}

/// Servicio para verificar la disponibilidad de impresora Sunmi
class SunmiAvailabilityChecker {
  static SunmiPrinterPlus? _printer;

  static SunmiPrinterPlus get _sunmiPrinter {
    _printer ??= SunmiPrinterPlus();
    return _printer!;
  }

  /// Verifica si Sunmi está disponible en el dispositivo
  static Future<SunmiAvailabilityResult> checkAvailability() async {
    try {
      log('🔍 [SunmiChecker] Verificando disponibilidad de Sunmi...');

      // Intentar obtener información básica del dispositivo
      final deviceInfo = await getDeviceInfo();

      if (deviceInfo.status == PrinterStatus.UNKNOWN) {
        return SunmiAvailabilityResult.unavailable(
          'Impresora Sunmi no detectada en este dispositivo',
          errorCode: 'DEVICE_NOT_FOUND',
        );
      }

      // Para ahora solo verificamos que no sea UNKNOWN
      // TODO: Investigar otros valores posibles de PrinterStatus

      log('✅ [SunmiChecker] Sunmi disponible: $deviceInfo');
      return SunmiAvailabilityResult.available(
        'Impresora Sunmi disponible y funcional',
        deviceInfo,
      );
    } catch (e, stackTrace) {
      log(
        '❌ [SunmiChecker] Error verificando Sunmi: $e',
        error: e,
        stackTrace: stackTrace,
      );

      return SunmiAvailabilityResult.unavailable(
        'Error al verificar Sunmi: ${e.toString()}',
        errorCode: 'VERIFICATION_ERROR',
      );
    }
  }

  /// Obtiene información detallada del dispositivo Sunmi
  static Future<SunmiDeviceInfo> getDeviceInfo() async {
    try {
      // Ejecutar todas las consultas en paralelo para mejor performance
      final results = await Future.wait([
        _getVersion(),
        _getSerialNumber(),
        _getPaperSize(),
        _getPrinterType(),
        _getPrinterStatus(),
      ], eagerError: false);

      return SunmiDeviceInfo(
        version: results[0] as String?,
        serialNumber: results[1] as String?,
        paperSize: results[2] as String?,
        printerType: results[3] as String?,
        status: results[4] as PrinterStatus? ?? PrinterStatus.UNKNOWN,
      );
    } catch (e) {
      log('⚠️ [SunmiChecker] Error obteniendo info del dispositivo: $e');
      return const SunmiDeviceInfo(status: PrinterStatus.UNKNOWN);
    }
  }

  /// Realiza un test básico de impresión
  static Future<bool> testPrint() async {
    try {
      log('🧪 [SunmiChecker] Realizando test de impresión...');

      final result = await _sunmiPrinter.printText(
        text: '=== TEST SUNMI ===\nFecha: ${DateTime.now()}\n',
      );

      if (result != null && result.isNotEmpty) {
        log('✅ [SunmiChecker] Test de impresión exitoso');
        return true;
      } else {
        log('⚠️ [SunmiChecker] Test de impresión sin resultado');
        return false;
      }
    } catch (e) {
      log('❌ [SunmiChecker] Error en test de impresión: $e');
      return false;
    }
  }

  // Métodos privados para obtener información específica
  static Future<String?> _getVersion() async {
    try {
      return await _sunmiPrinter.getVersion();
    } catch (e) {
      return null;
    }
  }

  static Future<String?> _getSerialNumber() async {
    try {
      return await _sunmiPrinter.getId();
    } catch (e) {
      return null;
    }
  }

  static Future<String?> _getPaperSize() async {
    try {
      return await _sunmiPrinter.getPaper();
    } catch (e) {
      return null;
    }
  }

  static Future<String?> _getPrinterType() async {
    try {
      return await _sunmiPrinter.getType();
    } catch (e) {
      return null;
    }
  }

  static Future<PrinterStatus?> _getPrinterStatus() async {
    try {
      final statusString = await _sunmiPrinter.getStatus();
      if (statusString == null) return PrinterStatus.UNKNOWN;

      // Convertir string a enum como en el ejemplo
      return PrinterStatus.values.firstWhere(
        (e) => e.toString().split('.').last == statusString,
        orElse: () => PrinterStatus.UNKNOWN,
      );
    } catch (e) {
      return PrinterStatus.UNKNOWN;
    }
  }

  /// Limpia recursos (si es necesario)
  static void dispose() {
    _printer = null;
  }
}
