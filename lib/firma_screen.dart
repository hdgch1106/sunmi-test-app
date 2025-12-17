import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:path_provider/path_provider.dart';
import 'package:signature/signature.dart';
import 'package:sunmi_printer_plus/sunmi_printer_plus.dart';
import 'package:sunmi_test_app/custom_text_form_field.dart';
import 'package:sunmi_test_app/i_print_service.dart';
import 'package:sunmi_test_app/sunmi_print_service.dart';

class FirmaScreen extends StatefulWidget {
  const FirmaScreen({super.key});

  @override
  State<FirmaScreen> createState() => FirmaScreenState();
}

class FirmaScreenState extends State<FirmaScreen> {
  late SignatureController _controller;
  bool isPizarra = true;

  late final formKey = GlobalKey<FormState>();
  String firmante = '';

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 3,
      penColor: Color(0xFF40806C),
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Firma',
          //style: getAppbarStyle(context).copyWith(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF40806C),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            children: [
              SizedBox(
                height: size.height * 0.6,
                child: Signature(
                  controller: _controller,
                  width: double.maxFinite,
                  backgroundColor: Colors.white,
                ),
              ),
              SizedBox(height: size.height * 0.05),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: CustomTextFormField(
                  hint: "Ingrese el nombre del firmante",
                  // style: getSmallSubtitleStyle(context),
                  onChanged: (value) => setState(() => firmante = value),
                  // validator: GeneralValidator.label,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                ),
              ),
              SizedBox(height: size.height * 0.05),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        isPizarra = true;
                      });
                      _controller.clear();
                    },
                    child: const Text('Limpiar'),
                  ),
                  SizedBox(width: size.width * 0.05),
                  ElevatedButton(
                    onPressed: () async {
                      if (_controller.isEmpty || !isPizarra) {
                        /*  CustomDialog.showError(
                          context,
                          title:
                              'No se ha realizado la firma, o no estás en la pizarra',
                          style: getSubtitleStyle(context),
                        ); */
                        return;
                      }
                      if (!formKey.currentState!.validate()) return;
                      _processSignature();
                    },
                    child: const Text('Subir'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _processSignature() async {
    try {
      Uint8List? imageBytes = await _controller.toPngBytes();

      if (imageBytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al capturar la firma')),
        );
        return;
      }

      // Guardar archivo (opcional, para respaldo)
      final Directory? downloadsDir = await getDownloadsDirectory();
      if (downloadsDir != null) {
        String fileName = DateTime.now().millisecondsSinceEpoch.toString();
        File file = File('${downloadsDir.path}/$fileName.png');
        await file.writeAsBytes(imageBytes);
      }

      // Verificar disponibilidad de impresora Sunmi
      final printService = SunmiPrintService();
      final isAvailable = await printService.isAvailable();

      if (!isAvailable) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impresora Sunmi no disponible'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Imprimir en Sunmi
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Imprimiendo firma...')));

      await _printSignatureOnSunmi(imageBytes);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Firma impresa exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar firma: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _printSignatureOnSunmi(Uint8List imageBytes) async {
    final printer = SunmiPrinterPlus();

    // Encabezado
    await printer.printText(text: '================================');
    await printer.printText(text: '      FIRMA DIGITAL');
    await printer.printText(text: '================================');
    await printer.lineWrap(times: 1);

    // Nombre del firmante
    if (firmante.isNotEmpty) {
      await printer.printText(text: 'Firmante: $firmante');
      await printer.lineWrap(times: 1);
    }

    // Fecha y hora
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await printer.printText(text: 'Fecha: $dateStr');
    await printer.lineWrap(times: 2);

    // Imprimir la imagen de la firma (centrada)
    await printer.printImage(imageBytes, align: SunmiPrintAlign.CENTER);
    await printer.lineWrap(times: 2);

    // Línea de separación
    await printer.printText(text: '--------------------------------');
    await printer.lineWrap(times: 3);

    // Cortar papel
    await printer.cutPaper();
  }
}
