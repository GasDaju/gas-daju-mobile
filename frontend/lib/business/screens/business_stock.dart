
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../theme/business_theme.dart';

class BusinessStock extends StatefulWidget {
  const BusinessStock({super.key});

  @override
  State<BusinessStock> createState() => _BusinessStockState();
}

class _BusinessStockState extends State<BusinessStock> {
  final TextEditingController _searchController =
  TextEditingController();

  final FlutterSecureStorage secureStorage =
  const FlutterSecureStorage();

  final String baseUrl = 'http://10.0.2.2:8000';

  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Domestic',
    'Commercial',
  ];

  List<dynamic> stockItems = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchStock();

    _searchController.addListener(() {
      setState(() {});
    });
  }

  Future<void> fetchStock() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final token = await secureStorage.read(
        key: 'accessToken',
      );

      if (token == null || token.isEmpty) {
        throw Exception('Please login again.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/inventory/customer/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          stockItems = decoded is List
              ? decoded
              : decoded['results'] ?? [];
          isLoading = false;
        });
      } else if (response.statusCode == 401) {
        throw Exception('Session expired. Please login again.');
      } else if (response.statusCode == 403) {
        throw Exception('You do not have permission to view stock.');
      } else {
        throw Exception(
          'Failed to load stock (${response.statusCode}).',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  List<dynamic> get filteredStock {
    return stockItems.where((item) {
      final brand =
          item['brand']?.toString().toLowerCase() ?? '';

      final dealerData = item['dealer'];
      final dealer = dealerData is Map
          ? dealerData['shop_name']?.toString().toLowerCase() ?? ''
          : '';

      final query = _searchController.text.toLowerCase();

      final matchesSearch =
          brand.contains(query) || dealer.contains(query);

      final type =
          item['cylinder_type']?.toString().toUpperCase() ?? '';

      final matchesCategory =
          _selectedCategory == 'All' ||
              type == _selectedCategory.toUpperCase();

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredStock;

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
        actions: [
          IconButton(
            onPressed: isLoading ? null : fetchStock,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh stock',
          ),
        ],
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

            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search LPG products or dealers...',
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
                ),
              ),
            ),

            const SizedBox(height: 22),

            Text(
              'Categories',
              style: BusinessTypography.heading,
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 10,
              children: _categories.map((category) {
                final selected =
                    _selectedCategory == category;

                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  selectedColor: BusinessColors.primaryRed,
                  backgroundColor: BusinessColors.cardBackground,
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.white
                        : BusinessColors.textPrimary,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )

            else if (errorMessage != null)
              _buildMessage(
                Icons.error_outline,
                'Unable to Load Stock',
                errorMessage!,
                showRetry: true,
              )

            else if (items.isEmpty)
                _buildMessage(
                  Icons.inventory_2_outlined,
                  'No Stock Found',
                  'No products match your search or selected category.',
                )

              else ...[
                  Text(
                    '${items.length} Stock Records Available',
                    style: BusinessTypography.heading,
                  ),

                  const SizedBox(height: 14),

                  ...items.map((item) {
                    final brand = item['brand']?.toString() ?? 'Unknown';
                    final type = item['cylinder_type']
                        ?.toString()
                        .toUpperCase() ??
                        'UNKNOWN';

                    final quantity =
                        item['available_quantity']?.toString() ?? '0';

                    final dealerData = item['dealer'];

                    final dealerName = dealerData is Map
                        ? dealerData['shop_name']?.toString() ??
                        'Dealer'
                        : 'Dealer #${dealerData ?? ''}';

                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: BusinessColors.cardBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: BusinessColors.cardBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                            BusinessColors.primaryRed.withOpacity(0.1),
                            child: Icon(
                              Icons.propane_tank_outlined,
                              color: BusinessColors.primaryRed,
                            ),
                          ),

                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  brand,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: BusinessColors.textPrimary,
                                  ),
                                ),

                                const SizedBox(height: 5),

                                Text(
                                  '$type Cylinder',
                                  style: BusinessTypography.body,
                                ),

                                const SizedBox(height: 4),

                                Text(
                                  dealerName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: BusinessColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Column(
                            children: [
                              Text(
                                quantity,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: BusinessColors.primaryRed,
                                ),
                              ),
                              const Text(
                                'Available',
                                style: TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(
      IconData icon,
      String title,
      String message, {
        bool showRetry = false,
      }) {
    return Container(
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
          Icon(
            icon,
            size: 42,
            color: BusinessColors.primaryRed,
          ),

          const SizedBox(height: 14),

          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: BusinessColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            message,
            textAlign: TextAlign.center,
            style: BusinessTypography.body,
          ),

          if (showRetry) ...[
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: fetchStock,
              child: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }
}
