
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../authentication/screens/loginPage.dart';

class BusinessProfile extends StatelessWidget {
  final Map<String, dynamic> profileData;
  final VoidCallback? onBack;

  const BusinessProfile({
    super.key,
    required this.profileData,
    this.onBack,
  });

  static const FlutterSecureStorage secureStorage =
  FlutterSecureStorage();

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);
  final Color headerColor = const Color(0xFFFFF7F7);

  String _getValue(
      String key, {
        String fallback = 'Not provided',
      }) {
    final value = profileData[key]?.toString().trim();

    if (value == null || value.isEmpty || value == 'null') {
      return fallback;
    }

    return value;
  }

  void _goBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
    } else {
      Navigator.pop(context);
    }
  }

  // LOGOUT

  Future<void> _logout(BuildContext context) async {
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

  // HEADER

  Widget _buildHeader(BuildContext context) {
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
            onTap: () => _goBack(context),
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

  // PROFILE ITEM

  Widget _profileItem(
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

  // PROFILE INFORMATION CARD

  Widget _buildInformationCard({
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
    final businessName = _getValue(
      'business_name',
      fallback: 'Business Account',
    );

    final ownerName = _getValue('full_name');

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),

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
                    // PROFILE AVATAR

                    CircleAvatar(
                      radius: 45,
                      backgroundColor: primaryColor,
                      child: const Icon(
                        Icons.business,
                        color: Colors.white,
                        size: 45,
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

                    _buildInformationCard(
                      title: 'Business Information',
                      children: [
                        _profileItem(
                          Icons.store_outlined,
                          'Business Name',
                          businessName,
                        ),

                        _profileItem(
                          Icons.person_outline,
                          'Owner Name',
                          ownerName,
                        ),

                        _profileItem(
                          Icons.phone_outlined,
                          'Phone Number',
                          _getValue('phone_number'),
                        ),

                        _profileItem(
                          Icons.email_outlined,
                          'Email Address',
                          _getValue('email'),
                        ),

                        _profileItem(
                          Icons.location_on_outlined,
                          'Location',
                          _getValue('location'),
                        ),

                        _profileItem(
                          Icons.verified_user_outlined,
                          'Account Type',
                          _getValue(
                            'role',
                            fallback: 'BUSINESS',
                          ),
                          showDivider: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // LOGOUT BUTTON

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => _logout(context),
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
