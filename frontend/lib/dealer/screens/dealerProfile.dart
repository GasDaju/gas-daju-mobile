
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

  String? profileImageUrl;

  final ImagePicker picker = ImagePicker();

  final FlutterSecureStorage secureStorage =
  const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  Map<String, dynamic> depotData = {};

  bool isLoading = true;
  bool isUploadingImage = false;

  String? errorMessage;

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  @override
  void initState() {
    super.initState();
    fetchDepotProfile();
  }

  // GET ACCESS TOKEN

  Future<String?> getAccessToken() async {
    return await secureStorage.read(key: 'accessToken');
  }

  // REFRESH ACCESS TOKEN

  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken =
      await secureStorage.read(key: 'refreshToken');

      if (refreshToken == null) {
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
      String? accessToken = await getAccessToken();

      if (accessToken == null) {
        if (!mounted) return;

        setState(() {
          errorMessage = 'Please login again';
          isLoading = false;
        });

        return;
      }

      var response = await http.get(
        Uri.parse('$baseUrl/api/dealers/profile/'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 401) {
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

        response = await http.get(
          Uri.parse('$baseUrl/api/dealers/profile/'),
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        );
      }

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          depotData = jsonDecode(response.body);
          isLoading = false;
          errorMessage = null;
        });

        // Load saved profile picture
        await fetchProfileImage();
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

  // FETCH SAVED PROFILE IMAGE

  Future<void> fetchProfileImage() async {
    try {
      String? accessToken = await getAccessToken();

      if (accessToken == null) return;

      var response = await http.get(
        Uri.parse('$baseUrl/api/dealers/profile/image/'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 401) {
        accessToken = await refreshAccessToken();

        if (accessToken == null) return;

        response = await http.get(
          Uri.parse('$baseUrl/api/dealers/profile/image/'),
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        );
      }

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          profileImageUrl = data['image'];
        });

        debugPrint('Profile image loaded: $profileImageUrl');
      } else {
        debugPrint(
          'Image fetch failed: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('Profile image error: $e');
    }
  }

  // PICK AND UPLOAD PROFILE IMAGE

  Future<void> pickProfileImage() async {
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image == null || !mounted) return;

      setState(() {
        selectedImage = File(image.path);
      });

      await uploadProfileImage();
    } catch (e) {
      debugPrint('Image selection error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not select image'),
        ),
      );
    }
  }

  // UPLOAD IMAGE TO DJANGO / CLOUDINARY

  Future<void> uploadProfileImage() async {
    if (selectedImage == null) return;

    if (!mounted) return;

    setState(() {
      isUploadingImage = true;
    });

    try {
      String? accessToken = await getAccessToken();

      if (accessToken == null) {
        throw Exception('Please login again');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/dealers/profile/image/'),
      );

      request.headers['Authorization'] =
      'Bearer $accessToken';

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          selectedImage!.path,
        ),
      );

      var streamedResponse = await request.send();

      var response =
      await http.Response.fromStream(streamedResponse);

      // Refresh token if expired

      if (response.statusCode == 401) {
        accessToken = await refreshAccessToken();

        if (accessToken == null) {
          throw Exception(
            'Session expired. Please login again.',
          );
        }

        request = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/api/dealers/profile/image/'),
        );

        request.headers['Authorization'] =
        'Bearer $accessToken';

        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            selectedImage!.path,
          ),
        );

        streamedResponse = await request.send();

        response =
        await http.Response.fromStream(streamedResponse);
      }

      debugPrint('Image upload status: ${response.statusCode}');
      debugPrint('Image upload response: ${response.body}');

      if (!mounted) return;

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        final data = jsonDecode(response.body);

        setState(() {
          profileImageUrl = data['image'];
          selectedImage = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Profile picture uploaded successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        String message;

        try {
          final data = jsonDecode(response.body);

          if (data is Map) {
            message = (
                data['error'] ??
                    data['detail'] ??
                    data['message'] ??
                    'Image upload failed'
            ).toString();
          } else {
            message = data.toString();
          }
        } catch (_) {
          message =
          'Server returned an unexpected response '
              '(HTTP ${response.statusCode}). '
              'Please check the backend endpoint.';
        }

        debugPrint('Upload status: ${response.statusCode}');
        debugPrint('Upload response: ${response.body}');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: primaryColor,
          ),
        );
      }
    } catch (e) {
      debugPrint('Image upload error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Image upload failed: $e'),
          backgroundColor: primaryColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploadingImage = false;
        });
      }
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

  // DISPLAY PROFILE PICTURE

  Widget buildProfilePicture() {
    ImageProvider? imageProvider;

    if (selectedImage != null) {
      imageProvider = FileImage(selectedImage!);
    } else if (profileImageUrl != null &&
        profileImageUrl!.isNotEmpty) {
      imageProvider = NetworkImage(profileImageUrl!);
    }

    return CircleAvatar(
      radius: 45,
      backgroundColor: const Color(0xFFDCC8C8),
      backgroundImage: imageProvider,
      child: imageProvider == null
          ? const Icon(
        Icons.person,
        size: 45,
        color: Color(0xFF480708),
      )
          : null,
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
    required dynamic value,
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
                  value?.toString() ?? 'Not available',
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
            style: const TextStyle(fontSize: 12),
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
                        child: buildProfilePicture(),
                      ),

                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: isUploadingImage
                              ? null
                              : pickProfileImage,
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
                            child: isUploadingImage
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                                : const Icon(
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
              value: profileData['username'],
            ),

            _infoCard(
              icon: Icons.person_outline,
              title: 'Owner Name',
              value: depotData['owner_name'],
            ),

            _infoCard(
              icon: Icons.phone_outlined,
              title: 'Account Phone Number',
              value: profileData['phone_number'],
            ),

            _infoCard(
              icon: Icons.email_outlined,
              title: 'Email Address',
              value: profileData['email'],
            ),

            _infoCard(
              icon: Icons.phone_outlined,
              title: 'Depot Contact Number',
              value: depotData['phone_number'],
            ),

            const SizedBox(height: 20),

            // SHOP INFORMATION

            _sectionTitle('Shop Information'),
            const SizedBox(height: 10),

            _infoCard(
              icon: Icons.store_outlined,
              title: 'Shop Name',
              value: depotData['shop_name'],
            ),

            _infoCard(
              icon: Icons.location_city_outlined,
              title: 'City',
              value: depotData['city'],
            ),

            _infoCard(
              icon: Icons.location_on_outlined,
              title: 'Shop Address',
              value: depotData['address'],
            ),

            const SizedBox(height: 20),

            // ACCOUNT SETTINGS

            _sectionTitle('Account Settings'),
            const SizedBox(height: 10),

            _settingsTile(
              icon: Icons.edit_outlined,
              title: 'Edit Profile',
              subtitle: 'Update your personal information',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Edit Profile will be available soon.',
                    ),
                  ),
                );
              },
            ),

            _settingsTile(
              icon: Icons.lock_outline,
              title: 'Change Password',
              subtitle: 'Update your account password',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Change Password will be available soon.',
                    ),
                  ),
                );
              },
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
}
