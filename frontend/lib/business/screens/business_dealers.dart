
import 'package:flutter/material.dart';
import '../../theme/business_theme.dart';

class BusinessDealers extends StatefulWidget {
  const BusinessDealers({super.key});

  @override
  State<BusinessDealers> createState() => _BusinessDealersState();
}

class _BusinessDealersState extends State<BusinessDealers> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessColors.screenBackground,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: BusinessColors.headerBackground,
        title: Text(
          'Find Dealers',
          style: TextStyle(
            color: BusinessColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Find Gas Dealers',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: BusinessColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Search for dealers to explore available LPG suppliers.',
              style: BusinessTypography.body,
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by dealer name or location',
                hintStyle: TextStyle(
                  color: BusinessColors.textSecondary,
                  fontSize: 13,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: BusinessColors.primaryRed,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                  },
                ),
                filled: true,
                fillColor: BusinessColors.cardBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: BusinessColors.cardBorder,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: BusinessColors.cardBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: BusinessColors.primaryRed,
                    width: 1.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: BusinessColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: BusinessColors.cardBorder,
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor:
                    BusinessColors.primaryRed.withOpacity(0.10),
                    child: Icon(
                      Icons.store_outlined,
                      size: 42,
                      color: BusinessColors.primaryRed,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'No Dealers Available',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: BusinessColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dealer information will appear here when verified dealer records are available.',
                    textAlign: TextAlign.center,
                    style: BusinessTypography.body,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No dealer records available yet.',
                    style: TextStyle(
                      fontSize: 12,
                      color: BusinessColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
