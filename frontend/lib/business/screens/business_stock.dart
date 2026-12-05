
import 'package:flutter/material.dart';
import '../../theme/business_theme.dart';

class BusinessStock extends StatefulWidget {
  const BusinessStock({super.key});

  @override
  State<BusinessStock> createState() => _BusinessStockState();
}

class _BusinessStockState extends State<BusinessStock> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Domestic',
    'Commercial',
  ];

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
          'Browse Stock',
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
              'Explore LPG Stock',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: BusinessColors.textPrimary,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Browse domestic and commercial LPG products.',
              style: BusinessTypography.body,
            ),

            const SizedBox(height: 20),

            // SEARCH FIELD
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search LPG products...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: BusinessColors.textSecondary,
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
                  ),
                ),
              ),
            ),

            const SizedBox(height: 22),

            // CATEGORY FILTER
            Text(
              'Categories',
              style: BusinessTypography.heading,
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 10,
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;

                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  selectedColor: BusinessColors.primaryRed,
                  backgroundColor: BusinessColors.cardBackground,
                  side: BorderSide(
                    color: isSelected
                        ? BusinessColors.primaryRed
                        : BusinessColors.cardBorder,
                  ),
                  labelStyle: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : BusinessColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // STOCK EMPTY STATE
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
                      Icons.inventory_2_outlined,
                      size: 42,
                      color: BusinessColors.primaryRed,
                    ),
                  ),

                  const SizedBox(height: 18),

                  Text(
                    'No Stock Available',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: BusinessColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Available LPG products will appear here when stock information is provided by dealers.',
                    textAlign: TextAlign.center,
                    style: BusinessTypography.body,
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'No stock records available yet.',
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
