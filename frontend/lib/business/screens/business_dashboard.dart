
import 'package:flutter/material.dart';

import '../widgets/business_header.dart';
import '../../theme/business_theme.dart';
class BusinessDashboard extends StatelessWidget {
  const BusinessDashboard({super.key});

  static const Color primaryRed = Color(0xFFAD3636);
  static const Color darkRed = Color(0xFF480708);
  static const Color background = Color(0xFFF5F0F0);

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: const Text(
          'Gas Daju',
          style: TextStyle(
            color: darkRed,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _showMessage(context, 'Notifications coming soon'),
            icon: const Icon(Icons.notifications_none, color: darkRed),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: Container(
        color: BusinessColors.screenBackground,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BusinessHeader(),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Your dashboard content will go here.
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
