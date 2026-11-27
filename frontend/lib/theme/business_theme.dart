import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


class BusinessColors{
  static const Color primaryRed=Color (0xFFA83434);
  static const Color darkRed= Color(0xFF8C2A2A);

  static const Color screenBackground = Color(0xFFF5ECEC);
  static const Color headerBackground = Color(0xFFFDF6F6);

  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE3D6D6);
  static const Color strongBorder = Color(0xFF141111);

  static const Color textPrimary = Color(0xFF141111);
  static const Color textSecondary = Color(0xFF5F5757);
}

class BusinessSpacing {
  static const double screenPadding = 16;
  static const double sectionGap = 12;
  static const double cardPadding = 12;
  static const double smallGap = 4;
}

class BusinessTypography {
  static TextStyle heading = GoogleFonts.kadwa(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: BusinessColors.textPrimary,
  );

  static TextStyle body = GoogleFonts.hind(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: BusinessColors.textSecondary,
  );

  static TextStyle button = GoogleFonts.kadwa(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
}

