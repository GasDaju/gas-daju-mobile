import 'package:flutter/material.dart';
import 'dart:async';
import '../authentication/screens/RegisterPage.dart';

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen> {
  @override
  void initState() {
    super.initState();

    Timer(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const RegisterPage(),
        ),
      );
    });
    }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0F0),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 120,
                width: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFAD3636),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Image.asset(
                  'assets/images/logo.png',
                  fit : BoxFit.contain,
                ),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'GasDaju',
                style: TextStyle(
                  fontSize: 30,
                  color: Color(0xFF480708),
                  fontFamily: 'Just Me Again Down Her',
                ),
              ),

              const Text(
                'ग्यास चाहियो? दाजुलाई सोध!',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF480708),
                ),
              ),
            ],
          ),],
          ),
    ),);
  }
}
