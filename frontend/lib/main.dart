import 'package:flutter/material.dart';
import 'authentication/screens/RegisterPage.dart';
void main() {
  runApp(const GasDaju());
}

class GasDaju extends StatelessWidget {
  const GasDaju({super.key});

  @override
  Widget build(BuildContext){
    return MaterialApp(
      title: 'GasDaju',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F0F0),
      ),
      home: const RegisterPage(),
    );
  }
}