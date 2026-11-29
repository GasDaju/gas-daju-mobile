
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../authentication/screens/LoginPage.dart';

class dealerProfile extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const dealerProfile({
    super.key,
    required this.profileData,
  });

  @override
  State<dealerProfile> createState() => _dealerProfileState();
}

class _dealerProfileState extends State<dealerProfile> {
  File? selectedImage;

  final ImagePicker picker = ImagePicker();

  final FlutterSecureStorage secureStorage =
  const FlutterSecureStorage();

  final String baseUrl =
      'https://gas-daju-backend.onrender.com';

  Map<String, dynamic> depotData = {};

  bool isLoading = true;
  String? errorMessage;

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  @override
  void initState() {
    super.initState();
    fetchDepotProfile();
  }

  // PICK PROFILE IMAGE

  Future<void> pickProfileImage() async {
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null && mounted) {
      setState(() {
        selectedImage = File(image.path);
      });
    }
  }

  // REFRESH ACCESS TOKEN

  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken =
      await secureStorage.read(key: 'refreshToken');

      if (refreshToken == null) {
        debugPrint('Refresh token not found');
        return null;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/token/refresh/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'refresh': refreshToken,
        }),
      );

      debugPrint('Refresh status: ${response.statusCode}');
      debugPrint('Refresh response: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final newAccessToken = data['access'];

        if (newAccessToken == null) {
          return null;
        }

        await secureStorage.write(
          key: 'accessToken',
          value: newAccessToken,
        );

        return newAccessToken;
      }

      return null;
    } catch (e) {
      debugPrint('Token refresh error: $e');
      return null;
    }
  }

  // FETCH DEPOT PROFILE

  Future<void> fetchDepotProfile() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      String? accessToken =
      await secureStorage.read(key: 'accessToken');

      debugPrint(
        'Profile token exists: ${accessToken != null}',
      );

      if (accessToken == null) {
        if (!mounted) return;

        setState(() {
          errorMessage = 'Please login again';
          isLoading = false;
        });

        return;
      }

      // FIRST PROFILE REQUEST

      var response = await http.get(
        Uri.parse('$baseUrl/api/dealers/profile/'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      debugPrint('Profile status: ${response.statusCode}');
      debugPrint('Profile response: ${response.body}');

      // IF ACCESS TOKEN EXPIRED, REFRESH IT

      if (response.statusCode == 401) {
        debugPrint('Access token expired. Refreshing...');

        accessToken = await refreshAccessToken();

        if (accessToken == null) {
          if (!mounted) return;

          setState(() {
            errorMessage =
            'Session expired. Please login again.';
            isLoading = false;
          });

          return;
        }

        // RETRY PROFILE REQUEST WITH NEW TOKEN

        response = await http.get(
          Uri.parse('$baseUrl/api/dealers/profile/'),
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        );

        debugPrint(
          'Retry profile status: ${response.statusCode}',
        );

        debugPrint(
          'Retry profile response: ${response.body}',
        );
      }

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          depotData = jsonDecode(response.body);
          isLoading = false;
          errorMessage = null;
        });
      } else if (response.statusCode == 401) {
        setState(() {
          errorMessage =
          'Session expired. Please login again.';
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage =
          'Could not load depot information '
              '(${response.statusCode})';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Could not connect to the server';
        isLoading = false;
      });

      debugPrint('Profile error: $e');
    }
  }

  // LOGOUT

  Future<void> logout() async {
    await secureStorage.delete(key: 'accessToken');
    await secureStorage.delete(key: 'refreshToken');

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileData = widget.profileData;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF7F7),
        elevation: 0,
        title: Text(
          'My Profile',
          style: TextStyle(
            color: darkColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: isLoading
          ? Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      )
          : errorMessage != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                color: primaryColor,
                size: 50,
              ),
              const SizedBox(height: 10),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              ElevatedButton(
                onPressed: fetchDepotProfile,
                child: const Text('Retry'),
              ),
              if (errorMessage!.contains('login again')) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: logout,
                  child: const Text('Login Again'),
                ),
              ],
            ],
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // PROFILE HEADER

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7F7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: primaryColor,
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 45,
                          backgroundColor:
                          const Color(0xFFDCC8C8),
                          backgroundImage:
                          selectedImage != null
                              ? FileImage(selectedImage!)
                              : null,
                          child: selectedImage == null
                              ? const Icon(
                            Icons.person,
                            size: 45,
                            color: Color(0xFF480708),
                          )
                              : null,
                        ),
                      ),

                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: pickProfileImage,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Text(
                    depotData['shop_name'] ??
                        profileData['username'] ??
                        'Dealer',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF480708),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'LPG Dealer',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: darkColor,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${depotData['city'] ?? ''}, '
                              '${depotData['address'] ?? 'Location unavailable'}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: darkColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // PERSONAL INFORMATION

            _sectionTitle('Personal Information'),

            const SizedBox(height: 10),

            _infoCard(
              icon: Icons.person_outline,
              title: 'Username',
              value: profileData['username'] ?? 'Not available',
            ),

            _infoCard(
              icon: Icons.person_outline,
              title: 'Owner Name',
              value: depotData['owner_name'] ?? 'Not available',
            ),

            _infoCard(
              icon: Icons.phone_outlined,
              title: 'Account Phone Number',
              value:
              profileData['phone_number'] ?? 'Not available',
            ),

            _infoCard(
              icon: Icons.email_outlined,
              title: 'Email Address',
              value: profileData['email'] ?? 'Not available',
            ),

            _infoCard(
              icon: Icons.phone_outlined,
              title: 'Depot Contact Number',
              value:
              depotData['phone_number'] ?? 'Not available',
            ),

            const SizedBox(height: 20),

            // SHOP INFORMATION

            _sectionTitle('Shop Information'),

            const SizedBox(height: 10),

            _infoCard(
              icon: Icons.store_outlined,
              title: 'Shop Name',
              value: depotData['shop_name'] ?? 'Not available',
            ),

            _infoCard(
              icon: Icons.location_city_outlined,
              title: 'City',
              value: depotData['city'] ?? 'Not available',
            ),

            _infoCard(
              icon: Icons.location_on_outlined,
              title: 'Shop Address',
              value: depotData['address'] ?? 'Not available',
            ),

            const SizedBox(height: 20),

            // ACCOUNT SETTINGS

            _sectionTitle('Account Settings'),

            const SizedBox(height: 10),

            _settingsTile(
              icon: Icons.edit_outlined,
              title: 'Edit Profile',
              subtitle: 'Update your personal information',
              onTap: () {},
            ),

            _settingsTile(
              icon: Icons.lock_outline,
              title: 'Change Password',
              subtitle: 'Update your account password',
              onTap: () {},
            ),

            const SizedBox(height: 20),

            // LOGOUT

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: logout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text(
                      'Logout',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // SECTION TITLE

  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: Color(0xFF480708),
        ),
      ),
    );
  }

  // INFORMATION CARD

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: const Color(0xFFAD3636),
            size: 22,
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF480708),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SETTINGS TILE

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: Colors.grey.shade300,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 5,
          ),
          leading: Icon(
            icon,
            color: const Color(0xFFAD3636),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF480708),
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: Color(0xFF480708),
          ),
        ),
      ),
    );
  }
}
