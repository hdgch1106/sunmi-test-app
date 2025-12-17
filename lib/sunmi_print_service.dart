import 'dart:developer';
import 'package:sunmi_printer_plus/sunmi_printer_plus.dart';
import 'i_print_service.dart';
import 'sunmi_availability_checker.dart';

/// Servicio de impresión usando Sunmi
class SunmiPrintService implements IPrintService {
  static SunmiPrinterPlus? _printer;

  static SunmiPrinterPlus get _sunmiPrinter {
    _printer ??= SunmiPrinterPlus();
    return _printer!;
  }

  @override
  String get serviceName => 'Sunmi Printer';

  @override
  Future<bool> isAvailable() async {
    try {
      final result = await SunmiAvailabilityChecker.checkAvailability();
      return result.isAvailable;
    } catch (e) {
      log('❌ [SunmiPrintService] Error verificando disponibilidad: $e');
      return false;
    }
  }

  @override
  Future<PrintResult> testConnection() async {
    try {
      log('🧪 [SunmiPrintService] Iniciando test de conexión...');

      // Verificar disponibilidad primero
      final availability = await SunmiAvailabilityChecker.checkAvailability();
      if (!availability.isAvailable) {
        return PrintResultImpl.failure(
          availability.message,
          errorCode: availability.errorCode,
        );
      }

      // Realizar test de impresión
      final testSuccess = await SunmiAvailabilityChecker.testPrint();

      if (testSuccess) {
        return PrintResultImpl.success('Test de impresión Sunmi exitoso');
      } else {
        return PrintResultImpl.failure(
          'Test de impresión Sunmi falló',
          errorCode: 'TEST_PRINT_FAILED',
        );
      }
    } catch (e, stackTrace) {
      log(
        '❌ [SunmiPrintService] Error en test de conexión: $e',
        error: e,
        stackTrace: stackTrace,
      );

      return PrintResultImpl.failure(
        'Error en test de Sunmi: ${e.toString()}',
        errorCode: 'TEST_CONNECTION_ERROR',
      );
    }
  }

  @override
  Future<PrintResult> printVoucher(String content) async {
    try {
      log('🖨️ [SunmiPrintService] Iniciando impresión de voucher...');

      // Verificar disponibilidad antes de imprimir
      if (!await isAvailable()) {
        return PrintResultImpl.failure(
          'Impresora Sunmi no disponible',
          errorCode: 'PRINTER_NOT_AVAILABLE',
        );
      }

      // Preparar contenido para impresión
      await _prepareForPrinting();

      // Detectar marcador QR especial si el contenido lo contiene
      const qrStart = '<<__QR__>>';
      String printableContent = content;

      try {
        if (content.contains(qrStart)) {
          final startIndex = content.indexOf(qrStart);
          final endIndex = content.indexOf(
            qrStart,
            startIndex + qrStart.length,
          );
          if (endIndex > startIndex) {
            final qrData = content.substring(
              startIndex + qrStart.length,
              endIndex,
            );

            // Dividir el contenido: antes del QR y después del QR
            final beforeQR = content.substring(0, startIndex);
            final afterQR = content.substring(endIndex + qrStart.length);

            // Imprimir contenido antes del QR (línea por línea)
            if (beforeQR.trim().isNotEmpty) {
              final beforeLines = beforeQR.split('\n');
              for (int i = 0; i < beforeLines.length; i++) {
                final line = beforeLines[i];
                if (line.trim().isEmpty) {
                  await _sunmiPrinter.printText(text: ' ');
                } else {
                  await _sunmiPrinter.printText(text: line);
                }
              }
            }

            // Imprimir QR usando la API nativa de Sunmi
            try {
              await _sunmiPrinter.printQrcode(
                text: qrData,
                style: SunmiQrcodeStyle(
                  align: SunmiPrintAlign.CENTER,
                  errorLevel: SunmiQrcodeLevel.LEVEL_H,
                  qrcodeSize: 4, // Aumentado de 3 a 4 para mejor visibilidad
                ),
              );
              log('✅ [SunmiPrintService] QR impreso exitosamente');
            } catch (e) {
              log(
                '⚠️ [SunmiPrintService] Error imprimiendo QR con Sunmi API: $e',
              );
              // Si falla el QR, al menos imprimir el texto QR data
              await _sunmiPrinter.printText(text: 'QR: $qrData');
            }

            // Imprimir contenido después del QR (línea por línea)
            if (afterQR.trim().isNotEmpty) {
              final afterLines = afterQR.split('\n');
              for (int i = 0; i < afterLines.length; i++) {
                final line = afterLines[i];
                if (line.trim().isEmpty) {
                  await _sunmiPrinter.printText(text: ' ');
                } else {
                  await _sunmiPrinter.printText(text: line);
                }
              }
            }

            // Ya se imprimió todo, salir del método
            await _finalizePrinting();
            log('✅ [SunmiPrintService] Voucher con QR impreso exitosamente');
            return PrintResultImpl.success(
              'Voucher con QR impreso correctamente',
            );
          }
        }
      } catch (e) {
        log('⚠️ [SunmiPrintService] Error analizando marcador QR: $e');
      }

      // Fallback: si no hay QR o hay error, imprimir contenido completo
      printableContent = content;

      // Imprimir línea por línea para que los saltos de línea funcionen
      final lines = printableContent.split('\n');
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trim().isEmpty) {
          // Línea vacía = salto de línea usando printText con línea en blanco
          await _sunmiPrinter.printText(text: ' ');
        } else {
          // Imprimir línea
          await _sunmiPrinter.printText(text: line);
        }
      }

