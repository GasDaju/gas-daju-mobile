
import 'package:flutter/material.dart';
import '../../theme/business_theme.dart';

class BusinessProfile extends StatelessWidget {
  final Map<String, dynamic> profileData;

  const BusinessProfile({
    super.key,
    required this.profileData,
  });

  String getValue(String key, {String fallback = 'Not provided'}) {
    final value = profileData[key]?.toString().trim();

    if (value == null || value.isEmpty || value == 'null') {
      return fallback;
    }

    return value;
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

            // Profile avatar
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

            // Profile information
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

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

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
