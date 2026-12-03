
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dealerProfile.dart';
import 'manageStockPage.dart';

class DealerOrderPage extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const DealerOrderPage({
    super.key,
    required this.profileData,
  });

  @override
  State<DealerOrderPage> createState() => _DealerOrderPageState();
}

class _DealerOrderPageState extends State<DealerOrderPage> {
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  List<dynamic> orders = [];
  bool isLoading = true;
  String? errorMessage;

  File? headerLocalImage;
  String? headerProfileImageUrl;

  String get _userIdentifier {
    final username = widget.profileData['username']?.toString() ?? '';
    final id = widget.profileData['id']?.toString() ?? '';
    return id.isNotEmpty ? id : (username.isNotEmpty ? username : 'default_dealer');
  }

  String get _localImageKey => 'saved_profile_image_path_$_userIdentifier';
  String get _remoteImageKey => 'saved_profile_image_url_$_userIdentifier';

  String selectedFilter = 'ALL';

  final List<String> filters = [
    'ALL',
    'PENDING',
    'ACCEPTED',
    'COMPLETED',
    'REJECTED',
  ];

  @override
  void initState() {
    super.initState();
    _loadHeaderProfileImage();
    fetchOrders();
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

  void openProfile() {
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

  // GET ACCESS TOKEN
  Future<String?> getAccessToken() async {
    return await storage.read(key: 'accessToken');
  }

  // REFRESH ACCESS TOKEN
  Future<String?> refreshAccessToken() async {
    try {
      String? refreshToken =
      await storage.read(key: 'refreshToken');

      if (refreshToken == null) {
        return null;
      }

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

        await storage.write(
          key: 'accessToken',
          value: data['access'],
        );

        return data['access'];
      }

      return null;
    } catch (e) {
      debugPrint('Token refresh error: $e');
      return null;
    }
  }

  // API REQUEST
  Future<http.Response?> apiRequest({
    required String endpoint,
    required String method,
    Map<String, dynamic>? body,
  }) async {
    try {
      String? token = await getAccessToken();

      if (token == null) {
        return null;
      }

      Future<http.Response> sendRequest(String accessToken) async {
        final uri = Uri.parse('$baseUrl$endpoint');

        if (method == 'GET') {
          return await http.get(
            uri,
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
          );
        }

        if (method == 'PATCH') {
          return await http.patch(
            uri,
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          );
        }

        throw Exception('Unsupported request method');
      }

      http.Response response = await sendRequest(token);

      if (response.statusCode == 401) {
        String? newToken = await refreshAccessToken();

        if (newToken == null) {
          return response;
        }

        response = await sendRequest(newToken);
      }

      return response;
    } catch (e) {
      debugPrint('API request error: $e');
      rethrow;
    }
  }

  // FETCH DEALER ORDERS
  Future<void> fetchOrders() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await apiRequest(
        endpoint: '/api/orders/dealer/',
        method: 'GET',
      );

      if (response == null) {
        throw Exception('Please log in again.');
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          if (data is List) {
            orders = data;
          } else if (data is Map && data['results'] is List) {
            orders = data['results'];
          } else {
            orders = [];
          }

          isLoading = false;
        });
      } else {
        throw Exception(
          'Unable to load orders (${response.statusCode}).',
        );
      }
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // UPDATE ORDER STATUS
  Future<void> updateOrderStatus(
      int orderId,
      String newStatus,
      ) async {
    try {
      final response = await apiRequest(
        endpoint: '/api/orders/dealer/$orderId/status/',
        method: 'PATCH',
        body: {
          'status': newStatus,
        },
      );

      if (response == null) {
        showMessage('Please log in again.');
        return;
      }

      if (response.statusCode == 200) {
        showMessage('Order status updated successfully.');
        await fetchOrders();
      } else {
        String message = 'Unable to update order status.';

        try {
          final data = jsonDecode(response.body);

          if (data is Map) {
            message = data.values.first.toString();
          }
        } catch (_) {}

        showMessage(message);
      }
    } catch (e) {
      showMessage('Something went wrong. Please try again.');
    }
  }

  // CONFIRM STATUS UPDATE
  Future<void> confirmStatusUpdate(
      int orderId,
      String newStatus,
      ) async {
    String action = newStatus == 'ACCEPTED'
        ? 'accept'
        : newStatus == 'REJECTED'
        ? 'reject'
        : 'complete';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text('Confirm Action'),
          content: Text(
            'Are you sure you want to $action this order?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await updateOrderStatus(orderId, newStatus);
    }
  }

  // SHOW MESSAGE
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: darkColor,
      ),
    );
  }

  // GET NESTED MAP
  Map<String, dynamic> getNestedMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  // FILTER ORDERS
  List<dynamic> get filteredOrders {
    if (selectedFilter == 'ALL') {
      return orders;
    }

    return orders.where((order) {
      return order['status']?.toString().toUpperCase() ==
          selectedFilter;
    }).toList();
  }

  // COUNT ORDERS
  int countOrders(String status) {
    return orders.where((order) {
      return order['status']?.toString().toUpperCase() ==
          status;
    }).length;
  }

  // FORMAT STATUS
  String formatStatus(String status) {
    if (status.isEmpty) return 'Unknown';

    return status[0].toUpperCase() +
        status.substring(1).toLowerCase();
  }

  // FORMAT DATE
  String formatDate(dynamic dateValue) {
    if (dateValue == null) return 'Date unavailable';

    try {
      final date = DateTime.parse(dateValue.toString()).toLocal();

      String hour = date.hour > 12
          ? '${date.hour - 12}'
          : date.hour == 0
          ? '12'
          : '${date.hour}';

      String minute = date.minute.toString().padLeft(2, '0');
      String period = date.hour >= 12 ? 'PM' : 'AM';

      return '${date.day}/${date.month}/${date.year}  $hour:$minute $period';
    } catch (e) {
      return 'Date unavailable';
    }
  }

  // STATUS COLOR
  Color getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return Colors.orange;
      case 'ACCEPTED':
        return Colors.blue;
      case 'COMPLETED':
        return Colors.green;
      case 'REJECTED':
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // HEADER

  // HEADER — MATCHES MANAGE STOCK PAGE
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
        horizontal: 18,
        vertical: 18,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF7F7),
      ),
      child: Row(
        children: [
          // BACK BUTTON WITH RED BORDER BOX
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
            },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: primaryColor),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: 17,
                color: darkColor,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // PROFILE ICON WITH BLACK CIRCULAR BORDER
          GestureDetector(
            onTap: openProfile,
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

          const SizedBox(width: 10),

          // DEALER INFORMATION
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Greetings, ${widget.profileData['username'] ?? 'Dealer'}!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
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
                        widget.profileData['location'] ??
                            'Location unavailable',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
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

          // LPG DEALER LABEL
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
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


  // SUMMARY CARD
  Widget buildSummaryCard({
    required String title,
    required int value,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
                Icon(
                  icon,
                  color: primaryColor,
                  size: 18,
                ),
              ],
            ),

            Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FILTER SECTION
  Widget buildFilters() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: 8);
        },
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = selectedFilter == filter;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedFilter = filter;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? primaryColor
                      : Colors.grey.shade300,
                ),
              ),
              child: Text(
                filter == 'ALL' ? 'All Orders' : formatStatus(filter),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.black,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // STATUS BADGE
  Widget buildStatusBadge(String status) {
    final color = getStatusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        formatStatus(status),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  // INFORMATION ROW
  Widget buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: primaryColor,
            size: 17,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ORDER CARD
  Widget buildOrderCard(dynamic order) {
    final customer = getNestedMap(order['customer_details']);
    final inventory = getNestedMap(order['inventory_details']);
    final cylinderDetails =
    getNestedMap(inventory['cylinder_details']);

    final int orderId = order['id'] is int
        ? order['id']
        : int.tryParse(order['id'].toString()) ?? 0;

    final String status =
        order['status']?.toString() ?? 'UNKNOWN';

    final String customerName =
    customer['full_name']?.toString().isNotEmpty == true
        ? customer['full_name'].toString()
        : 'Customer #${order['customer'] ?? ''}';

    final String phone =
        customer['phone_number']?.toString() ?? 'Not available';

    final String location =
        customer['location']?.toString() ?? 'Not available';

    final String brand =
    inventory['brand']?.toString().isNotEmpty == true
        ? inventory['brand'].toString()
        : 'Gas details unavailable';

    final String cylinderName =
        cylinderDetails['cylinder_name']?.toString() ??
            'Not specified';

    final String cylinderType =
        inventory['cylinder_type']?.toString() ?? 'Unknown';

    final String quantity =
        order['quantity']?.toString() ?? '0';

    final String notes =
        order['notes']?.toString() ?? '';

    final String createdAt = formatDate(order['created_at']);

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
          // ORDER HEADING
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #$orderId',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              buildStatusBadge(status),
            ],
          ),

          const SizedBox(height: 12),

          Divider(color: Colors.grey.shade200),

          const SizedBox(height: 10),

          // CUSTOMER INFORMATION
          const Text(
            'Customer Information',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF480708),
            ),
          ),

          const SizedBox(height: 12),

          buildInfoRow(
            icon: Icons.person_outline,
            title: 'Customer Name',
            value: customerName,
          ),

          buildInfoRow(
            icon: Icons.phone_outlined,
            title: 'Phone Number',
            value: phone,
          ),

          buildInfoRow(
            icon: Icons.location_on_outlined,
            title: 'Location',
            value: location,
          ),

          const SizedBox(height: 5),

          Divider(color: Colors.grey.shade200),

          const SizedBox(height: 10),

          // GAS INFORMATION
          const Text(
            'Gas Details',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF480708),
            ),
          ),

          const SizedBox(height: 12),

          buildInfoRow(
            icon: Icons.local_gas_station_outlined,
            title: 'Gas Brand',
            value: brand,
          ),

          buildInfoRow(
            icon: Icons.propane_tank_outlined,
            title: 'Cylinder Name',
            value: cylinderName,
          ),

          buildInfoRow(
            icon: Icons.category_outlined,
            title: 'Cylinder Type',
            value: cylinderType,
          ),

          buildInfoRow(
            icon: Icons.inventory_2_outlined,
            title: 'Quantity',
            value: quantity,
          ),

          if (notes.isNotEmpty) ...[
            buildInfoRow(
              icon: Icons.note_alt_outlined,
              title: 'Customer Notes',
              value: notes,
            ),
          ],

          const SizedBox(height: 5),

          Divider(color: Colors.grey.shade200),

          const SizedBox(height: 10),

          // ORDER DATE
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 15,
                color: Colors.grey.shade600,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  createdAt,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),

          // ACTION BUTTONS
          if (status.toUpperCase() == 'PENDING') ...[
            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: buildActionButton(
                    title: 'Reject',
                    color: Colors.white,
                    textColor: primaryColor,
                    borderColor: primaryColor,
                    onPressed: () {
                      confirmStatusUpdate(orderId, 'REJECTED');
                    },
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: buildActionButton(
                    title: 'Accept Order',
                    color: primaryColor,
                    textColor: Colors.white,
                    borderColor: primaryColor,
                    onPressed: () {
                      confirmStatusUpdate(orderId, 'ACCEPTED');
                    },
                  ),
                ),
              ],
            ),
          ],

          if (status.toUpperCase() == 'ACCEPTED') ...[
            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: buildActionButton(
                title: 'Mark as Completed',
                color: primaryColor,
                textColor: Colors.white,
                borderColor: primaryColor,
                onPressed: () {
                  confirmStatusUpdate(orderId, 'COMPLETED');
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ACTION BUTTON
  Widget buildActionButton({
    required String title,
    required Color color,
    required Color textColor,
    required Color borderColor,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 42,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // EMPTY STATE
  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 45,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 50,
            color: Colors.grey.shade400,
          ),

          const SizedBox(height: 12),

          const Text(
            'No Orders Found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            selectedFilter == 'ALL'
                ? 'You do not have any orders yet.'
                : 'There are no ${selectedFilter.toLowerCase()} orders.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  // BOTTOM NAVIGATION
  Widget buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFF7F7),
      ),
      child: BottomNavigationBar(
        currentIndex: 2,
        onTap: (index) {
          if (index == 0) {
            Navigator.pop(context);
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => manageStockPage(
                  profileData: widget.profileData,
                ),
              ),
            );
          } else if (index == 3) {
            openProfile();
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedOrders = filteredOrders;

    return Scaffold(
      backgroundColor: backgroundColor,

      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            buildHeader(),

            // PAGE BODY
            Expanded(
              child: RefreshIndicator(
                color: primaryColor,
                onRefresh: fetchOrders,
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
                      // PAGE TITLE
                      const Text(
                        'Manage Orders',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF480708),
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'View and manage your customer orders.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ORDER SUMMARY
                      Row(
                        children: [
                          buildSummaryCard(
                            title: 'Pending',
                            value: countOrders('PENDING'),
                            icon: Icons.pending_actions,
                          ),

                          const SizedBox(width: 12),

                          buildSummaryCard(
                            title: 'Accepted',
                            value: countOrders('ACCEPTED'),
                            icon: Icons.check_circle_outline,
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          buildSummaryCard(
                            title: 'Completed',
                            value: countOrders('COMPLETED'),
                            icon: Icons.task_alt,
                          ),

                          const SizedBox(width: 12),

                          buildSummaryCard(
                            title: 'Total Orders',
                            value: orders.length,
                            icon: Icons.receipt_long_outlined,
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // ORDER FILTER
                      const Text(
                        'Your Orders',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF480708),
                        ),
                      ),

                      const SizedBox(height: 12),

                      buildFilters(),

                      const SizedBox(height: 18),

                      // LOADING
                      if (isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 50),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFAD3636),
                            ),
                          ),
                        )

                      // ERROR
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
                                'Unable to Load Orders',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 7),

                              Text(
                                errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11),
                              ),

                              const SizedBox(height: 15),

                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: fetchOrders,
                                child: const Text('Try Again'),
                              ),
                            ],
                          ),
                        )

                      // EMPTY ORDERS
                      else if (displayedOrders.isEmpty)
                          buildEmptyState()

                        // ORDER LIST
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: displayedOrders.length,
                            separatorBuilder: (context, index) {
                              return const SizedBox(height: 12);
                            },
                            itemBuilder: (context, index) {
                              return buildOrderCard(
                                displayedOrders[index],
                              );
                            },
                          ),

                      const SizedBox(height: 15),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: buildBottomNavigation(),
    );
  }
}
