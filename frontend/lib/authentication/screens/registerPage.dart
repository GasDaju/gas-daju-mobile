
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import 'LoginPage.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  String selectedRole = 'CUSTOMER';

  static const String baseUrl =
      'https://gas-daju-backend.onrender.com';

  static const Color primaryColor = Color(0xFFAD3636);
  static const Color darkColor = Color(0xFF480708);

  final businessNameController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final locationController = TextEditingController();

  bool hidePassword = true;
  bool isLoading = false;
  bool isGettingLocation = false;

  Future<void> getCurrentLocation() async {
    setState(() {
      isGettingLocation = true;
    });

    try {
      bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enable GPS'),
          ),
        );
        return;
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission denied'),
          ),
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final Geocoding geocoding = Geocoding();

      List<Placemark> placemarks =
      await geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return;

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;

        String address = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
        ].where((element) =>
        element != null && element.isNotEmpty).join(', ');

        locationController.text = address.isNotEmpty
            ? address
            : '${position.latitude}, ${position.longitude}';
      }
    } catch (e) {
      if (!mounted) return;

      debugPrint('LOCATION ERROR: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isGettingLocation = false;
        });
      }
    }
  }

  Future<void> registerUser() async {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        locationController.text.trim().isEmpty ||
        (selectedRole == 'BUSINESS' &&
            businessNameController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/accounts/register/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'full_name': nameController.text.trim(),
          'business_name': selectedRole == 'BUSINESS'
              ? businessNameController.text.trim()
              : null,
          'phone_number': phoneController.text.trim(),
          'email': emailController.text.trim(),
          'location': locationController.text.trim(),
          'password': passwordController.text,
          'role': selectedRole,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 201) {
        businessNameController.clear();
        nameController.clear();
        phoneController.clear();
        emailController.clear();
        passwordController.clear();
        locationController.clear();

        setState(() {
          selectedRole = 'CUSTOMER';
          hidePassword = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration successful'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.body),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      debugPrint('Registration error: $error');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not connect to the server.'),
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
    businessNameController.dispose();
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    locationController.dispose();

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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 25),

              Image.asset(
                'assets/images/logo.png',
                height: 70,
                width: 70,
                fit: BoxFit.contain,
              ),

              const SizedBox(height: 8),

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

              const SizedBox(height: 15),

              Text(
                'Register Here',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Create your account to get started',
              ),

              const SizedBox(height: 25),

              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAE6E6),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    roleButton('Household', 'CUSTOMER'),
                    roleButton('Business', 'BUSINESS'),
                    roleButton('LPG Dealer', 'DEALER'),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              if (selectedRole == 'BUSINESS')
                buildTextField(
                  'Business Name',
                  businessNameController,
                ),

              buildTextField(
                selectedRole == 'BUSINESS'
                    ? "Contact Person's Name"
                    : 'Name',
                nameController,
              ),

              buildTextField('Phone', phoneController),
              buildTextField('Email', emailController),

              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextField(
                  controller: locationController,
                  readOnly: true,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'Location',
                    hintText:
                    'Tap the location icon to get GPS location',
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.location_on),
                    suffixIcon: IconButton(
                      icon: isGettingLocation
                          ? const CircularProgressIndicator()
                          : const Icon(Icons.my_location),
                      onPressed:
                      isLoading || isGettingLocation
                          ? null
                          : getCurrentLocation,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),

              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                enabled: !isLoading,
                decoration: InputDecoration(
                  labelText: 'Password',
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
                  onPressed: isLoading ? null : registerUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : const Text(
                    'Create Account',
                    style: TextStyle(fontSize: 17),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginPage(),
                    ),
                  );
                },
                child: const Text(
                  'Already have an account? Login',
                  style: TextStyle(
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget roleButton(String title, String role) {
    final isSelected = selectedRole == role;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ElevatedButton(
          onPressed: isLoading
              ? null
              : () {
            setState(() {
              selectedRole = role;
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isSelected
                ? primaryColor
                : const Color(0xFFDCC8C8),
            foregroundColor:
            isSelected ? Colors.white : darkColor,
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          child: Text(
            title,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
  }

  Widget buildTextField(
      String label,
      TextEditingController controller,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        enabled: !isLoading,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
