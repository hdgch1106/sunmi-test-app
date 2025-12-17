import 'package:flutter/material.dart';
import 'package:sunmi_test_app/firma_screen.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: FirmaScreen());
  }
}
