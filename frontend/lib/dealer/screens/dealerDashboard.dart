
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dealerProfile.dart';
import 'manageStockPage.dart';
import 'dealerOrderPage.dart';
import 'package:url_launcher/url_launcher.dart';

class dealerDashboard extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const dealerDashboard({
    super.key,
    required this.profileData,
  });

  @override
  State<dealerDashboard> createState() => dealerDashboardState();
}

class dealerDashboardState extends State<dealerDashboard> {
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  int selectedIndex = 0;

  List<dynamic> orders = [];
  List<dynamic> stockItems = [];

  bool isLoading = true;
  String? errorMessage;

  File? headerLocalImage;
  String? headerProfileImageUrl;

  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  String get _userIdentifier {
    final username = widget.profileData['username']?.toString() ?? '';
    final id = widget.profileData['id']?.toString() ?? '';
    return id.isNotEmpty ? id : (username.isNotEmpty ? username : 'default_dealer');
  }

  String get _localImageKey => 'saved_profile_image_path_$_userIdentifier';
  String get _remoteImageKey => 'saved_profile_image_url_$_userIdentifier';

  @override
  void initState() {
    super.initState();
    _loadHeaderProfileImage();
    fetchDashboardData();
  }

  Future<void> _loadHeaderProfileImage() async {
    try {
      final savedPath = await storage.read(key: _localImageKey);
      final savedUrl = await storage.read(key: _remoteImageKey);

      if (!mounted) return;

      setState(() {
        if (savedPath != null && savedPath.isNotEmpty && File(savedPath).existsSync()) {
          headerLocalImage = File(savedPath);
        } else {
          headerLocalImage = null;
        }
        if (savedUrl != null && savedUrl.isNotEmpty) {
          headerProfileImageUrl = savedUrl;
        }
      });
    } catch (e) {
      debugPrint('Error loading header profile image: $e');
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // GET ACCESS TOKEN
  Future<String?> getAccessToken() async {
    return await storage.read(key: 'accessToken');
  }

  // REFRESH ACCESS TOKEN
  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken = await storage.read(key: 'refreshToken');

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

  // AUTHENTICATED API REQUEST
  Future<http.Response> apiRequest({
    required String endpoint,
  }) async {
    String? token = await getAccessToken();

    if (token == null) {
      throw Exception('Please log in again. Access token not found.');
    }

    Future<http.Response> sendRequest(String accessToken) {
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
        throw Exception('Session expired. Please log in again.');
      }

      response = await sendRequest(newToken);
    }

    return response;
  }

  // CONVERT API RESPONSE INTO A LIST
  List<dynamic> extractList(dynamic data) {
    if (data is List) return data;

    if (data is Map && data['results'] is List) {
      return data['results'];
    }

    return [];
  }

  // FETCH DASHBOARD DATA
  Future<void> fetchDashboardData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final responses = await Future.wait([
        apiRequest(endpoint: '/api/orders/dealer/'),
        apiRequest(endpoint: '/api/inventory/'),
      ]);

      final orderResponse = responses[0];
      final stockResponse = responses[1];

      if (orderResponse.statusCode != 200) {
        throw Exception(
          'Unable to load orders (${orderResponse.statusCode}).',
        );
      }

      if (stockResponse.statusCode != 200) {
        throw Exception(
          'Unable to load stock (${stockResponse.statusCode}).',
        );
      }

      final orderData = jsonDecode(orderResponse.body);
      final stockData = jsonDecode(stockResponse.body);

      if (!mounted) return;

      setState(() {
        orders = extractList(orderData);
        stockItems = extractList(stockData);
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

  // GET NESTED MAP
  Map<String, dynamic> getNestedMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  // ORDER COUNTS
  int countOrders(String status) {
    return orders.where((order) {
      return order['status']?.toString().toUpperCase() == status;
    }).length;
  }

  int get pendingOrders => countOrders('PENDING');

  int get acceptedOrders => countOrders('ACCEPTED');

  int get completedOrders => countOrders('COMPLETED');

  // STOCK STATISTICS
  int get totalStock {
    return stockItems.fold(0, (sum, item) {
      final quantity = int.tryParse(
        (item['available_quantity'] ?? 0).toString(),
      ) ??
          0;

      return sum + quantity;
    });
  }

  int get lowStockCount {
    return stockItems.where((item) {
      final quantity = int.tryParse(
        (item['available_quantity'] ?? 0).toString(),
      ) ??
          0;

      return quantity > 0 && quantity <= 5;
    }).length;
  }

  int get availableStockItems {
    return stockItems.where((item) {
      final quantity = int.tryParse(
        (item['available_quantity'] ?? 0).toString(),
      ) ??
          0;

      return item['is_available'] == true && quantity > 0;
    }).length;
  }

  String get stockStatus {
    if (availableStockItems == 0) return 'Unavailable';
    if (lowStockCount > 0) return 'Low Stock';
    return 'Available';
  }

  Color get stockStatusColor {
    if (stockStatus == 'Unavailable') return Colors.red;
    if (stockStatus == 'Low Stock') return Colors.orange;
    return Colors.green;
  }

  // FILTER ORDERS USING SEARCH
  List<dynamic> get filteredPendingOrders {
    return _filterOrders('PENDING');
  }

  List<dynamic> get filteredAcceptedOrders {
    return _filterOrders('ACCEPTED');
  }

  List<dynamic> _filterOrders(String status) {
    return orders.where((order) {
      if (order['status']?.toString().toUpperCase() != status) {
        return false;
      }

      if (searchQuery.isEmpty) return true;

      final customer = getNestedMap(order['customer_details']);
      final inventory = getNestedMap(order['inventory_details']);

      final customerName =
      (customer['full_name'] ?? '').toString().toLowerCase();

      final phone =
      (customer['phone_number'] ?? '').toString().toLowerCase();

      final brand =
      (inventory['brand'] ?? '').toString().toLowerCase();

      final orderId =
      (order['id'] ?? '').toString().toLowerCase();

      return customerName.contains(searchQuery) ||
          phone.contains(searchQuery) ||
          brand.contains(searchQuery) ||
          orderId.contains(searchQuery);
    }).toList();
  }

  // DATE FORMAT
  String formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1 && !difference.isNegative) {
        return 'Just now';
      }

      if (difference.inMinutes < 60 && !difference.isNegative) {
        return '${difference.inMinutes} min ago';
      }

      if (difference.inHours < 24 && !difference.isNegative) {
        return '${difference.inHours} hr ago';
      }

      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'Date unavailable';
    }
  }

