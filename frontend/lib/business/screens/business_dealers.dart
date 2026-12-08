
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../theme/business_theme.dart';

class BusinessDealers extends StatefulWidget {
  const BusinessDealers({super.key});

  @override
  State<BusinessDealers> createState() => _BusinessDealersState();
}

class _BusinessDealersState extends State<BusinessDealers> {
  final TextEditingController _searchController = TextEditingController();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  final String baseUrl = 'http://10.0.2.2:8000';

  List<Map<String, dynamic>> _dealers = [];

  bool _isLoading = true;
  String? _errorMessage;
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _fetchDealers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Fetch dealer information from the backend.
  Future<void> _fetchDealers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _secureStorage.read(key: 'accessToken');

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/dealers/list/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        final List<dynamic> records =
        decoded is List ? decoded : decoded['results'] ?? [];

        final dealers = records
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          _dealers = dealers;
          _isLoading = false;
        });
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        throw Exception(
          'You do not have permission to view dealers. Please check your account.',
        );
      } else {
        throw Exception('Unable to load dealer information.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // Filter dealers by shop name, owner, city, or address.
  List<Map<String, dynamic>> get _filteredDealers {
    return _dealers.where((dealer) {
      final shopName =
      (dealer['shop_name'] ?? '').toString().toLowerCase();
      final owner =
      (dealer['owner_name'] ?? '').toString().toLowerCase();
      final city = (dealer['city'] ?? '').toString().toLowerCase();
      final address =
      (dealer['address'] ?? '').toString().toLowerCase();

      return shopName.contains(_searchText) ||
          owner.contains(_searchText) ||
          city.contains(_searchText) ||
          address.contains(_searchText);
    }).toList();
  }

  Widget _dealerCard(Map<String, dynamic> dealer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BusinessColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: BusinessColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor:
                BusinessColors.primaryRed.withValues(alpha: 0.10),
                child: Icon(
                  Icons.store_outlined,
                  color: BusinessColors.primaryRed,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dealer['shop_name']?.toString() ?? 'Unnamed Dealer',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: BusinessColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dealer #${dealer['id'] ?? '-'}',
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
          const Divider(height: 24),
          _detailRow(
            Icons.person_outline,
            'Owner',
            dealer['owner_name']?.toString() ?? 'Not available',
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.phone_outlined,
            'Phone',
            dealer['phone_number']?.toString() ?? 'Not available',
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.location_on_outlined,
            'Address',
            dealer['address']?.toString() ?? 'Not available',
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.location_city_outlined,
            'City',
            dealer['city']?.toString() ?? 'Not available',
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String title,
      String value,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: BusinessColors.primaryRed,
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 65,
          child: Text(
            title,
            style: BusinessTypography.body,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: BusinessColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.store_outlined,
              size: 60,
              color: BusinessColors.primaryRed,
            ),
            const SizedBox(height: 16),
            Text(
              _searchText.isEmpty
                  ? 'No Dealers Available'
                  : 'No Matching Dealers',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: BusinessColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchText.isEmpty
                  ? 'Dealer information will appear here when records are available.'
                  : 'Try searching with another name or location.',
              textAlign: TextAlign.center,
              style: BusinessTypography.body,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dealers = _filteredDealers;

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
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _fetchDealers,
            icon: Icon(
              Icons.refresh,
              color: BusinessColors.primaryRed,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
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
                  'Search for dealers and explore their contact information.',
                  style: BusinessTypography.body,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchText = value.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by dealer name or location',
                    prefixIcon: Icon(
                      Icons.search,
                      color: BusinessColors.primaryRed,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchText = '';
                        });
                      },
                    ),
                    filled: true,
                    fillColor: BusinessColors.cardBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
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
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : _errorMessage != null
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _fetchDealers,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
                : RefreshIndicator(
              onRefresh: _fetchDealers,
              child: dealers.isEmpty
                  ? ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 300,
                    child: _emptyState(),
                  ),
                ],
              )
                  : ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                children: [
                  Text(
                    'Dealers Found: ${dealers.length}',
                    style: BusinessTypography.heading,
                  ),
                  const SizedBox(height: 14),
                  ...dealers.map(_dealerCard),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
