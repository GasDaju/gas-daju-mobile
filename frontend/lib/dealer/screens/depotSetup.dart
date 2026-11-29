
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dealerDashboard.dart';

class DepotSetup extends StatefulWidget {
  const DepotSetup({super.key});

  @override
  State<DepotSetup> createState() => _DepotSetupState();
}

class _DepotSetupState extends State<DepotSetup> {
  final shopNameController = TextEditingController();
  final ownerNameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final cityController = TextEditingController();

  final FlutterSecureStorage secureStorage =
  const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);

  bool isLoading = false;

  @override
  void dispose() {
    shopNameController.dispose();
    ownerNameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    cityController.dispose();
    super.dispose();
  }

  // SAVE DEPOT INFORMATION
  Future<void> saveDepot() async {
    if (shopNameController.text.trim().isEmpty ||
        ownerNameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        addressController.text.trim().isEmpty ||
        cityController.text.trim().isEmpty) {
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
      // Step 1: Get access token
      final accessToken =
      await secureStorage.read(key: 'accessToken');

      if (accessToken == null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login again'),
          ),
        );
        return;
      }

      // Step 2: Save depot information
      final response = await http.post(
        Uri.parse('$baseUrl/api/dealers/profile/create/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'shop_name': shopNameController.text.trim(),
          'owner_name': ownerNameController.text.trim(),
          'phone_number': phoneController.text.trim(),
          'address': addressController.text.trim(),
          'city': cityController.text.trim(),
        }),
      );

      if (!mounted) return;

      // Step 3: Check if depot was saved
      if (response.statusCode == 201) {
        // Step 4: Fetch account profile
        final profileResponse = await http.get(
          Uri.parse('$baseUrl/api/accounts/profile/'),
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        );

        if (!mounted) return;

        if (profileResponse.statusCode == 200) {
          final profileData = jsonDecode(profileResponse.body);

          // Step 5: Navigate to dealer dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => dealerDashboard(
                profileData: profileData,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Depot saved, but could not load dashboard',
              ),
            ),
          );
        }
      } else {
        debugPrint('Depot response: ${response.body}');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to save: ${response.statusCode}',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not connect to the server'),
        ),
      );

      debugPrint('Depot error: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // TEXT FIELD BUILDER
  Widget buildField(
      String label,
      TextEditingController controller,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Enter $label',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: darkColor,
                width: 2,
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0F0),

      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        title: const Text('Depot Setup'),
        automaticallyImplyLeading: false,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set up your depot',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF480708),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Enter your LPG store information. '
                  'These details will be displayed on your dealer profile.',
              style: TextStyle(fontSize: 14),
            ),

            const SizedBox(height: 25),

            buildField(
              'Depot / Store Name',
              shopNameController,
            ),

            buildField(
              'Owner Name',
              ownerNameController,
            ),

            buildField(
              'Depot Contact Number',
              phoneController,
            ),

            buildField(
              'Depot Address',
              addressController,
            ),

            buildField(
              'City',
              cityController,
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFDCC8C8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on,
                    color: Color(0xFF480708),
                  ),

                  SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Your depot location will remain saved '
                          'as your store location. It will not track '
                          'your live phone location.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : saveDepot,

                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                child: isLoading
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text(
                  'Save Depot Information',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}