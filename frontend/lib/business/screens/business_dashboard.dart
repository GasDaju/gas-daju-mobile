
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../widgets/business_header.dart';
import 'business_profile.dart';
import 'business_orders.dart';
import 'business_dealers.dart';
import 'business_stock.dart';
import 'business_place_order.dart';
import '../../theme/business_theme.dart';

class BusinessDashboard extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const BusinessDashboard({
    super.key,
    required this.profileData,
  });

  @override
  State<BusinessDashboard> createState() =>
      _BusinessDashboardState();
}

class _BusinessDashboardState extends State<BusinessDashboard> {
  int _selectedIndex = 0;

  final _secureStorage = const FlutterSecureStorage();

  final String baseUrl = 'http://10.0.2.2:8000';

  List<Map<String, dynamic>> _dashboardOrders = [];

  bool _isLoadingOrders = true;
  String? _ordersError;

  @override
  void initState() {
    super.initState();
    _fetchDashboardOrders();
  }

  // FETCH REAL ORDERS FROM BACKEND
  Future<void> _fetchDashboardOrders() async {
    if (mounted) {
      setState(() {
        _isLoadingOrders = true;
        _ordersError = null;
      });
    }

    try {
      final token =
      await _secureStorage.read(key: 'accessToken');

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/orders/customer/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        final List<dynamic> records =
        decoded is List ? decoded : decoded['results'] ?? [];

        final orders = records
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          _dashboardOrders = orders;
          _isLoadingOrders = false;
          _ordersError = null;
        });
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception('Unable to load dashboard orders.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingOrders = false;
        _ordersError =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // BUSINESS NAME
  String get businessName {
    final name =
    widget.profileData['business_name']?.toString().trim();

    if (name == null || name.isEmpty || name == 'null') {
      return 'Business Account';
    }

    return name;
  }

  // ORDER STATISTICS
  int get _pendingCount {
    return _dashboardOrders.where((order) {
      return order['status']?.toString().toUpperCase() ==
          'PENDING';
    }).length;
  }

  int get _completedCount {
    return _dashboardOrders.where((order) {
      return order['status']?.toString().toUpperCase() ==
          'COMPLETED';
    }).length;
  }

  // SHOW MESSAGE
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // SELECT WHICH PAGE TO DISPLAY
  Widget _buildSelectedPage() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomePage();

      case 1:
        return const BusinessDealers();

      case 2:
        return const BusinessOrders();

      case 3:
        return BusinessProfile(
          profileData: widget.profileData,
        );

      default:
        return _buildHomePage();
    }
  }

  // MAIN HOME PAGE
  Widget _buildHomePage() {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _fetchDashboardOrders,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BusinessHeader(
                businessName: businessName,
              ),

              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // SEARCH BAR
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color:
                              BusinessColors.cardBackground,
                              borderRadius:
                              BorderRadius.circular(12),
                              border: Border.all(
                                color: BusinessColors.cardBorder,
                              ),
                            ),
                            child: const TextField(
                              decoration: InputDecoration(
                                hintText:
                                'Search dealers, stock or orders...',
                                hintStyle: TextStyle(
                                  fontSize: 12,
                                  color:
                                  BusinessColors.textSecondary,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  color:
                                  BusinessColors.textSecondary,
                                ),
                                border: InputBorder.none,
                                contentPadding:
                                EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        Container(
                          height: 48,
                          width: 48,
                          decoration: BoxDecoration(
                            color: BusinessColors.primaryRed,
                            borderRadius:
                            BorderRadius.circular(12),
                            border: Border.all(
                              color: BusinessColors.strongBorder,
                            ),
                          ),
                          child: IconButton(
                            onPressed: () {
                              _showMessage('Filters coming soon');
                            },
                            icon: const Icon(
                              Icons.tune,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // OVERVIEW
                    Text(
                      'Overview',
                      style: BusinessTypography.heading,
                    ),

                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: BusinessColors.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: BusinessColors.cardBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          _statItem(
                            _isLoadingOrders
                                ? '-'
                                : _dashboardOrders.length.toString(),
                            'Total Orders',
                            BusinessColors.textPrimary,
                          ),

                          _statDivider(),

                          _statItem(
                            _isLoadingOrders
                                ? '-'
                                : _pendingCount.toString(),
                            'Pending',
                            BusinessColors.primaryRed,
                          ),

                          _statDivider(),

                          _statItem(
                            _isLoadingOrders
                                ? '-'
                                : _completedCount.toString(),
                            'Completed',
                            BusinessColors.textPrimary,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // QUICK ACTIONS
                    Text(
                      'Quick Actions',
                      style: BusinessTypography.heading,
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _quickActionCard(
                            Icons.storefront_outlined,
                            'Find Dealers',
                            'Discover nearby dealers',
                                () {
                              setState(() {
                                _selectedIndex = 1;
                              });
                            },
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: _quickActionCard(
                            Icons.inventory_2_outlined,
                            'Browse Stock',
                            'Check available cylinders',
                                () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                  const BusinessStock(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _quickActionCard(
                            Icons.shopping_cart_outlined,
                            'Place Bulk Order',
                            'Order gas in larger quantities',
                                () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                  const BusinessPlaceOrder(),
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: _quickActionCard(
                            Icons.local_shipping_outlined,
                            'Track Orders',
                            'Follow your order status',
                                () {
                              setState(() {
                                _selectedIndex = 2;
                              });
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // RECENT ORDERS HEADING
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Orders',
                          style: BusinessTypography.heading,
                        ),

                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedIndex = 2;
                            });
                          },
                          child: Text(
                            'View All',
                            style: TextStyle(
                              color: BusinessColors.primaryRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    // DYNAMIC RECENT ORDERS
                    _buildRecentOrders(),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // RECENT ORDERS WIDGET
  Widget _buildRecentOrders() {
    if (_isLoadingOrders) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_ordersError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: BusinessColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: BusinessColors.cardBorder,
          ),
        ),
        child: Column(
          children: [
            Text(
              _ordersError!,
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: _fetchDashboardOrders,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_dashboardOrders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: BusinessColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: BusinessColors.cardBorder,
          ),
        ),
        child: const Center(
          child: Text('No orders yet'),
        ),
      );
    }

    // SORT ORDERS BY DATE
    final recentOrders = [..._dashboardOrders];

    recentOrders.sort((a, b) {
      final dateA = DateTime.tryParse(
        a['created_at']?.toString() ?? '',
      );

      final dateB = DateTime.tryParse(
        b['created_at']?.toString() ?? '',
      );

      return (dateB ?? DateTime(2000))
          .compareTo(dateA ?? DateTime(2000));
    });

    // SHOW LATEST THREE ORDERS
    return Column(
      children: recentOrders.take(3).map((order) {
        final status =
            order['status']?.toString() ?? 'PENDING';

        final upperStatus = status.toUpperCase();

        final Color statusColor =
        upperStatus == 'COMPLETED'
            ? Colors.blue
            : upperStatus == 'REJECTED' ||
            upperStatus == 'CANCELLED'
            ? Colors.red
            : upperStatus == 'ACCEPTED'
            ? Colors.green
            : Colors.orange;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BusinessColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: BusinessColors.cardBorder,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                color: BusinessColors.primaryRed,
                size: 25,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${order['id'] ?? '-'}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: BusinessColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${order['quantity'] ?? '-'} cylinders',
                      style: BusinessTypography.body,
                    ),
                  ],
                ),
              ),

              Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // STATISTICS ITEM
  Widget _statItem(
      String number,
      String label,
      Color numberColor,
      ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            number,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: numberColor,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            label,
            textAlign: TextAlign.center,
            style: BusinessTypography.body,
          ),
        ],
      ),
    );
  }

  // STATISTICS DIVIDER
  Widget _statDivider() {
    return Container(
      height: 45,
      width: 1,
      color: BusinessColors.cardBorder,
    );
  }

  // QUICK ACTION CARD
  Widget _quickActionCard(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap,
      ) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 125,
        padding: const EdgeInsets.all(12),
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
            Icon(
              icon,
              size: 25,
              color: BusinessColors.primaryRed,
            ),

            const Spacer(),

            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: BusinessColors.textPrimary,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: BusinessColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MAIN BUILD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessColors.screenBackground,

      body: _buildSelectedPage(),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: BusinessColors.headerBackground,
        selectedItemColor: BusinessColors.primaryRed,
        unselectedItemColor: BusinessColors.textSecondary,
        selectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 11,
        ),

        // REFRESH ORDERS WHENEVER HOME IS SELECTED
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });

          if (index == 0) {
            _fetchDashboardOrders();
          }
        },

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.store_outlined),
            label: 'Dealers',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Orders',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
