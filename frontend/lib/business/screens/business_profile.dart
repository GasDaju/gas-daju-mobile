
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../theme/business_theme.dart';
import '../../authentication/screens/loginPage.dart';

class BusinessProfile extends StatelessWidget {
  final Map<String, dynamic> profileData;

  const BusinessProfile({
    super.key,
    required this.profileData,
  });

  final FlutterSecureStorage secureStorage =
  const FlutterSecureStorage();

  String getValue(String key, {String fallback = 'Not provided'}) {
    final value = profileData[key]?.toString().trim();

    if (value == null || value.isEmpty || value == 'null') {
      return fallback;
    }

    return value;
  }

  // LOGOUT FUNCTION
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
                backgroundColor: BusinessColors.primaryRed,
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

    // Clear saved login tokens
    await secureStorage.delete(key: 'accessToken');
    await secureStorage.delete(key: 'refreshToken');

    if (!context.mounted) return;

    // Return to Login and remove previous screens
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final businessName = getValue(
      'business_name',
      fallback: 'Business Account',
    );

    final ownerName = getValue('full_name');

    return Scaffold(
      backgroundColor: BusinessColors.screenBackground,

      appBar: AppBar(
        backgroundColor: BusinessColors.headerBackground,
        elevation: 0,
        title: Text(
          'My Profile',
          style: TextStyle(
            color: BusinessColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(
          color: BusinessColors.textPrimary,
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 15),

            // PROFILE AVATAR
            CircleAvatar(
              radius: 45,
              backgroundColor: BusinessColors.primaryRed,
              child: const Icon(
                Icons.business,
                color: Colors.white,
                size: 45,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              businessName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: BusinessColors.textPrimary,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              'Business Account',
              style: TextStyle(
                fontSize: 14,
                color: BusinessColors.textSecondary,
              ),
            ),

            const SizedBox(height: 25),

            // PROFILE INFORMATION
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: BusinessColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: BusinessColors.cardBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Business Information',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: BusinessColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 18),

                  _profileItem(
                    Icons.store,
                    'Business Name',
                    businessName,
                  ),

                  _profileItem(
                    Icons.person,
                    'Owner Name',
                    ownerName,
                  ),

                  _profileItem(
                    Icons.phone,
                    'Phone Number',
                    getValue('phone_number'),
                  ),

                  _profileItem(
                    Icons.email,
                    'Email Address',
                    getValue('email'),
                  ),

                  _profileItem(
                    Icons.location_on,
                    'Location',
                    getValue('location'),
                  ),

                  _profileItem(
                    Icons.verified_user,
                    'Account Type',
                    getValue('role', fallback: 'BUSINESS'),
                    showDivider: false,
                  ),
                ],
              ),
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
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BusinessColors.primaryRed,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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

  // PROFILE INFORMATION ITEM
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
              color: BusinessColors.primaryRed,
              size: 22,
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: BusinessColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: BusinessColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        if (showDivider) ...[
          const SizedBox(height: 14),
          Divider(color: BusinessColors.cardBorder),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
