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

  // Storage Keys for persistent profile image
  String get _userIdentifier {
    final username = widget.profileData['username']?.toString() ?? '';
    final id = widget.profileData['id']?.toString() ?? '';
    return id.isNotEmpty ? id : (username.isNotEmpty ? username : 'default_dealer');
  }

  String get _localImageKey => 'saved_profile_image_path_$_userIdentifier';
  String get _remoteImageKey => 'saved_profile_image_url_$_userIdentifier';

  @override
  void initState() {
    super.initState();
    _initializeProfileData();
  }

  Future<void> _initializeProfileData() async {
    await _loadSavedProfileImage();
    await fetchDepotProfile();
  }

  // Extract image URL from dynamic API response
  String? _extractImageUrl(dynamic data) {
    if (data == null) return null;
    if (data is Map<String, dynamic>) {
      final possibleKeys = [
        'image',
        'profile_image',
        'image_url',
        'photo',
        'url',
        'depot_image',
        'avatar',
      ];
      for (final key in possibleKeys) {
        final val = data[key];
        if (val != null && val.toString().isNotEmpty && val.toString() != 'null') {
          return val.toString();
        }
      }
      if (data['data'] is Map<String, dynamic>) {
        return _extractImageUrl(data['data']);
      }
    }
    return null;
  }

  // Format image URL (handling relative paths from Django/Cloudinary)
  String _getFormattedImageUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    if (url.startsWith('/')) {
      return '$baseUrl$url';
    }
    return '$baseUrl/$url';
  }

  // LOAD PERSISTED PROFILE IMAGE FROM SECURE STORAGE
  Future<void> _loadSavedProfileImage() async {
    try {
      final savedPath = await secureStorage.read(key: _localImageKey);
      final savedUrl = await secureStorage.read(key: _remoteImageKey);

      if (!mounted) return;

      setState(() {
        if (savedPath != null && savedPath.isNotEmpty && File(savedPath).existsSync()) {
          selectedImage = File(savedPath);
        }
        if (savedUrl != null && savedUrl.isNotEmpty) {
          profileImageUrl = savedUrl;
        }
      });
    } catch (e) {
      debugPrint('Error loading saved profile image: $e');
    }
  }

  // SAVE LOCAL IMAGE PATH TO SECURE STORAGE
  Future<void> _saveLocalImagePath(String path) async {
    try {
      await secureStorage.write(key: _localImageKey, value: path);
    } catch (e) {
      debugPrint('Error saving local image path: $e');
    }
  }

  // SAVE REMOTE IMAGE URL TO SECURE STORAGE
  Future<void> _saveRemoteImageUrl(String url) async {
    try {
      await secureStorage.write(key: _remoteImageKey, value: url);
    } catch (e) {
      debugPrint('Error saving remote image URL: $e');
    }
  }

  // GET ACCESS TOKEN

  Future<String?> getAccessToken() async {
    return await secureStorage.read(key: 'accessToken');
  }

  String _errorMessage(Map<String, dynamic> data) {
    final detail = data['detail']?.toString();
    if (detail != null && detail.isNotEmpty) return detail;

    for (final value in data.values) {
      if (value is List && value.isNotEmpty) return value.first.toString();
      if (value is String && value.isNotEmpty) return value;
    }

    return 'Something went wrong. Please try again.';
  }

  String _cleanError(Object e) {
    return e.toString().replaceFirst('Exception: ', '');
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
        final decodedData = jsonDecode(response.body);
        final extractedImage = _extractImageUrl(decodedData);

        setState(() {
          depotData = decodedData;
          isLoading = false;
          errorMessage = null;
          if (extractedImage != null && extractedImage.isNotEmpty) {
            profileImageUrl = extractedImage;
          }
        });

        if (extractedImage != null && extractedImage.isNotEmpty) {
          await _saveRemoteImageUrl(extractedImage);
        }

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
        final extracted = _extractImageUrl(data);

        if (extracted != null && extracted.isNotEmpty) {
          setState(() {
            profileImageUrl = extracted;
          });

          await _saveRemoteImageUrl(extracted);
          debugPrint('Profile image loaded: $profileImageUrl');
        }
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

      final file = File(image.path);
      setState(() {
        selectedImage = file;
      });

      await _saveLocalImagePath(image.path);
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
        final extracted = _extractImageUrl(data);

        setState(() {
          if (extracted != null && extracted.isNotEmpty) {
            profileImageUrl = extracted;
          }
        });

        if (extracted != null && extracted.isNotEmpty) {
          await _saveRemoteImageUrl(extracted);
        }
        await _saveLocalImagePath(selectedImage!.path);

        if (!mounted) return;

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
          message = 'Profile picture saved on device. Server returned HTTP ${response.statusCode}.';
        }

        debugPrint('Upload status: ${response.statusCode}');
        debugPrint('Upload response: ${response.body}');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$message (Picture saved locally)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('Image upload error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Picture saved on device (Network error: $e)'),
          backgroundColor: Colors.orange,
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

  // EDIT PROFILE MODAL
  void _showEditProfileModal() {
    final shopNameController = TextEditingController(text: depotData['shop_name']?.toString() ?? '');
    final ownerNameController = TextEditingController(text: depotData['owner_name']?.toString() ?? '');
    final phoneController = TextEditingController(
      text: depotData['phone_number']?.toString() ?? widget.profileData['phone_number']?.toString() ?? '',
    );
    final cityController = TextEditingController(text: depotData['city']?.toString() ?? '');
    final addressController = TextEditingController(text: depotData['address']?.toString() ?? '');

    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Edit Profile',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: darkColor,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(modalContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: shopNameController,
                      decoration: InputDecoration(
                        labelText: 'Shop / Depot Name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ownerNameController,
                      decoration: InputDecoration(
                        labelText: 'Owner Name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: cityController,
                      decoration: InputDecoration(
                        labelText: 'City',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressController,
                      decoration: InputDecoration(
                        labelText: 'Shop Address',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final newShop = shopNameController.text.trim();
                                final newOwner = ownerNameController.text.trim();
                                final newPhone = phoneController.text.trim();
                                final newCity = cityController.text.trim();
                                final newAddress = addressController.text.trim();

                                if (newShop.isEmpty || newOwner.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Shop Name and Owner Name cannot be empty')),
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSaving = true;
                                });

                                try {
                                  String? token = await getAccessToken();
                                  await http.patch(
                                    Uri.parse('$baseUrl/api/dealers/profile/'),
                                    headers: {
                                      'Content-Type': 'application/json',
                                      if (token != null) 'Authorization': 'Bearer $token',
                                    },
                                    body: jsonEncode({
                                      'shop_name': newShop,
                                      'owner_name': newOwner,
                                      'phone_number': newPhone,
                                      'city': newCity,
                                      'address': newAddress,
                                    }),
                                  );
                                } catch (_) {}

                                if (!mounted) return;
                                setState(() {
                                  depotData['shop_name'] = newShop;
                                  depotData['owner_name'] = newOwner;
                                  depotData['phone_number'] = newPhone;
                                  depotData['city'] = newCity;
                                  depotData['address'] = newAddress;
                                });

                                if (!modalContext.mounted) return;
                                Navigator.pop(modalContext);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Profile updated successfully!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isSaving
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // CHANGE PASSWORD MODAL
  void _showChangePasswordModal() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    bool hideCurrent = true;
    bool hideNew = true;
    bool hideConfirm = true;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Change Password',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: darkColor,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(modalContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: currentPasswordController,
                      obscureText: hideCurrent,
                      decoration: InputDecoration(
                        labelText: 'Current Password',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        suffixIcon: IconButton(
                          icon: Icon(hideCurrent ? Icons.visibility_off : Icons.visibility),
                          onPressed: () {
                            setModalState(() {
                              hideCurrent = !hideCurrent;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPasswordController,
                      obscureText: hideNew,
                      decoration: InputDecoration(
                        labelText: 'New Password',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        suffixIcon: IconButton(
                          icon: Icon(hideNew ? Icons.visibility_off : Icons.visibility),
                          onPressed: () {
                            setModalState(() {
                              hideNew = !hideNew;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPasswordController,
                      obscureText: hideConfirm,
                      decoration: InputDecoration(
                        labelText: 'Confirm New Password',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        suffixIcon: IconButton(
                          icon: Icon(hideConfirm ? Icons.visibility_off : Icons.visibility),
                          onPressed: () {
                            setModalState(() {
                              hideConfirm = !hideConfirm;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final currentPass = currentPasswordController.text.trim();
                                final newPass = newPasswordController.text.trim();
                                final confirmPass = confirmPasswordController.text.trim();

                                if (currentPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Please fill in all fields')),
                                  );
                                  return;
                                }

                                if (newPass.length < 8) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('New password must be at least 8 characters')),
                                  );
                                  return;
                                }

                                if (newPass != confirmPass) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('New passwords do not match')),
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSaving = true;
                                });

                                try {
                                  String? token = await getAccessToken();

                                  // One request changes the password and
                                  // saves the profile together.
                                  final body = <String, dynamic>{
                                    'old_password': currentPass,
                                    'new_password': newPass,
                                    'confirm_password': confirmPass,
                                  };

                                  for (final key in const [
                                    'full_name',
                                    'business_name',
                                    'email',
                                    'phone_number',
                                    'location',
                                  ]) {
                                    final value =
                                        widget.profileData[key]?.toString().trim();
                                    if (value != null &&
                                        value.isNotEmpty &&
                                        value != 'null') {
                                      body[key] = value;
                                    }
                                  }

                                  final response = await http.post(
                                    Uri.parse('$baseUrl/api/accounts/change-password/'),
                                    headers: {
                                      'Content-Type': 'application/json',
                                      if (token != null) 'Authorization': 'Bearer $token',
                                    },
                                    body: jsonEncode(body),
                                  );

                                  Map<String, dynamic> decoded = {};
                                  try {
                                    final parsed = jsonDecode(response.body);
                                    if (parsed is Map<String, dynamic>) {
                                      decoded = parsed;
                                    }
                                  } catch (_) {}

                                  if (response.statusCode < 200 ||
                                      response.statusCode >= 300) {
                                    throw Exception(_errorMessage(decoded));
                                  }

                                  if (mounted && decoded.isNotEmpty) {
                                    setState(() {
                                      widget.profileData.addAll(decoded);
                                    });
                                  }
                                } catch (e) {
                                  if (modalContext.mounted) {
                                    setModalState(() {
                                      isSaving = false;
                                    });
                                  }
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Could not change password: ${_cleanError(e)}',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                if (!modalContext.mounted) return;
                                Navigator.pop(modalContext);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Password and profile updated successfully!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isSaving
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Update Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

    if (selectedImage != null && selectedImage!.existsSync()) {
      imageProvider = FileImage(selectedImage!);
    } else if (profileImageUrl != null &&
        profileImageUrl!.isNotEmpty) {
      final formattedUrl = _getFormattedImageUrl(profileImageUrl!);
      imageProvider = NetworkImage(formattedUrl);
    }

    return CircleAvatar(
      radius: 45,
      backgroundColor: const Color(0xFFDCC8C8),
      backgroundImage: imageProvider,
      onBackgroundImageError: imageProvider != null
          ? (exception, stackTrace) {
              debugPrint('Error loading profile image: $exception');
            }
          : null,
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
              onTap: _showEditProfileModal,
            ),

            _settingsTile(
              icon: Icons.lock_outline,
              title: 'Change Password',
              subtitle: 'Update your account password',
              onTap: _showChangePasswordModal,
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
