import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/business_theme.dart';

class BusinessHeader extends StatelessWidget {
  final String businessName;

  const BusinessHeader({
    super.key,
    required this.businessName,
  });

  @override
  Widget build(BuildContext context) {
    final String displayName = businessName.trim().isNotEmpty
        ? businessName.trim()
        : 'Business Account';

    return Container(
      color: BusinessColors.headerBackground,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Profile picture
              CircleAvatar(
                radius: 22,
                backgroundColor: BusinessColors.cardBorder,
                child: const Icon(
                  Icons.person,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(width: 10),

              // Gas Daju logo
              Image.asset(
                'assets/images/logo.png',
                width: 32,
                height: 40,
                fit: BoxFit.contain,
              ),

              const SizedBox(width: 8),

              // Brand name and tagline
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GasDaju',
                      style: GoogleFonts.kadwa(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: BusinessColors.darkRed,
                      ),
                    ),
                    Text(
                      'ग्यास चाहियो? दाइलाई सोध!',
                      style: GoogleFonts.hind(
                        fontSize: 11,
                        color: BusinessColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Business badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: BusinessColors.primaryRed,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: BusinessColors.strongBorder,
                  ),
                ),
                child: Text(
                  'Business',
                  style: GoogleFonts.kadwa(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Notification button
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: BusinessColors.primaryRed,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: BusinessColors.strongBorder,
                  ),
                ),
                child: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Welcome back!',
            style: GoogleFonts.hind(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: BusinessColors.textSecondary,
            ),
          ),

          Text(
            displayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.kadwa(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: BusinessColors.textPrimary,
            ),
          ),

          Text(
            'Manage your gas supply with ease.',
            style: GoogleFonts.hind(
              fontSize: 13,
              color: BusinessColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}