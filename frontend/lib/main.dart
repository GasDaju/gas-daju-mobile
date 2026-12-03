
import 'package:flutter/material.dart';

import 'authentication/screens/loginPage.dart';
import 'authentication/screens/registerPage.dart';
import 'splash/splashScreen.dart';
import 'business/screens/business_dashboard.dart';

void main() {
  runApp(const GasDaju());
}

class GasDaju extends StatelessWidget {
  const GasDaju({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GasDaju',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F0F0),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFAD3636),
        ),
      ),
      home: const Splashscreen(),
      //home: const BusinessDashboard(),
      routes: {
        '/register': (context) => const RegisterPage(),
      },
    );
  }
}
