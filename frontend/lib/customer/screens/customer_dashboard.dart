import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'customer_dealers.dart';
import 'customer_orders.dart';
import 'customer_place_order.dart';
import 'customer_profile.dart';

class CustomerDashboard extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const CustomerDashboard({
    super.key,
    required this.profileData,
  });

  @override
  State<CustomerDashboard> createState() =>
      _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  final FlutterSecureStorage storage =
  const FlutterSecureStorage();

  final String baseUrl =
      'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  int selectedIndex = 0;

  List<dynamic> orders = [];

  bool isLoading = true;
  String? errorMessage;

  File? headerLocalImage;
  String? headerProfileImageUrl;

  String get customerName {
    return (
        widget.profileData['full_name'] ??
            widget.profileData['username'] ??
            'Customer'
    ).toString();
  }

  String get userIdentifier {
    final id = widget.profileData['id']?.toString() ?? '';
    final username =
        widget.profileData['username']?.toString() ?? '';

    return id.isNotEmpty
        ? id
        : (username.isNotEmpty
        ? username
        : 'default_customer');
  }

  String get localImageKey =>
      'saved_profile_image_path_$userIdentifier';

  String get remoteImageKey =>
      'saved_profile_image_url_$userIdentifier';

  @override
  void initState() {
    super.initState();
    loadHeaderProfileImage();
    fetchDashboardData();
  }

  String? extractImageUrl(dynamic data) {
    if (data is! Map) return null;

    final possibleKeys = [
      'profile_image',
      'image',
      'photo',
      'avatar',
      'url',
    ];

    for (final key in possibleKeys) {
      final value = data[key];

      if (value != null &&
          value.toString().isNotEmpty &&
          value.toString() != 'null') {
        return value.toString();
      }
    }

    return null;
  }

  Future<void> loadHeaderProfileImage() async {
    try {
      final savedPath =
      await storage.read(key: localImageKey);

      final savedUrl =
      await storage.read(key: remoteImageKey);

      final profileUrl =
      extractImageUrl(widget.profileData);

      if (!mounted) return;

      setState(() {
        if (savedPath != null &&
            savedPath.isNotEmpty &&
            File(savedPath).existsSync()) {
          headerLocalImage = File(savedPath);
        } else {
          headerLocalImage = null;
        }

        headerProfileImageUrl =
        savedUrl != null && savedUrl.isNotEmpty
            ? savedUrl
            : profileUrl;
      });
    } catch (e) {
      debugPrint('Customer image error: $e');
    }
  }

  Future<String?> getAccessToken() async {
    return await storage.read(key: 'accessToken');
  }

  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken =
      await storage.read(key: 'refreshToken');

      if (refreshToken == null) return null;

      final response = await http.post(
        Uri.parse('$baseUrl/api/token/refresh/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'refresh': refreshToken,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newToken = data['access']?.toString();

        if (newToken != null) {
          await storage.write(
            key: 'accessToken',
            value: newToken,
          );

          return newToken;
        }
      }

      return null;
    } catch (e) {
      debugPrint('Token refresh error: $e');
      return null;
    }
  }

  Future<http.Response> apiRequest({
    required String endpoint,
  }) async {
    String? token = await getAccessToken();

    if (token == null) {
      throw Exception(
        'Please log in again. Access token not found.',
      );
    }

    Future<http.Response> sendRequest(
        String accessToken) {
      return http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );
    }

    http.Response response = await sendRequest(token);

    if (response.statusCode == 401) {
      final newToken = await refreshAccessToken();

      if (newToken == null) {
        throw Exception(
          'Session expired. Please log in again.',
        );
      }

      response = await sendRequest(newToken);
    }

    return response;
  }

  List<dynamic> extractList(dynamic data) {
    if (data is List) return data;

    if (data is Map && data['results'] is List) {
      return data['results'];
    }

    return [];
  }

  Future<void> fetchDashboardData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await apiRequest(
        endpoint: '/api/orders/customer/',
      );

      debugPrint(
        'CUSTOMER DASHBOARD ORDERS: ${response.statusCode}',
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Unable to load orders (${response.statusCode}).',
        );
      }

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        orders = extractList(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Map<String, dynamic> getNestedMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  int countOrders(String status) {
    return orders.where((order) {
      return order['status']
          ?.toString()
          .toUpperCase() ==
          status;
    }).length;
  }

  int get pendingOrders => countOrders('PENDING');
  int get acceptedOrders => countOrders('ACCEPTED');
  int get completedOrders => countOrders('COMPLETED');
  int get totalOrders => orders.length;

  String formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    try {
      final date =
      DateTime.parse(value.toString()).toLocal();

      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'Date unavailable';
    }
  }

  void openCustomerDealers() {
    setState(() {
      selectedIndex = 1;
    });
  }

  void openCustomerOrders() {
    setState(() {
      selectedIndex = 2;
    });
  }

  void openCustomerProfile() {
    setState(() {
      selectedIndex = 3;
    });
  }

  void openPlaceOrder() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CustomerPlaceOrder(),
      ),
    ).then((_) {
      fetchDashboardData();
    });
  }

  Widget buildHeader() {
    ImageProvider? imageProvider;

    if (headerLocalImage != null &&
        headerLocalImage!.existsSync()) {
      imageProvider = FileImage(headerLocalImage!);
    } else if (headerProfileImageUrl != null &&
        headerProfileImageUrl!.isNotEmpty) {
      String url = headerProfileImageUrl!;

      if (!url.startsWith('http://') &&
          !url.startsWith('https://')) {
        url = url.startsWith('/')
            ? '$baseUrl$url'
            : '$baseUrl/$url';
      }

      imageProvider = NetworkImage(url);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 20,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF7F7),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: openCustomerProfile,
            child: CircleAvatar(
              radius: 22,
              backgroundColor:
              primaryColor.withValues(alpha: 0.12),
              backgroundImage: imageProvider,
              child: imageProvider == null
                  ? const Icon(
                Icons.person,
                color: Color(0xFF480708),
                size: 25,
              )
                  : null,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Greetings, $customerName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF480708),
                  ),
                ),

                const SizedBox(height: 4),

                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      size: 14,
                      color: Color(0xFF480708),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        (
                            widget.profileData['location'] ??
                                'Location unavailable'
                        ).toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF480708),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.black,
                width: 1.5,
              ),
            ),
            child: const Text(
              'Customer',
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

  Widget buildStatCard({
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      height: 95,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildOrderSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Order Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pending Orders',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$pendingOrders',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Accepted Orders',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$acceptedOrders',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            '$completedOrders completed orders · $totalOrders total orders',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildOrderCard(dynamic order) {
    final dealer =
    getNestedMap(order['dealer_details']);

    final inventory =
    getNestedMap(order['inventory_details']);

    final cylinderDetails =
    getNestedMap(inventory['cylinder_details']);

    final orderId = order['id']?.toString() ?? '-';

    final dealerName = (
        dealer['shop_name'] ??
            dealer['business_name'] ??
            dealer['owner_name'] ??
            'Dealer'
    ).toString();

    final brand = (
        inventory['brand'] ?? 'Gas details unavailable'
    ).toString();

    final cylinder = (
        cylinderDetails['cylinder_name'] ?? 'Cylinder'
    ).toString();

    final quantity = (order['quantity'] ?? 0).toString();

    final status =
    (order['status'] ?? 'PENDING')
        .toString()
        .toUpperCase();

    Color statusColor;
    Color statusBackground;

    switch (status) {
      case 'ACCEPTED':
        statusColor = Colors.blue.shade800;
        statusBackground = Colors.blue.shade50;
        break;
      case 'COMPLETED':
        statusColor = Colors.green.shade800;
        statusBackground = Colors.green.shade50;
        break;
      case 'REJECTED':
      case 'CANCELLED':
        statusColor = Colors.red.shade800;
        statusBackground = Colors.red.shade50;
        break;
      default:
        statusColor = Colors.orange.shade800;
        statusBackground = Colors.orange.shade50;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #$orderId',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            dealerName,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            '$brand · $cylinder',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            'Quantity: $quantity',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade700,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            formatDate(order['created_at']),
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptySection(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  Widget buildSectionHeading(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF480708),
          ),
        ),

        GestureDetector(
          onTap: openCustomerOrders,
          child: Text(
            'See All',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildDashboardContent() {
    final recentOrders = orders.reversed.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: buildStatCard(
                title: 'Pending Orders',
                value: '$pendingOrders',
                subtitle: 'Waiting for dealer',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: buildStatCard(
                title: 'Accepted Orders',
                value: '$acceptedOrders',
                subtitle: 'Being processed',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: buildStatCard(
                title: 'Completed',
                value: '$completedOrders',
                subtitle: 'Delivered orders',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: buildStatCard(
                title: 'Total Orders',
                value: '$totalOrders',
                subtitle: 'All orders',
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        buildOrderSummary(),

        const SizedBox(height: 15),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: openCustomerDealers,
            icon: const Icon(Icons.store_outlined),
            label: const Text('Find Nearby Dealers'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: openPlaceOrder,
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Place a Gas Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        buildSectionHeading('Recent Orders'),

        const SizedBox(height: 10),

        if (recentOrders.isEmpty)
          buildEmptySection(
            'You have not placed any orders yet.',
          )
        else
          ...recentOrders.map(
                (order) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: buildOrderCard(order),
            ),
          ),

        const SizedBox(height: 10),
      ],
    );
  }

  Widget buildHomePage() {
    return Column(
      children: [
        buildHeader(),

        Expanded(
          child: RefreshIndicator(
            color: primaryColor,
            onRefresh: fetchDashboardData,
            child: SingleChildScrollView(
              physics:
              const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                25,
                20,
                25,
                20,
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 100,
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFAD3636),
                        ),
                      ),
                    )
                  else if (errorMessage != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                        BorderRadius.circular(15),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 40,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Unable to Load Dashboard',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 15),
                          ElevatedButton(
                            onPressed: fetchDashboardData,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Try Again'),
                          ),
                        ],
                      ),
                    )
                  else
                    buildDashboardContent(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildSelectedPage() {
    switch (selectedIndex) {
      case 1:
        return CustomerDealers(
          profileData: widget.profileData,
          onBack: () {
            setState(() {
              selectedIndex = 0;
            });
            fetchDashboardData();
          },
        );

      case 2:
        return CustomerOrders(
          profileData: widget.profileData,
          onBack: () {
            setState(() {
              selectedIndex = 0;
            });
            fetchDashboardData();
          },
        );

      case 3:
        return CustomerProfile(
          profileData: widget.profileData,
          onBack: () {
            loadHeaderProfileImage();

            setState(() {
              selectedIndex = 0;
            });
          },
        );

      default:
        return buildHomePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: buildSelectedPage(),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFF7F7),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (index) {
            setState(() {
              selectedIndex = index;
            });

            if (index == 0) {
              fetchDashboardData();
              loadHeaderProfileImage();
            }

            if (index == 3) {
              loadHeaderProfileImage();
            }
          },
          backgroundColor: const Color(0xFFFFF7F7),
          selectedItemColor: Colors.black,
          unselectedItemColor: Colors.black,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2),
              label: 'Dealers',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long),
              label: 'Orders',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
