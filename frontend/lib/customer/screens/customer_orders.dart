
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class CustomerOrders extends StatefulWidget {
  final VoidCallback? onBack;
  final Map<String, dynamic> profileData;

  const CustomerOrders({
    super.key,
    required this.profileData,
    this.onBack,
  });

  @override
  State<CustomerOrders> createState() => _CustomerOrdersState();
}

class _CustomerOrdersState extends State<CustomerOrders> {
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  List<Map<String, dynamic>> orders = [];

  bool isLoading = true;
  String? errorMessage;
  bool isCancelling = false;
  int? cancellingOrderId;

  File? headerLocalImage;
  String? headerProfileImageUrl;

  String selectedStatus = 'ALL';
  String searchQuery = '';

  final TextEditingController searchController = TextEditingController();

  String get _userIdentifier {
    final profile = widget.profileData;
    final id = profile['id']?.toString() ?? '';
    final username = profile['username']?.toString() ?? '';

    return id.isNotEmpty
        ? id
        : (username.isNotEmpty ? username : 'default_customer');
  }

  String get _localImageKey =>
      'saved_profile_image_path_$_userIdentifier';

  String get _remoteImageKey =>
      'saved_profile_image_url_$_userIdentifier';

  String? _extractImageUrl(dynamic data) {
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
        final value = data[key];

        if (value != null &&
            value.toString().isNotEmpty &&
            value.toString() != 'null') {
          return value.toString();
        }
      }
    }

    return null;
  }

  Future<void> _loadHeaderProfileImage() async {
    try {
      final savedPath = await storage.read(key: _localImageKey);
      final savedUrl = await storage.read(key: _remoteImageKey);
      final profileDataUrl = _extractImageUrl(widget.profileData);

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
        } else if (profileDataUrl != null &&
            profileDataUrl.isNotEmpty) {
          headerProfileImageUrl = profileDataUrl;
        } else {
          headerProfileImageUrl = null;
        }
      });
    } catch (e) {
      debugPrint('Error loading customer profile image: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadHeaderProfileImage();
    fetchOrders();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ACCESS TOKEN

  Future<String?> getAccessToken() async {
    return await storage.read(key: 'accessToken');
  }

  // REFRESH TOKEN

  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken = await storage.read(key: 'refreshToken');

      if (refreshToken == null || refreshToken.isEmpty) {
        return null;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/token/refresh/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newToken = data['access']?.toString();

        if (newToken != null && newToken.isNotEmpty) {
          await storage.write(
            key: 'accessToken',
            value: newToken,
          );
          return newToken;
        }
      }

      debugPrint('Token refresh failed: ${response.statusCode}');
      debugPrint(response.body);
      return null;
    } catch (e) {
      debugPrint('Token refresh error: $e');
      return null;
    }
  }

  // GET CUSTOMER ORDERS

  Future<http.Response> getOrders(String token) {
    return http.get(
      Uri.parse('$baseUrl/api/orders/customer/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
  }

  // GET VALID TOKEN

  Future<String?> getValidAccessToken() async {
    String? token = await getAccessToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    return token;
  }

  // FETCH ORDERS

  Future<void> fetchOrders() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      String? token = await getValidAccessToken();

      if (token == null) {
        throw Exception('No access token found. Please log in again.');
      }

      http.Response response = await getOrders(token);

      if (response.statusCode == 401) {
        final newToken = await refreshAccessToken();

        if (newToken == null) {
          throw Exception('Your session has expired. Please log in again.');
        }

        response = await getOrders(newToken);
      }

      debugPrint('CUSTOMER ORDERS STATUS: ${response.statusCode}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        final List<dynamic> records = decoded is List
            ? decoded
            : decoded is Map && decoded['results'] is List
            ? decoded['results']
            : [];

        final loadedOrders = records
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          orders = loadedOrders;
          isLoading = false;
          errorMessage = null;
        });
      } else if (response.statusCode == 403) {
        throw Exception(
          'Your Customer account does not have permission to access orders.',
        );
      } else {
        debugPrint(response.body);
        throw Exception(
          'Unable to load orders. Error code: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // CUSTOMER-SPECIFIC ORDER NUMBERS

  Map<int, int> get customerOrderNumbers {
    final sortedOrders = List<Map<String, dynamic>>.from(orders);

    sortedOrders.sort((a, b) {
      final dateA = DateTime.tryParse(
        a['created_at']?.toString() ?? '',
      );

      final dateB = DateTime.tryParse(
        b['created_at']?.toString() ?? '',
      );

      if (dateA != null && dateB != null) {
        final comparison = dateA.compareTo(dateB);

        if (comparison != 0) return comparison;
      }

      final idA = int.tryParse(a['id']?.toString() ?? '') ?? 0;
      final idB = int.tryParse(b['id']?.toString() ?? '') ?? 0;

      return idA.compareTo(idB);
    });

    final Map<int, int> numbers = {};

    for (int i = 0; i < sortedOrders.length; i++) {
      final id = int.tryParse(
        sortedOrders[i]['id']?.toString() ?? '',
      );

      if (id != null) {
        numbers[id] = i + 1;
      }
    }

    return numbers;
  }

  // CANCEL ORDER API

  Future<void> cancelOrder(int orderId) async {
    if (isCancelling) return;

    setState(() {
      isCancelling = true;
      cancellingOrderId = orderId;
    });

    try {
      String? token = await getAccessToken();

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      Future<http.Response> sendCancelRequest(String accessToken) {
        return http.post(
          Uri.parse('$baseUrl/api/orders/$orderId/cancel/'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        );
      }

      http.Response response = await sendCancelRequest(token);

      if (response.statusCode == 401) {
        final newToken = await refreshAccessToken();

        if (newToken == null) {
          throw Exception('Your session has expired. Please log in again.');
        }

        response = await sendCancelRequest(newToken);
      }

      if (response.statusCode == 200) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order cancelled successfully.'),
            backgroundColor: Colors.green,
          ),
        );

        await fetchOrders();
      } else {
        String message = 'Unable to cancel this order.';

        try {
          final data = jsonDecode(response.body);

          if (data is Map && data['detail'] != null) {
            message = data['detail'].toString();
          } else if (data is Map && data['non_field_errors'] != null) {
            message = data['non_field_errors'].toString();
          } else if (data is Map && data['status'] != null) {
            message = data['status'].toString();
          } else {
            message = data.toString();
          }
        } catch (_) {
          message = response.body;
        }

        throw Exception(message);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCancelling = false;
          cancellingOrderId = null;
        });
      }
    }
  }

  // CONFIRM CANCELLATION

  Future<void> confirmCancelOrder(int orderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final displayNumber = customerOrderNumbers[orderId] ?? '-';

        return AlertDialog(
          title: const Text('Cancel Order?'),
          content: Text(
            'Are you sure you want to cancel Order #$displayNumber?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Keep Order'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Yes, Cancel'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await cancelOrder(orderId);
    }
  }

  // CUSTOMER HEADER

  Widget buildHeader() {
    final username = widget.profileData['full_name'] ??
        widget.profileData['username'] ??
        'Customer';

    final location =
        widget.profileData['location'] ?? 'Location unavailable';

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
      color: const Color(0xFFFFF7F7),
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 18,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.onBack != null) {
                widget.onBack!();
              } else {
                Navigator.pop(context);
              }
            },
            child: Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: primaryColor),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: 17,
                color: darkColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white,
            backgroundImage: imageProvider,
            onBackgroundImageError: imageProvider != null
                ? (exception, stackTrace) {
              debugPrint('Header image error: $exception');
            }
                : null,
            child: imageProvider == null
                ? Icon(
              Icons.person,
              color: primaryColor,
              size: 23,
            )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $username!',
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
                    Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        location.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: primaryColor,
              border: Border.all(color: Colors.black, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Customer',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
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

  List<Map<String, dynamic>> get filteredOrders {
    return orders.where((order) {
      final status = (order['status'] ?? 'PENDING')
          .toString()
          .toUpperCase();

      if (selectedStatus != 'ALL' && status != selectedStatus) {
        return false;
      }

      if (searchQuery.isEmpty) return true;

      final orderId = (order['id'] ?? '').toString().toLowerCase();
      final inventory = (order['inventory'] ?? '').toString().toLowerCase();
      final dealer = (order['dealer'] ?? '').toString().toLowerCase();
      final notes = (order['notes'] ?? '').toString().toLowerCase();

      return orderId.contains(searchQuery) ||
          inventory.contains(searchQuery) ||
          dealer.contains(searchQuery) ||
          notes.contains(searchQuery) ||
          status.toLowerCase().contains(searchQuery);
    }).toList();
  }

  // STATUS COLOUR

  Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACCEPTED':
        return Colors.green;
      case 'COMPLETED':
        return Colors.blue;
      case 'REJECTED':
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  // FORMAT DATE

  String formatDate(dynamic dateValue) {
    if (dateValue == null) return 'Date unavailable';

    try {
      final date = DateTime.parse(dateValue.toString()).toLocal();

      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateValue.toString();
    }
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
        border: Border.all(color: Colors.grey.shade300),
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

  // SEARCH BAR

  Widget buildSearchBar() {
    return Row(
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
                hintText: 'Search orders...',
                hintStyle: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Colors.black),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Colors.black),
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
          onTap: isLoading ? null : fetchOrders,
          child: Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.black),
            ),
            child: const Icon(Icons.refresh, color: Colors.black),
          ),
        ),
      ],
    );
  }

  // STATUS FILTER

  Widget buildStatusFilters() {
    final statuses = [
      'ALL',
      'PENDING',
      'ACCEPTED',
      'COMPLETED',
      'REJECTED',
      'CANCELLED',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: statuses.map((status) {
          final isSelected = selectedStatus == status;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedStatus = status;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? primaryColor : Colors.grey.shade300,
                ),
              ),
              child: Text(
                status == 'ALL'
                    ? 'All Orders'
                    : status[0] + status.substring(1).toLowerCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : darkColor,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ORDER CARD

  Widget buildOrderCard(Map<String, dynamic> order) {
    final status =
    (order['status'] ?? 'PENDING').toString().toUpperCase();

    final color = statusColor(status);
    final orderId = int.tryParse(order['id']?.toString() ?? '');
    final displayOrderNumber =
    orderId != null ? customerOrderNumbers[orderId] : null;

    final canCancel = status == 'PENDING' && orderId != null;
    final isThisOrderCancelling =
        isCancelling && cancellingOrderId == orderId;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${displayOrderNumber ?? '-'}',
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
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Inventory ID: ${order['inventory'] ?? '-'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Quantity: ${order['quantity'] ?? '-'} cylinders',
            style: TextStyle(
              fontSize: 11,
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
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Dealer ID: ${order['dealer'] ?? '-'}',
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
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: Colors.grey.shade500,
              ),
              const SizedBox(width: 5),
              Text(
                formatDate(order['created_at']),
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
          if (order['notes'] != null &&
              order['notes'].toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Divider(color: Colors.grey.shade200, height: 1),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.notes, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    order['notes'].toString(),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // CANCEL BUTTON: ONLY FOR PENDING ORDERS

          if (canCancel) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: isCancelling
                    ? null
                    : () => confirmCancelOrder(orderId),
                icon: isThisOrderCancelling
                    ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFAD3636),
                  ),
                )
                    : const Icon(Icons.cancel_outlined, size: 17),
                label: Text(
                  isThisOrderCancelling
                      ? 'Cancelling...'
                      : 'Cancel Order',
                  style: const TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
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
        border: Border.all(color: Colors.grey.shade300),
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

  // ERROR SECTION

  Widget buildErrorSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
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
          const SizedBox(height: 8),
          Text(
            errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11),
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: fetchOrders,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // ORDERS CONTENT

  Widget buildOrdersContent() {
    final displayedOrders = filteredOrders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSearchBar(),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: buildStatCard(
                title: 'Pending Orders',
                value: '$pendingOrders',
                subtitle: 'Awaiting response',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: buildStatCard(
                title: 'Accepted Orders',
                value: '$acceptedOrders',
                subtitle: 'In progress',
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
                value: '$totalOrders',
                subtitle: 'All order statuses',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Filter Orders',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF480708),
          ),
        ),
        const SizedBox(height: 10),
        buildStatusFilters(),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Your Orders',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF480708),
              ),
            ),
            Text(
              '${displayedOrders.length} orders',
              style: TextStyle(
                fontSize: 12,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (displayedOrders.isEmpty)
          buildEmptySection(
            searchQuery.isNotEmpty
                ? 'No matching orders found.'
                : selectedStatus == 'ALL'
                ? 'You have not placed any orders yet.'
                : 'No ${selectedStatus.toLowerCase()} orders found.',
          )
        else
          ...displayedOrders.map(buildOrderCard),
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
                onRefresh: fetchOrders,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(25, 20, 25, 20),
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
                        buildErrorSection()
                      else
                        buildOrdersContent(),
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
