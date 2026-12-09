
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../business/screens/business_dashboard.dart';
import '../../customer/screens/customer_dashboard.dart';
import '../../dealer/screens/dealerDashboard.dart';
import '../../dealer/screens/depotSetup.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  final FlutterSecureStorage secureStorage =
  const FlutterSecureStorage();

  // Deployed Django backend
  static const String baseUrl =
      'https://gas-daju-backend.onrender.com';

  static const Color primaryColor = Color(0xFFAD3636);
  static const Color darkColor = Color(0xFF480708);

  bool hidePassword = true;
  bool isLoading = false;

  Future<void> loginUser() async {
    if (phoneController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your phone number and password',
          ),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // STEP 1: Authenticate user
      final tokenResponse = await http.post(
        Uri.parse('$baseUrl/api/token/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'username': phoneController.text.trim(),
          'password': passwordController.text,
        }),
      );

      if (!mounted) return;

      if (tokenResponse.statusCode != 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid phone number or password'),
          ),
        );
        return;
      }

      // STEP 2: Decode JWT response
      final decodedToken = jsonDecode(tokenResponse.body);

      if (decodedToken is! Map<String, dynamic> ||
          decodedToken['access'] == null ||
          decodedToken['refresh'] == null) {
        throw const FormatException(
          'Invalid token response from server',
        );
      }

      final accessToken = decodedToken['access'].toString();
      final refreshToken = decodedToken['refresh'].toString();

      // STEP 3: Store tokens securely
      await secureStorage.write(
        key: 'accessToken',
        value: accessToken,
      );

      await secureStorage.write(
        key: 'refreshToken',
        value: refreshToken,
      );

      // STEP 4: Fetch logged-in user's profile
      final profileResponse = await http.get(
        Uri.parse('$baseUrl/api/accounts/profile/'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (!mounted) return;

      if (profileResponse.statusCode != 200) {
        await secureStorage.delete(key: 'accessToken');
        await secureStorage.delete(key: 'refreshToken');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not retrieve your profile'),
          ),
        );
        return;
      }

      // STEP 5: Decode and validate profile response
      final decodedProfile = jsonDecode(profileResponse.body);

      if (decodedProfile is! Map<String, dynamic>) {
        throw const FormatException(
          'Invalid profile response from server',
        );
      }

      final Map<String, dynamic> profileData = decodedProfile;

      debugPrint('Profile Data: $profileData');

      final String role =
          profileData['role']?.toString() ?? '';

      debugPrint('Logged in user role: $role');

      // STEP 6: Navigate according to user role
      Widget destination;

      switch (role) {
        case 'DEALER':

        // Check whether dealer has already created depot profile
          final depotResponse = await http.get(
            Uri.parse('$baseUrl/api/dealers/profile/'),
            headers: {
              'Authorization': 'Bearer $accessToken',
            },
          );

          if (!mounted) return;

          if (depotResponse.statusCode == 200) {
            destination = dealerDashboard(
              profileData: profileData,
            );
          } else if (depotResponse.statusCode == 404) {
            destination = DepotSetup();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Could not check depot profile '
                      '(${depotResponse.statusCode})',
                ),
              ),
            );
            return;
          }

          break;

        case 'BUSINESS':
          destination = BusinessDashboard(
            profileData: profileData,
          );
          break;

        case 'CUSTOMER':
          destination = CustomerDashboard(
            profileData: profileData,
          );
          break;

        default:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unknown account role'),
            ),
          );
          return;
      }

      // STEP 7: Open the correct dashboard
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => destination,
        ),
      );

    } catch (error) {
      debugPrint('Login error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not connect to the server. Please try again.',
          ),
        ),
      );

    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0F0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 45),

              Image.asset(
                'assets/images/logo.png',
                height: 85,
                width: 85,
              ),

              const SizedBox(height: 12),

              Text(
                'GasDaju',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),

              const Text(
                'ग्यास चाहियो? दाजुलाई सोध!',
                style: TextStyle(fontSize: 14),
              ),

              const SizedBox(height: 40),

              Text(
                'Welcome Back!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Login to continue to your account',
              ),

              const SizedBox(height: 35),

              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: const Icon(Icons.phone),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        hidePassword = !hidePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : loginUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : const Text(
                    'Login',
                    style: TextStyle(fontSize: 17),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? "),
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/register');
                    },
                    child: Text(
                      'Register',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Temporary customer screen until the actual customer dashboard
// is connected.
class RoleHomePage extends StatelessWidget {
  final String role;

  const RoleHomePage({
    super.key,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Gas Daju - $role'),
        backgroundColor: const Color(0xFFAD3636),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Text(
          'Welcome to your $role dashboard!',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
