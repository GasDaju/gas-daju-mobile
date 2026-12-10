
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../authentication/screens/loginPage.dart';

class BusinessProfile extends StatefulWidget {
  final Map<String, dynamic> profileData;
  final VoidCallback? onBack;

  const BusinessProfile({
    super.key,
    required this.profileData,
    this.onBack,
  });

  @override
  State<BusinessProfile> createState() => _BusinessProfileState();
}

class _BusinessProfileState extends State<BusinessProfile> {
  static const FlutterSecureStorage secureStorage =
  FlutterSecureStorage();

  final ImagePicker imagePicker = ImagePicker();

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);
  final Color headerColor = const Color(0xFFFFF7F7);

  static const String baseUrl =
      'https://gas-daju-backend.onrender.com';

  String? profileImagePath;
  String? profileImageUrl;

  String get userIdentifier {
    return widget.profileData['id']?.toString() ??
        widget.profileData['username']?.toString() ??
        'default_business';
  }

  String get imagePathKey =>
      'saved_profile_image_path_$userIdentifier';

  String get imageUrlKey =>
      'saved_profile_image_url_$userIdentifier';

  @override
  void initState() {
    super.initState();
    loadProfileImage();
  }

  // LOAD SAVED PROFILE IMAGE

  Future<void> loadProfileImage() async {
    final savedPath =
    await secureStorage.read(key: imagePathKey);

    final savedUrl =
    await secureStorage.read(key: imageUrlKey);

    if (!mounted) return;

    setState(() {
      profileImagePath = savedPath;
      profileImageUrl = savedUrl;
    });
  }

  // SELECT PROFILE IMAGE

  Future<void> pickProfileImage() async {
    try {
      final XFile? pickedImage = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedImage == null) return;

      await secureStorage.write(
        key: imagePathKey,
        value: pickedImage.path,
      );

      if (!mounted) return;

      setState(() {
        profileImagePath = pickedImage.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update profile picture: $e'),
        ),
      );
    }
  }

  // GET REMOTE IMAGE URL

  String? get fullImageUrl {
    if (profileImageUrl == null ||
        profileImageUrl!.trim().isEmpty) {
      return null;
    }

    if (profileImageUrl!.startsWith('http')) {
      return profileImageUrl;
    }

    return '$baseUrl${profileImageUrl!.startsWith('/') ? '' : '/'}$profileImageUrl';
  }

  // DEFAULT PROFILE IMAGE

  Widget defaultAvatar() {
    return Container(
      width: 90,
      height: 90,
      color: primaryColor,
      child: const Icon(
        Icons.business,
        color: Colors.white,
        size: 45,
      ),
    );
  }

  // PROFILE IMAGE DISPLAY

  Widget buildProfileAvatar() {
    Widget image;

    if (profileImagePath != null &&
        File(profileImagePath!).existsSync()) {
      image = Image.file(
        File(profileImagePath!),
        width: 90,
        height: 90,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return defaultAvatar();
        },
      );
    } else if (fullImageUrl != null) {
      image = Image.network(
        fullImageUrl!,
        width: 90,
        height: 90,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return defaultAvatar();
        },
      );
    } else {
      image = defaultAvatar();
    }

    return GestureDetector(
      onTap: pickProfileImage,
      child: Stack(
        children: [
          Container(
            width: 94,
            height: 94,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: primaryColor,
                width: 3,
              ),
            ),
            child: ClipOval(
              child: image,
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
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
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // GET PROFILE DATA

  String getValue(
      String key, {
        String fallback = 'Not provided',
      }) {
    final value = widget.profileData[key]?.toString().trim();

    if (value == null ||
        value.isEmpty ||
        value == 'null') {
      return fallback;
    }

    return value;
  }

  // SAVE PROFILE (AND PASSWORD) ON THE BACKEND
  // Sends a single PATCH to /api/accounts/profile/ containing the profile
  // fields and, when password fields are included in [body], the password
  // change as well. Returns the updated profile returned by the backend.
  Future<Map<String, dynamic>> _saveProfile(
    Map<String, dynamic> body,
  ) async {
    final token = await secureStorage.read(key: 'accessToken');

    final response = await http.patch(
      Uri.parse('$baseUrl/api/accounts/profile/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );

    Map<String, dynamic> decoded = {};
    try {
      final parsed = jsonDecode(response.body);
      if (parsed is Map<String, dynamic>) decoded = parsed;
    } catch (_) {}

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(decoded));
    }

    return decoded;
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

  void _applyProfile(Map<String, dynamic> profile) {
    if (!mounted) return;
    setState(() {
      widget.profileData.addAll(profile);
    });
  }

  // BACK BUTTON

  void goBack(BuildContext context) {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.pop(context);
    }
  }

  // LOGOUT

  Future<void> logout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text(
            'Are you sure you want to logout from your account?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true) return;

    await secureStorage.delete(key: 'accessToken');
    await secureStorage.delete(key: 'refreshToken');

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
          (route) => false,
    );
  }

  // EDIT PROFILE MODAL
  void _showEditProfileModal() {
    final businessNameController = TextEditingController(text: getValue('business_name', fallback: ''));
    final ownerNameController = TextEditingController(text: getValue('full_name', fallback: ''));
    final phoneController = TextEditingController(text: getValue('phone_number', fallback: ''));
    final emailController = TextEditingController(text: getValue('email', fallback: ''));
    final locationController = TextEditingController(text: getValue('location', fallback: ''));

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
                      controller: businessNameController,
                      decoration: InputDecoration(
                        labelText: 'Business Name',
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
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        labelText: 'Location',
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
                                final newBiz = businessNameController.text.trim();
                                final newOwner = ownerNameController.text.trim();
                                final newPhone = phoneController.text.trim();
                                final newEmail = emailController.text.trim();
                                final newLoc = locationController.text.trim();

                                if (newBiz.isEmpty || newOwner.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Business Name and Owner Name cannot be empty')),
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSaving = true;
                                });

                                try {
                                  final updatedProfile = await _saveProfile({
                                    'business_name': newBiz,
                                    'full_name': newOwner,
                                    'phone_number': newPhone,
                                    'email': newEmail,
                                    'location': newLoc,
                                  });

                                  _applyProfile(updatedProfile);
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
                                        'Could not update profile: ${_cleanError(e)}',
                                      ),
                                    ),
                                  );
                                  return;
                                }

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

                                  final updatedProfile = await _saveProfile(body);
                                  _applyProfile(updatedProfile);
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

  Widget buildSettingsTile({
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
            color: primaryColor,
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: darkColor,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: darkColor,
          ),
        ),
      ),
    );
  }

  // HEADER

  Widget buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: headerColor,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => goBack(context),
            child: Icon(
              Icons.arrow_back,
              size: 24,
              color: darkColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Profile',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: darkColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your business account',
                  style: TextStyle(
                    fontSize: 11,
                    color: darkColor,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.black,
                width: 1.2,
              ),
            ),
            child: const Text(
              'Business',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE INFORMATION ITEM

  Widget profileItem(
      IconData icon,
      String title,
      String value, {
        bool showDivider = true,
      }) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: primaryColor,
              size: 21,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: darkColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (showDivider) ...[
          const SizedBox(height: 14),
          Divider(color: Colors.grey.shade300),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // INFORMATION CARD

  Widget buildInformationCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: darkColor,
            ),
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    final businessName = getValue(
      'business_name',
      fallback: 'Business Account',
    );

    final ownerName = getValue('full_name');

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            buildHeader(context),

            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  25,
                  25,
                  25,
                  25,
                ),
                child: Column(
                  children: [
                    // PROFILE PICTURE

                    buildProfileAvatar(),

                    const SizedBox(height: 8),

                    Text(
                      'Tap the camera icon to change your picture',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // BUSINESS NAME

                    Text(
                      businessName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkColor,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Business Account',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 25),

                    // BUSINESS INFORMATION

                    buildInformationCard(
                      title: 'Business Information',
                      children: [
                        profileItem(
                          Icons.store_outlined,
                          'Business Name',
                          businessName,
                        ),
                        profileItem(
                          Icons.person_outline,
                          'Owner Name',
                          ownerName,
                        ),
                        profileItem(
                          Icons.phone_outlined,
                          'Phone Number',
                          getValue('phone_number'),
                        ),
                        profileItem(
                          Icons.email_outlined,
                          'Email Address',
                          getValue('email'),
                        ),
                        profileItem(
                          Icons.location_on_outlined,
                          'Location',
                          getValue('location'),
                        ),
                        profileItem(
                          Icons.verified_user_outlined,
                          'Account Type',
                          getValue(
                            'role',
                            fallback: 'BUSINESS',
                          ),
                          showDivider: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // ACCOUNT SETTINGS

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Account Settings',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: darkColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    buildSettingsTile(
                      icon: Icons.edit_outlined,
                      title: 'Edit Profile',
                      subtitle: 'Update your business information',
                      onTap: _showEditProfileModal,
                    ),

                    buildSettingsTile(
                      icon: Icons.lock_outline,
                      title: 'Change Password',
                      subtitle: 'Update your account password',
                      onTap: _showChangePasswordModal,
                    ),

                    const SizedBox(height: 25),

                    // LOGOUT BUTTON

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => logout(context),
                        icon: const Icon(Icons.logout),
                        label: const Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
