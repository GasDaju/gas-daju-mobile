import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);

  bool hidePassword = true;
  bool isLoading = false;

  Future<void> loginUser() async {
    if (phoneController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your phone number and password'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // Step 1: Request JWT tokens from Django.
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

      final tokenData = jsonDecode(tokenResponse.body);

      final String accessToken = tokenData['access'];
      final String refreshToken = tokenData['refresh'];

      // Step 2: Save tokens securely.
      await secureStorage.write(
        key: 'accessToken',
        value: accessToken,
      );

      await secureStorage.write(
        key: 'refreshToken',
        value: refreshToken,
      );

      // Step 3: Get the logged-in user's profile.
      final profileResponse = await http.get(
        Uri.parse('$baseUrl/api/accounts/profile/'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (!mounted) return;

      if (profileResponse.statusCode != 200) {
        await secureStorage.deleteAll();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not retrieve your profile'),
          ),
        );
        return;
      }

      // final profileData = jsonDecode(profileResponse.body);
      // final String role = profileData['role'];

      final profileData = jsonDecode(profileResponse.body);
      debugPrint ('Profiile Data: $profileData');

      final String role = profileData['role'];

      // Step 4: Navigate according to the user's role.
      Widget destination;

      switch (role) {
        case 'DEALER':

          final depotResponse = await http.get(
            Uri.parse('$baseUrl/api/dealers/profile/'),
            headers: {
              'Authorization': 'Bearer $accessToken',
            },
          );

          if (!mounted) return;

          if (depotResponse.statusCode == 200) {
            // Depot profile already exists
            destination = dealerDashboard(profileData: profileData);
          } else if (depotResponse.statusCode == 404) {
            // Depot profile has not been created
            destination = DepotSetup();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Could not check depot profile (${depotResponse.statusCode})',
                ),
              ),
            );
            return;
          }

          break;

        case 'BUSINESS':
          destination = const RoleHomePage(role: 'BUSINESS');
          break;

        case 'CUSTOMER':
          destination = const RoleHomePage(role: 'CUSTOMER');
          break;

        default:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unknown account role'),
            ),
          );
          return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => destination,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not connect to the server'),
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

              const Text('Login to continue to your account'),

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

// Temporary destination until the actual dashboards are connected.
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
