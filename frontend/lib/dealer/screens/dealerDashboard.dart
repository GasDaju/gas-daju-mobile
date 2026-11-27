import 'package:flutter/material.dart';

class dealerDashboard extends StatefulWidget {
  const dealerDashboard({super.key});

  @override
  State<dealerDashboard> createState() => _dealerDashboardState();
}

class dealerDashboardState extends State<dealerDashboard> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0F0),

      body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7F7),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: Color(0xFFF7F7),
                        child: Icon(
                          Icons.person,
                          color: Color(0xFF480708),
                          size: 30,
                        ),
                      ),
                      Text(
                        'LPG Dealer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF480708),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ) ),
    );
  }
}

