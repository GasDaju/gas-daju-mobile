
import 'package:flutter/material.dart';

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
  State<BusinessDashboard> createState() => _BusinessDashboardState();
}

class _BusinessDashboardState extends State<BusinessDashboard> {
  int _selectedIndex = 0;

  String get businessName {
    final name = widget.profileData['business_name']?.toString().trim();

    if (name == null || name.isEmpty || name == 'null') {
      return 'Business Account';
    }

    return name;
  }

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
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BusinessHeader(
              businessName: businessName,
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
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
                            color: BusinessColors.cardBackground,
                            borderRadius: BorderRadius.circular(12),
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
                                color: BusinessColors.textSecondary,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: BusinessColors.textSecondary,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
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
                          borderRadius: BorderRadius.circular(12),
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
                          '0',
                          'Total Orders',
                          BusinessColors.textPrimary,
                        ),

                        _statDivider(),

                        _statItem(
                          '0',
                          'Pending',
                          BusinessColors.primaryRed,
                        ),

                        _statDivider(),

                        _statItem(
                          '0',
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

                  // RECENT ORDERS
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

                  // EMPTY ORDERS MESSAGE
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: BusinessColors.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: BusinessColors.cardBorder,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 38,
                          color: BusinessColors.textSecondary,
                        ),

                        const SizedBox(height: 10),

                        Text(
                          'No orders yet',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: BusinessColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          'Your recent orders will appear here.',
                          textAlign: TextAlign.center,
                          style: BusinessTypography.body,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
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
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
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