  // OPEN ORDERS PAGE
  void openDealerOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DealerOrderPage(
          profileData: widget.profileData,
        ),
      ),
    ).then((_) {
      fetchDashboardData();
    });
  }

  // OPEN STOCK PAGE
  void openManageStock() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => manageStockPage(
          profileData: widget.profileData,
        ),
      ),
    ).then((_) {
      fetchDashboardData();
    });
  }

  // OPEN PROFILE PAGE
  void openDealerProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => dealerProfile(
          profileData: widget.profileData,
        ),
      ),
    ).then((_) {
      _loadHeaderProfileImage();
    });
  }

  // HEADER
  Widget buildHeader() {
    ImageProvider? imageProvider;
    if (headerLocalImage != null && headerLocalImage!.existsSync()) {
      imageProvider = FileImage(headerLocalImage!);
    } else if (headerProfileImageUrl != null && headerProfileImageUrl!.isNotEmpty) {
      String url = headerProfileImageUrl!;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = url.startsWith('/') ? '$baseUrl$url' : '$baseUrl/$url';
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: openDealerProfile,
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFFFF7F7),
                  backgroundImage: imageProvider,
                  onBackgroundImageError: imageProvider != null
                      ? (exception, stackTrace) {
                          debugPrint('Header image error: $exception');
                        }
                      : null,
                  child: imageProvider == null
                      ? Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black,
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person,
                              color: Color(0xFF480708),
                              size: 20,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Greetings, ${widget.profileData['username'] ?? 'Dealer'}!',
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
                      Text(
                        (widget.profileData['location'] ??
                            'Location unavailable')
                            .toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF480708),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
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
              'LPG Dealer',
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

  // STATISTIC CARD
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

  // STOCK SUMMARY
  Widget buildStockSummary() {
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
            'Stock Summary',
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
                      'Total Stock',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$totalStock',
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
                      'Stock Status',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      stockStatus,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: stockStatusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$availableStockItems available stock items · $lowStockCount low-stock items',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  // ORDER CARD
  Widget buildOrderCard(
      dynamic order, {
        required bool isActive,
      }) {
    final customer = getNestedMap(order['customer_details']);
    final inventory = getNestedMap(order['inventory_details']);
    final cylinderDetails =
    getNestedMap(inventory['cylinder_details']);

    final orderId = order['id']?.toString() ?? '-';

    final customerName =
    (customer['full_name'] ?? 'Customer').toString();

    final phone =
    (customer['phone_number'] ?? 'Not available').toString();

    final location =
    (customer['location'] ?? 'Not available').toString();

    final brand =
    (inventory['brand'] ?? 'Gas details unavailable').toString();

    final cylinder =
    (cylinderDetails['cylinder_name'] ?? 'Cylinder').toString();

    final quantity =
    (order['quantity'] ?? 0).toString();

    final date = formatDate(order['created_at']);

    final status = isActive ? 'Accepted' : 'Pending';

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  color: isActive
                      ? Colors.blue.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? Colors.blue.shade800
                        : Colors.orange.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            customerName,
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
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 14,
                color: Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  location,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade500,
                ),
              ),
              if (phone != 'Not available')
                GestureDetector(
                  onTap: () => callCustomer(phone),
                  child: Row(
                    children: [
                      Icon(
                        Icons.phone_outlined,
                        size: 14,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        phone,
                        style: TextStyle(
                          fontSize: 10,
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // EMPTY SECTION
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

  // SECTION HEADING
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
          onTap: openDealerOrders,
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

  // MESSAGE
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: darkColor,
      ),
    );
  }
  // CALL CUSTOMER
  Future<void> callCustomer(String phone) async {
    final Uri phoneUri = Uri(
      scheme: 'tel',
      path: phone,
    );

    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        showMessage('Unable to open phone dialler.');
      }
    } catch (e) {
      showMessage('Could not open phone dialler.');
    }
  }

  // DASHBOARD CONTENT
  Widget buildDashboardContent() {
    final pending = filteredPendingOrders;
    final active = filteredAcceptedOrders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // SEARCH
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value.toLowerCase().trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search orders or customer...',
                    hintStyle: const TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.grey,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: Colors.black,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: Colors.black,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(
                        color: primaryColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: fetchDashboardData,
              child: Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.black),
                ),
                child: const Icon(
                  Icons.refresh,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        // ORDER STATISTICS
        Row(
          children: [
            Expanded(
              child: buildStatCard(
                title: 'Incoming Orders',
                value: '$pendingOrders',
                subtitle: 'Pending orders',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: buildStatCard(
                title: 'Active Orders',
                value: '$acceptedOrders',
                subtitle: 'Accepted orders',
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
                subtitle: 'Completed orders',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: buildStatCard(
                title: 'Total Orders',
                value: '${orders.length}',
                subtitle: 'All order statuses',
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        // STOCK SUMMARY
        buildStockSummary(),

        const SizedBox(height: 15),

        // STOCK SHORTCUT
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: openManageStock,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Manage Your Stock'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        // INCOMING ORDERS
        buildSectionHeading('Incoming Orders'),

        const SizedBox(height: 10),

        if (pending.isEmpty)
          buildEmptySection(
            searchQuery.isEmpty
                ? 'No pending orders at the moment.'
                : 'No matching pending orders found.',
          )
        else
          ...pending.take(3).map(
                (order) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: buildOrderCard(
                order,
                isActive: false,
              ),
            ),
          ),

        const SizedBox(height: 15),

        // ACTIVE ORDERS
        buildSectionHeading('Active Orders'),

        const SizedBox(height: 10),

        if (active.isEmpty)
          buildEmptySection(
            searchQuery.isEmpty
                ? 'There are no accepted orders yet.'
                : 'No matching active orders found.',
          )
        else
          ...active.take(3).map(
                (order) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: buildOrderCard(
                order,
                isActive: true,
              ),
            ),
          ),

        const SizedBox(height: 10),
      ],
    );
  }

  // MAIN BUILD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            buildHeader(),

            Expanded(
              child: RefreshIndicator(
                color: primaryColor,
                onRefresh: fetchDashboardData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    25,
                    20,
                    25,
                    20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 100),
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
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.grey.shade300,
                            ),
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
                                style: const TextStyle(fontSize: 11),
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
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFF7F7),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (index) {
            if (index == 1) {
              openManageStock();
            } else if (index == 2) {
              openDealerOrders();
            } else if (index == 3) {
              openDealerProfile();
            } else {
              setState(() {
                selectedIndex = 0;
              });
              fetchDashboardData();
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
              label: 'Manage Stock',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notifications),
              label: 'Order',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.work),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
