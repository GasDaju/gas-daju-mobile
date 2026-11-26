import 'package:flutter/material.dart';
import 'splash/splashScreen.dart';
void main() {
  runApp(const GasDaju());
}

class GasDaju extends StatelessWidget {
  const GasDaju({super.key});

  @override
  Widget build(BuildContext context){
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GasDaju',
        home: const Splashscreen(),
    );
  }
}