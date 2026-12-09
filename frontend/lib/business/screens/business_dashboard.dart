
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'business_dealers.dart';
import 'business_orders.dart';
import 'business_place_order.dart';
import 'business_profile.dart';
import 'business_stock.dart';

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
  final FlutterSecureStorage storage = const FlutterSecureStorage();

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

  final TextEditingController searchController =
  TextEditingController();

  String searchQuery = '';

  String get businessName {
    return (widget.profileData['business_name'] ??
        widget.profileData['full_name'] ??
        widget.profileData['username'] ??
        'Business Account')
        .toString();
  }

  // USE THE SAME USER IDENTIFIER AS BUSINESS PROFILE

  String get userIdentifier {
    final id = widget.profileData['id']?.toString() ?? '';
    final username =
        widget.profileData['username']?.toString() ?? '';

    return id.isNotEmpty
        ? id
        : (username.isNotEmpty ? username : 'default_business');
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

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String? extractImageUrl(dynamic data) {
    if (data == null) return null;
    if (data is Map<String, dynamic>) {
      final possibleKeys = [
        'company_image',
        'business_image',
        'image',
        'profile_image',
        'logo',
        'photo',
        'url',
        'avatar',
      ];
      for (final key in possibleKeys) {
        final val = data[key];
        if (val != null &&
            val.toString().isNotEmpty &&
            val.toString() != 'null') {
          return val.toString();
        }
      }
    }
    return null;
  }

  // LOAD PROFILE IMAGE

  Future<void> loadHeaderProfileImage() async {
    try {
      final savedPath = await storage.read(key: localImageKey);
      final savedUrl = await storage.read(key: remoteImageKey);
      final profileDataUrl = extractImageUrl(widget.profileData);

      if (!mounted) return;

      setState(() {
        if (savedPath != null &&
            savedPath.isNotEmpty &&
            File(savedPath).existsSync()) {
          headerLocalImage = File(savedPath);
        } else {
          headerLocalImage = null;
        }

        if (savedUrl != null && savedUrl.isNotEmpty) {
          headerProfileImageUrl = savedUrl;
        } else if (profileDataUrl != null && profileDataUrl.isNotEmpty) {
          headerProfileImageUrl = profileDataUrl;
        } else {
          headerProfileImageUrl = null;
        }
      });
    } catch (e) {
      debugPrint('Error loading business profile image: $e');
    }
  }

  // GET ACCESS TOKEN

  Future<String?> getAccessToken() async {
    return await storage.read(key: 'accessToken');
  }

  // REFRESH ACCESS TOKEN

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

  // AUTHENTICATED API REQUEST

  Future<http.Response> apiRequest({
    required String endpoint,
  }) async {
    String? token = await getAccessToken();

    if (token == null) {
      throw Exception(
        'Please log in again. Access token not found.',
      );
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
      debugPrint('ACCESS TOKEN EXPIRED: 401');

      final newToken = await refreshAccessToken();

      if (newToken == null) {
        throw Exception('Session expired. Please log in again.');
      }

      response = await sendRequest(newToken);
    }

    return response;
  }

  // EXTRACT LIST FROM API RESPONSE

  List<dynamic> extractList(dynamic data) {
    if (data is List) return data;

    if (data is Map && data['results'] is List) {
      return data['results'];
    }

    return [];
  }

  // FETCH BUSINESS ORDERS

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
        'BUSINESS DASHBOARD ORDERS: ${response.statusCode}',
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

  // CONVERT NESTED MAP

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

  int get totalOrders => orders.length;

  // FILTER ORDERS

  List<dynamic> get filteredPendingOrders {
    return filterOrders('PENDING');
  }

  List<dynamic> get filteredAcceptedOrders {
    return filterOrders('ACCEPTED');
  }

  List<dynamic> filterOrders(String status) {
    return orders.where((order) {
      if (order['status']?.toString().toUpperCase() != status) {
        return false;
      }

      if (searchQuery.isEmpty) return true;

      final dealer = getNestedMap(order['dealer_details']);
      final inventory = getNestedMap(order['inventory_details']);

      final dealerName = (
          dealer['shop_name'] ??
              dealer['business_name'] ??
              dealer['owner_name'] ??
              ''
      ).toString().toLowerCase();

      final brand =
      (inventory['brand'] ?? '').toString().toLowerCase();

      final orderId =
      (order['id'] ?? '').toString().toLowerCase();

      return dealerName.contains(searchQuery) ||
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

      if (difference.inMinutes < 1 &&
          !difference.isNegative) {
        return 'Just now';
      }

      if (difference.inMinutes < 60 &&
          !difference.isNegative) {
        return '${difference.inMinutes} min ago';
      }

      if (difference.inHours < 24 &&
          !difference.isNegative) {
        return '${difference.inHours} hr ago';
      }

      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'Date unavailable';
    }
  }

  // OPEN BUSINESS ORDERS

  void openBusinessOrders() {
    setState(() {
      selectedIndex = 2;
    });
  }

  // OPEN BUSINESS DEALERS

  void openBusinessDealers() {
    setState(() {
      selectedIndex = 1;
    });
  }

  // OPEN BUSINESS PROFILE

  void openBusinessProfile() {
    setState(() {
      selectedIndex = 3;
    });
  }

  // OPEN BUSINESS STOCK

  void openBusinessStock() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BusinessStock(),
      ),
    ).then((_) {
      fetchDashboardData();
    });
  }

  // OPEN PLACE ORDER

  void openPlaceOrder() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BusinessPlaceOrder(),
      ),
    ).then((_) {
      fetchDashboardData();
    });
  }

  // HEADER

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
          // PROFILE ICON

          GestureDetector(
            onTap: openBusinessProfile,
            child: CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFAD3636)
                  .withValues(alpha: 0.12),
              backgroundImage: imageProvider,
              onBackgroundImageError: imageProvider != null
                  ? (exception, stackTrace) {
                debugPrint(
                  'Header image error: $exception',
                );
              }
                  : null,
              child: imageProvider == null
                  ? const Icon(
                Icons.business,
                color: Color(0xFF480708),
                size: 25,
              )
                  : null,
            ),
          ),

          const SizedBox(width: 12),

          // GREETING AND LOCATION

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Greetings, ${widget.profileData['username'] ?? 'Business'}!',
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
                        (widget.profileData['location'] ??
                            'Location unavailable')
                            .toString(),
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

          // BUSINESS BADGE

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

  // BUSINESS ORDER SUMMARY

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
            'Business Order Summary',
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

  // ORDER CARD

  Widget buildOrderCard(
      dynamic order, {
        required bool isActive,
      }) {
    final dealer = getNestedMap(order['dealer_details']);
    final inventory = getNestedMap(order['inventory_details']);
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

    final location = (
        dealer['address'] ??
            dealer['location'] ??
            'Location unavailable'
    ).toString();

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
          Text(
            date,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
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
          onTap: openBusinessOrders,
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
                    hintText: 'Search orders or dealers...',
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

        // FIRST ROW OF STATISTICS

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

        // SECOND ROW OF STATISTICS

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
                value: '$totalOrders',
                subtitle: 'All order statuses',
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        // BUSINESS ORDER SUMMARY

        buildOrderSummary(),

        const SizedBox(height: 15),

        // BROWSE STOCK BUTTON

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: openBusinessStock,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Browse Available Stock'),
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

        const SizedBox(height: 10),

        // PLACE ORDER BUTTON

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: openPlaceOrder,
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Place a Business Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkColor,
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

  // SELECTED PAGE

  Widget buildSelectedPage() {
    switch (selectedIndex) {
      case 1:
        return BusinessDealers(
          profileData: widget.profileData,
          onBack: () {
            setState(() {
              selectedIndex = 0;
            });
            fetchDashboardData();
          },
        );

      case 2:
        return BusinessOrders(
          profileData: widget.profileData,
          onBack: () {
            setState(() {
              selectedIndex = 0;
            });
            fetchDashboardData();
          },
        );

      case 3:
        return BusinessProfile(
          profileData: widget.profileData,
          onBack: () {
            // RELOAD THE PROFILE IMAGE AFTER RETURNING

            loadHeaderProfileImage();

            setState(() {
              selectedIndex = 0;
            });

            fetchDashboardData();
          },
        );

      case 4:
        return BusinessStock(
          onBack: () {
            setState(() {
              selectedIndex = 0;
            });
            fetchDashboardData();
          },
        );

      default:
        return buildHomePage();
    }
  }

  // HOME PAGE

  Widget buildHomePage() {
    return Column(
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
    );
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: buildSelectedPage(),
      ),

      // BOTTOM NAVIGATION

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
              icon: Icon(Icons.notifications),
              label: 'Orders',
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
