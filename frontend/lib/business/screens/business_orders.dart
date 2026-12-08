
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../theme/business_theme.dart';

class BusinessOrders extends StatefulWidget {
  const BusinessOrders({super.key});

  @override
  State<BusinessOrders> createState() => _BusinessOrdersState();
}

class _BusinessOrdersState extends State<BusinessOrders> {
  final FlutterSecureStorage _secureStorage =
  const FlutterSecureStorage();

  final String baseUrl = 'http://10.0.2.2:8000';

  List<Map<String, dynamic>> _orders = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  // Fetch the business's orders from the backend.
  Future<void> _fetchOrders() async {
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
          _orders = orders;
          _isLoading = false;
        });
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception('Unable to load your orders.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Color _statusColor(String status) {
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

  // Convert the backend date into a readable local date and time.
  String _formatDate(dynamic dateValue) {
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

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final status = order['status']?.toString() ?? 'PENDING';
    final statusColor = _statusColor(status);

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${order['id'] ?? '-'}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: BusinessColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          _detailRow(
            Icons.inventory_2_outlined,
            'Inventory ID',
            '${order['inventory'] ?? '-'}',
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.numbers,
            'Quantity',
            '${order['quantity'] ?? '-'} cylinders',
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.store_outlined,
            'Dealer ID',
            '${order['dealer'] ?? '-'}',
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.calendar_today_outlined,
            'Order Date',
            _formatDate(order['created_at']),
          ),
          if (order['notes'] != null &&
              order['notes'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            _detailRow(
              Icons.notes,
              'Notes',
              order['notes'].toString(),
            ),
          ],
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
      children: [
        Icon(
          icon,
          size: 18,
          color: BusinessColors.primaryRed,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: BusinessTypography.body,
          ),
        ),
        Flexible(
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

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 65,
              color: BusinessColors.primaryRed,
            ),
            const SizedBox(height: 20),
            Text(
              'No Orders Yet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: BusinessColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your submitted orders will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: BusinessColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 50,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _fetchOrders,
              child: const Text('Try Again'),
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
      appBar: AppBar(
        backgroundColor: BusinessColors.headerBackground,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'My Orders',
          style: TextStyle(
            color: BusinessColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _fetchOrders,
            icon: Icon(
              Icons.refresh,
              color: BusinessColors.primaryRed,
            ),
            tooltip: 'Refresh orders',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : _errorMessage != null
          ? _buildErrorState()
          : RefreshIndicator(
        onRefresh: _fetchOrders,
        child: _orders.isEmpty
            ? _buildEmptyState()
            : ListView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Total Orders: ${_orders.length}',
              style: BusinessTypography.heading,
            ),
            const SizedBox(height: 16),
            ..._orders.map(_buildOrderCard),
          ],
        ),
      ),
    );
  }
}
