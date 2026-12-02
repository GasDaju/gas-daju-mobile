import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DealerOrderPage extends StatefulWidget {
  const DealerOrderPage({super.key});

  @override
  State<DealerOrderPage> createState() => _DealerOrderPageState();
}

class _DealerOrderPageState extends State<DealerOrderPage> {
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  static const String baseUrl =
      'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  List<dynamic> orders = [];
  bool isLoading = true;
  String selectedFilter = 'ALL';
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  // Get access token
  Future<String?> getAccessToken() async {
    return await storage.read(key: 'accessToken');
  }

  // Refresh expired access token
  Future<String?> refreshAccessToken() async {
    final refreshToken =
    await storage.read(key: 'refreshToken');

    if (refreshToken == null) return null;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/token/refresh/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        await storage.write(
          key: 'accessToken',
          value: data['access'],
        );

        if (data['refresh'] != null) {
          await storage.write(
            key: 'refreshToken',
            value: data['refresh'],
          );
        }

        return data['access'];
      }
    } catch (e) {
      debugPrint('Token refresh error: $e');
    }

    return null;
  }

  // API request helper
  Future<http.Response> apiRequest(
      String method,
      String endpoint, {
        Map<String, dynamic>? body,
      }) async {
    String? token = await getAccessToken();

    if (token == null) {
      throw Exception('Please log in again.');
    }

    Future<http.Response> sendRequest(String accessToken) {
      final uri = Uri.parse('$baseUrl$endpoint');

      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };

      if (method == 'GET') {
        return http.get(uri, headers: headers);
      }

      return http.patch(
        uri,
        headers: headers,
        body: jsonEncode(body),
      );
    }

    http.Response response = await sendRequest(token);

    if (response.statusCode == 401) {
      token = await refreshAccessToken();

      if (token == null) {
        throw Exception('Session expired. Please log in again.');
      }

      response = await sendRequest(token);
    }

    return response;
  }

  // Fetch dealer orders
  Future<void> fetchOrders() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await apiRequest(
        'GET',
        '/api/orders/dealer/',
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        List<dynamic> fetchedOrders;

        if (decoded is List) {
          fetchedOrders = decoded;
        } else if (decoded is Map &&
            decoded['results'] is List) {
          fetchedOrders = decoded['results'];
        } else {
          throw Exception('Unexpected orders response.');
        }

        if (!mounted) return;

        setState(() {
          orders = fetchedOrders;
          isLoading = false;
        });
      } else {
        throw Exception(
          'Unable to load orders. Status: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // Update order status
  Future<void> updateOrderStatus(
      int orderId,
      String newStatus,
      ) async {
    try {
      final response = await apiRequest(
        'PATCH',
        '/api/orders/dealer/$orderId/status/',
        body: {'status': newStatus},
      );

      if (response.statusCode == 200 ||
          response.statusCode == 204) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order #$orderId updated successfully.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        await fetchOrders();
      } else {
        String message = 'Unable to update order.';

        try {
          final data = jsonDecode(response.body);
          message = data.toString();
        } catch (_) {}

        throw Exception(message);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: primaryColor,
        ),
      );
    }
  }

  // Confirmation before changing status
  Future<void> confirmStatusUpdate(
      int orderId,
      String status,
      ) async {
    final action = status == 'ACCEPTED'
        ? 'accept'
        : status == 'REJECTED'
        ? 'reject'
        : 'complete';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Confirm $action'),
          content: Text(
            'Are you sure you want to $action order #$orderId?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await updateOrderStatus(orderId, status);
    }
  }

  // Filter orders
  List<dynamic> get filteredOrders {
    if (selectedFilter == 'ALL') {
      return orders;
    }

    return orders.where((order) {
      return order['status'] == selectedFilter;
    }).toList();
  }

  // Count orders by status
  int countOrders(String status) {
    return orders.where((order) {
      return order['status'] == status;
    }).length;
  }

  String formatDate(dynamic date) {
    if (date == null) return 'Date unavailable';

    try {
      final parsed = DateTime.parse(date.toString()).toLocal();

      return '${parsed.day}/${parsed.month}/${parsed.year} '
          '${parsed.hour.toString().padLeft(2, '0')}:'
          '${parsed.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return date.toString();
    }
  }

  Color statusColor(String status) {
    switch (status) {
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

  Widget buildStatusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: statusColor(status).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: statusColor(status),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Order card
  Widget buildOrderCard(Map<String, dynamic> order) {
    final int orderId = order['id'] is int
        ? order['id']
        : int.tryParse(order['id'].toString()) ?? 0;

    final String status = order['status']?.toString() ?? 'UNKNOWN';

    final int customerId = order['customer'] is int
        ? order['customer']
        : int.tryParse(order['customer'].toString()) ?? 0;

    final int inventoryId = order['inventory'] is int
        ? order['inventory']
        : int.tryParse(order['inventory'].toString()) ?? 0;

    final int quantity = order['quantity'] is int
        ? order['quantity']
        : int.tryParse(order['quantity'].toString()) ?? 0;

    final String notes = order['notes']?.toString() ?? '';

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #$orderId',
                  style: TextStyle(
                    color: darkColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                buildStatusChip(status),
              ],
            ),

            const Divider(height: 25),

            buildDetailRow(
              Icons.person_outline,
              'Customer ID',
              customerId.toString(),
            ),

            buildDetailRow(
              Icons.inventory_2_outlined,
              'Inventory ID',
              inventoryId.toString(),
            ),

            buildDetailRow(
              Icons.shopping_bag_outlined,
              'Quantity',
              '$quantity cylinder(s)',
            ),

            buildDetailRow(
              Icons.calendar_today_outlined,
              'Ordered on',
              formatDate(order['created_at']),
            ),

            if (notes.isNotEmpty)
              buildDetailRow(
                Icons.notes,
                'Notes',
                notes,
              ),

            if (status == 'PENDING') ...[
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        confirmStatusUpdate(
                          orderId,
                          'REJECTED',
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: BorderSide(color: primaryColor),
                      ),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        confirmStatusUpdate(
                          orderId,
                          'ACCEPTED',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],

            if (status == 'ACCEPTED') ...[
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    confirmStatusUpdate(
                      orderId,
                      'COMPLETED',
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Mark as Completed'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildDetailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$label: $value',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilterButton(String filter) {
    final bool isSelected = selectedFilter == filter;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(filter),
        selected: isSelected,
        selectedColor: primaryColor,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : darkColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        onSelected: (_) {
          setState(() {
            selectedFilter = filter;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: darkColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Customer Orders',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: fetchOrders,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh orders',
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: fetchOrders,
        color: primaryColor,
        child: isLoading
            ? const Center(
          child: CircularProgressIndicator(),
        )
            : errorMessage != null
            ? ListView(
          children: [
            const SizedBox(height: 100),
            const Icon(
              Icons.error_outline,
              size: 55,
              color: Colors.red,
            ),
            const SizedBox(height: 15),
            Center(
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 15),
            Center(
              child: ElevatedButton(
                onPressed: fetchOrders,
                child: const Text('Try Again'),
              ),
            ),
          ],
        )
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Manage Orders',
              style: TextStyle(
                color: darkColor,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: buildSummaryCard(
                    'Pending',
                    countOrders('PENDING'),
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: buildSummaryCard(
                    'Accepted',
                    countOrders('ACCEPTED'),
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: buildSummaryCard(
                    'Completed',
                    countOrders('COMPLETED'),
                    Colors.green,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text(
              'Filter Orders',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 10),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  buildFilterButton('ALL'),
                  buildFilterButton('PENDING'),
                  buildFilterButton('ACCEPTED'),
                  buildFilterButton('COMPLETED'),
                  buildFilterButton('REJECTED'),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (filteredOrders.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 65),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 65,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'No orders found',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Customer orders will appear here.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filteredOrders.map((order) {
                return buildOrderCard(
                  Map<String, dynamic>.from(order),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget buildSummaryCard(
      String title,
      int count,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 15,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