      // Finalizar impresión (corte de papel, etc.)
      await _finalizePrinting();

      log('✅ [SunmiPrintService] Voucher impreso exitosamente');
      return PrintResultImpl.success('Voucher impreso correctamente');
    } catch (e, stackTrace) {
      log(
        '❌ [SunmiPrintService] Error imprimiendo voucher: $e',
        error: e,
        stackTrace: stackTrace,
      );

      return PrintResultImpl.failure(
        'Error al imprimir voucher: ${e.toString()}',
        errorCode: 'PRINT_VOUCHER_ERROR',
      );
    }
  }

  /// Prepara la impresora para imprimir (configuraciones iniciales)
  Future<void> _prepareForPrinting() async {
    try {
      // Por ahora solo log, más tarde investigaremos configuraciones específicas
      log('📝 [SunmiPrintService] Impresora preparada para impresión');
    } catch (e) {
      log('⚠️ [SunmiPrintService] Error preparando impresora: $e');
      // No es crítico, continuar con la impresión
    }
  }

  /// Finaliza la impresión (corte de papel, espaciado, etc.)
  Future<void> _finalizePrinting() async {
    try {
      // Agregar espacios al final
      await _sunmiPrinter.lineWrap(times: 2);

      // Cortar papel
      await _sunmiPrinter.cutPaper();

      log('✂️ [SunmiPrintService] Impresión finalizada y papel cortado');
    } catch (e) {
      log('⚠️ [SunmiPrintService] Error finalizando impresión: $e');
      // No es crítico si el corte falla
    }
  }

  /// Método avanzado para imprimir con formato personalizado
  /// TODO: Implementar estilos personalizados cuando investiguemos la API completa
  Future<PrintResult> printFormattedVoucher({
    required String header,
    required List<String> items,
    required String footer,
  }) async {
    try {
      log('🖨️ [SunmiPrintService] Imprimiendo voucher con formato básico...');

      if (!await isAvailable()) {
        return PrintResultImpl.failure(
          'Impresora Sunmi no disponible',
          errorCode: 'PRINTER_NOT_AVAILABLE',
        );
      }

      await _prepareForPrinting();

      // Construir contenido completo
      final content = StringBuffer();

      if (header.isNotEmpty) {
        content.writeln(header);
        content.writeln();
      }

      for (final item in items) {
        content.writeln(item);
      }

      if (footer.isNotEmpty) {
        content.writeln();
        content.writeln(footer);
      }

      // Imprimir todo el contenido
      final result = await _sunmiPrinter.printText(text: content.toString());

      await _finalizePrinting();

      if (result != null) {
        log('✅ [SunmiPrintService] Voucher formateado impreso exitosamente');
        return PrintResultImpl.success(
          'Voucher formateado impreso correctamente',
        );
      } else {
        return PrintResultImpl.failure(
          'Impresión completada pero sin confirmación',
          errorCode: 'PRINT_NO_RESULT',
        );
      }
    } catch (e, stackTrace) {
      log(
        '❌ [SunmiPrintService] Error imprimiendo voucher formateado: $e',
        error: e,
        stackTrace: stackTrace,
      );

      return PrintResultImpl.failure(
        'Error al imprimir voucher formateado: ${e.toString()}',
        errorCode: 'PRINT_FORMATTED_ERROR',
      );
    }
  }

  /// Limpia recursos si es necesario
  static void dispose() {
    _printer = null;
  }
}
