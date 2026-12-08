
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../theme/business_theme.dart';

class BusinessStock extends StatefulWidget {
  final VoidCallback? onBack;

  const BusinessStock({
    super.key,
    this.onBack,
  });

  @override
  State<BusinessStock> createState() => _BusinessStockState();
}

class _BusinessStockState extends State<BusinessStock> {
  final TextEditingController _searchController =
  TextEditingController();

  final FlutterSecureStorage _secureStorage =
  const FlutterSecureStorage();

  final String baseUrl =
      'https://gas-daju-backend.onrender.com';

  final List<String> _categories = [
    'All',
    'Domestic',
    'Commercial',
  ];

  String _selectedCategory = 'All';

  List<dynamic> stockItems = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    fetchStock();

    _searchController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // BACK TO DASHBOARD

  void _goBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.pop(context);
    }
  }

  // FETCH STOCK FROM API

  Future<void> fetchStock() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final token = await _secureStorage.read(
        key: 'accessToken',
      );

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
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

        final List<dynamic> records = decoded is List
            ? decoded
            : decoded is Map
            ? decoded['results'] ?? []
            : [];

        if (!mounted) return;

        setState(() {
          stockItems = records;
          isLoading = false;
          errorMessage = null;
        });
      } else if (response.statusCode == 401) {
        throw Exception(
          'Session expired. Please log in again.',
        );
      } else if (response.statusCode == 403) {
        throw Exception(
          'You do not have permission to view stock.',
        );
      } else {
        throw Exception(
          'Failed to load stock (${response.statusCode}).',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage =
            e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  // SEARCH AND CATEGORY FILTER

  List<dynamic> get filteredStock {
    final query = _searchController.text.toLowerCase();

    return stockItems.where((item) {
      final brand =
          item['brand']?.toString().toLowerCase() ?? '';

      final dealerData = item['dealer'];

      final dealer = dealerData is Map
          ? dealerData['shop_name']
          ?.toString()
          .toLowerCase() ??
          ''
          : '';

      final type =
          item['cylinder_type']?.toString().toUpperCase() ?? '';

      final matchesSearch =
          brand.contains(query) || dealer.contains(query);

      final matchesCategory =
          _selectedCategory == 'All' ||
              type == _selectedCategory.toUpperCase();

      return matchesSearch && matchesCategory;
    }).toList();
  }

  // CUSTOM HEADER

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 18,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF7F7),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _goBack,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFAD3636),
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                size: 17,
                color: Color(0xFF480708),
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Browse Stock',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF480708),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Explore available LPG cylinders',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade700,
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
              color: const Color(0xFFAD3636),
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

  // SEARCH FIELD

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE0DADA),
        ),
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search products or dealers...',
          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: Color(0xFFAD3636),
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
            onPressed: _searchController.clear,
            icon: const Icon(Icons.close),
          )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 15,
          ),
        ),
      ),
    );
  }

  // CATEGORY FILTERS

  Widget _buildCategoryFilters() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: _categories.map((category) {
        final selected = _selectedCategory == category;

        return ChoiceChip(
          label: Text(category),
          selected: selected,
          selectedColor: const Color(0xFFAD3636),
          backgroundColor: Colors.white,
          side: BorderSide(
            color: selected
                ? const Color(0xFFAD3636)
                : const Color(0xFFE0DADA),
          ),
          labelStyle: TextStyle(
            color: selected
                ? Colors.white
                : const Color(0xFF480708),
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) {
            setState(() {
              _selectedCategory = category;
            });
          },
        );
      }).toList(),
    );
  }

  // STOCK CARD

  Widget _buildStockCard(dynamic item) {
    final brand = item['brand']?.toString() ?? 'Unknown';

    final type =
        item['cylinder_type']?.toString().toUpperCase() ??
            'UNKNOWN';

    final quantity =
        item['available_quantity']?.toString() ?? '0';

    final dealerData = item['dealer'];

    final dealerName = dealerData is Map
        ? dealerData['shop_name']?.toString() ?? 'Dealer'
        : 'Dealer #${dealerData ?? ''}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE0DADA),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFAD3636)
                  .withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.propane_tank_outlined,
              color: Color(0xFFAD3636),
              size: 26,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brand,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF480708),
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '$type Cylinder',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  children: [
                    Icon(
                      Icons.store_outlined,
                      size: 14,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        dealerName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Column(
            children: [
              Text(
                quantity,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFAD3636),
                ),
              ),
              Text(
                'Available',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // LOADING / ERROR / EMPTY MESSAGE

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
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE0DADA),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 42,
            color: const Color(0xFFAD3636),
          ),

          const SizedBox(height: 14),

          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF480708),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
            ),
          ),

          if (showRetry) ...[
            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: fetchStock,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAD3636),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    final items = filteredStock;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F0F0),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFFAD3636),
                onRefresh: fetchStock,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    22,
                    20,
                    25,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Explore LPG Stock',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF480708),
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Browse available domestic and commercial LPG cylinders.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),

                      const SizedBox(height: 22),

                      _buildSearchField(),

                      const SizedBox(height: 22),

                      const Text(
                        'Cylinder Category',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF480708),
                        ),
                      ),

                      const SizedBox(height: 12),

                      _buildCategoryFilters(),

                      const SizedBox(height: 24),

                      if (isLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(35),
                            child: CircularProgressIndicator(
                              color: Color(0xFFAD3636),
                            ),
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
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Available Stock',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF480708),
                                  ),
                                ),

                                Text(
                                  '${items.length} records',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            ...items.map(_buildStockCard),
                          ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
