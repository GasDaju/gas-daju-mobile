
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../dealer/screens/dealerDashboard.dart';
import '../../business/screens/business_dashboard.dart';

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

  final String baseUrl =
      'http://10.0.2.2:8000';
  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);

  bool hidePassword = true;
  bool isLoading = false;

  // LOGIN FUNCTION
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
      // STEP 1: REQUEST LOGIN TOKEN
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
            content: Text(
              'Invalid phone number or password',
            ),
          ),
        );
        return;
      }

      // STEP 2: GET ACCESS AND REFRESH TOKENS
      final dynamic decodedToken =
      jsonDecode(tokenResponse.body);

      if (decodedToken is! Map<String, dynamic> ||
          decodedToken['access'] == null ||
          decodedToken['refresh'] == null) {
        throw const FormatException(
          'Invalid token response from server',
        );
      }

      final String accessToken =
      decodedToken['access'].toString();

      final String refreshToken =
      decodedToken['refresh'].toString();

      // STEP 3: SAVE TOKENS SECURELY
      await secureStorage.write(
        key: 'accessToken',
        value: accessToken,
      );

      await secureStorage.write(
        key: 'refreshToken',
        value: refreshToken,
      );

      // STEP 4: GET USER PROFILE
      final profileResponse = await http.get(
        Uri.parse('$baseUrl/api/accounts/profile/'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (!mounted) return;

      if (profileResponse.statusCode != 200) {
        await secureStorage.deleteAll();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not retrieve your profile',
            ),
          ),
        );
        return;
      }

      // STEP 5: READ PROFILE INFORMATION SAFELY
      final dynamic decodedProfile =
      jsonDecode(profileResponse.body);

      debugPrint(
        'PROFILE RESPONSE: ${profileResponse.body}',
      );

      if (decodedProfile is! Map<String, dynamic>) {
        throw const FormatException(
          'Invalid profile response from server',
        );
      }

      final Map<String, dynamic> profileData =
          decodedProfile;

      final String role =
          profileData['role']?.toString() ?? '';

      debugPrint('USER ROLE: $role');
      debugPrint(
        'BUSINESS NAME: ${profileData['business_name']}',
      );

      // STEP 6: SEND USER TO THE CORRECT DASHBOARD
      Widget destination;

      switch (role) {
        case 'DEALER':
          destination = const dealerDashboard();
          break;

        case 'BUSINESS':
          destination = BusinessDashboard(
            profileData: profileData,
          );
          break;

        case 'CUSTOMER':
          destination = const RoleHomePage(
            role: 'CUSTOMER',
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

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => destination,
        ),
      );
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Login failed: $e',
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
                'gas chiyo? Dai lai sodha',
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

              // PHONE NUMBER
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

              // PASSWORD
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

              // LOGIN BUTTON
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

              // REGISTER LINK
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/register',
                      );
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

// TEMPORARY DESTINATION FOR CUSTOMER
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
