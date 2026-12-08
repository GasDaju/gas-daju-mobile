
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../theme/business_theme.dart';

class BusinessPlaceOrder extends StatefulWidget {
  const BusinessPlaceOrder({super.key});

  @override
  State<BusinessPlaceOrder> createState() => _BusinessPlaceOrderState();
}

class _BusinessPlaceOrderState extends State<BusinessPlaceOrder> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _quantityController =
  TextEditingController();
  final FlutterSecureStorage _secureStorage =
  const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';
  String _selectedCategory = 'DOMESTIC';
  int? _selectedInventoryId;

  List<Map<String, dynamic>> _inventory = [];

  bool _isLoading = true;
  bool _isSubmitting = false;

  String _orderStatus = 'Not submitted';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchInventory();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredInventory {
    return _inventory.where((item) {
      return item['cylinder_type'] == _selectedCategory;
    }).toList();
  }

  Map<String, dynamic>? get _selectedItem {
    for (final item in _inventory) {
      if (item['id'] == _selectedInventoryId) {
        return item;
      }
    }

    return null;
  }

  // Get the dealer's name from the inventory information.
  String _dealerName(Map<String, dynamic> item) {
    final dealer = item['dealer'];

    if (dealer is Map) {
      return dealer['business_name']?.toString() ??
          dealer['name']?.toString() ??
          dealer['dealer_name']?.toString() ??
          'Dealer';
    }

    return 'Dealer #$dealer';
  }

  // Fetch available stock from the backend.
  Future<void> _fetchInventory() async {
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
        Uri.parse('$baseUrl/api/inventory/customer/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        final List<dynamic> records =
        decoded is List ? decoded : decoded['results'] ?? [];

        final items = records
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          _inventory = items;
          _isLoading = false;

          // Clear the selection if it is no longer available.
          if (!_filteredInventory.any(
                (item) => item['id'] == _selectedInventoryId,
          )) {
            _selectedInventoryId = null;
          }
        });
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception('Could not load available stock.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // Validate and submit the bulk order.
  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final selectedItem = _selectedItem;

    if (selectedItem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select available stock.'),
        ),
      );
      return;
    }

    final quantity = int.parse(_quantityController.text.trim());
    final availableQuantity =
        int.tryParse(selectedItem['available_quantity'].toString()) ?? 0;

    if (quantity > availableQuantity) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Only $availableQuantity cylinders are available.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final token = await _secureStorage.read(key: 'accessToken');

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/orders/customer/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inventory': selectedItem['id'],
          'quantity': quantity,
        }),
      );

      if (response.statusCode == 201) {
        if (!mounted) return;

        setState(() {
          _orderStatus = 'Submitted';
          _isSubmitting = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Your bulk order was submitted successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );

        _quantityController.clear();
        await _fetchInventory();
      } else {
        String message = 'Order submission failed.';

        try {
          final body = jsonDecode(response.body);

          if (body is Map && body.isNotEmpty) {
            message = body.values.first.toString();
          }
        } catch (_) {}

        throw Exception(message);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedItem = _selectedItem;

    return Scaffold(
      backgroundColor: BusinessColors.screenBackground,
      appBar: AppBar(
        backgroundColor: BusinessColors.headerBackground,
        elevation: 0,
        title: Text(
          'Place Bulk Order',
          style: TextStyle(
            color: BusinessColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(
          color: BusinessColors.textPrimary,
        ),
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh: _fetchInventory,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order LPG Cylinders',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: BusinessColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Select available stock and enter your requirements.',
                  style: BusinessTypography.body,
                ),
                const SizedBox(height: 24),

                _sectionTitle('Cylinder Category'),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: _cardDecoration(),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'DOMESTIC',
                        groupValue: _selectedCategory,
                        activeColor: BusinessColors.primaryRed,
                        title: const Text('Domestic LPG'),
                        subtitle: const Text('For household use'),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                            _selectedInventoryId = null;
                          });
                        },
                      ),
                      RadioListTile<String>(
                        value: 'COMMERCIAL',
                        groupValue: _selectedCategory,
                        activeColor: BusinessColors.primaryRed,
                        title: const Text('Commercial LPG'),
                        subtitle: const Text(
                          'For business and commercial use',
                        ),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                            _selectedInventoryId = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                _sectionTitle('Select Available Stock'),
                const SizedBox(height: 10),

                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _cardDecoration(),
                    child: Column(
                      children: [
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _fetchInventory,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                else if (_filteredInventory.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: _cardDecoration(),
                    child: const Text(
                      'No available stock found for this category.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _cardDecoration(),
                    child: DropdownButtonFormField<int>(
                      value: _selectedInventoryId,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        'Choose brand and dealer',
                        Icons.store_outlined,
                      ),
                      items: _filteredInventory.map((item) {
                        return DropdownMenuItem<int>(
                          value: item['id'] as int,
                          child: Text(
                            '${item['brand']} - ${_dealerName(item)} '
                                '(${item['available_quantity']} available)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedInventoryId = value;
                        });
                      },
                    ),
                  ),

                const SizedBox(height: 22),

                _sectionTitle('Required Quantity'),
                const SizedBox(height: 10),

                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration(
                    'Enter number of cylinders',
                    Icons.inventory_2_outlined,
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the required quantity';
                    }

                    final quantity = int.tryParse(value.trim());

                    if (quantity == null || quantity <= 0) {
                      return 'Enter a valid quantity greater than zero';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 22),

                _sectionTitle('Order Summary'),
                const SizedBox(height: 10),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(),
                  child: Column(
                    children: [
                      _summaryRow(
                        'Category',
                        '${_selectedCategory == 'DOMESTIC' ? 'Domestic' : 'Commercial'} LPG',
                      ),
                      const Divider(height: 22),
                      _summaryRow(
                        'Brand',
                        selectedItem?['brand']?.toString() ??
                            'Not selected',
                      ),
                      const Divider(height: 22),
                      _summaryRow(
                        'Dealer',
                        selectedItem == null
                            ? 'Not selected'
                            : _dealerName(selectedItem),
                      ),
                      const Divider(height: 22),
                      _summaryRow(
                        'Quantity',
                        _quantityController.text.isEmpty
                            ? 'Not entered'
                            : '${_quantityController.text} cylinders',
                      ),
                      const Divider(height: 22),
                      _summaryRow('Order Status', _orderStatus),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed:
                    _isSubmitting || _errorMessage != null
                        ? null
                        : _submitOrder,
                    icon: _isSubmitting
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(
                      Icons.shopping_cart_outlined,
                    ),
                    label: Text(
                      _isSubmitting
                          ? 'Submitting...'
                          : 'Submit Order Request',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BusinessColors.primaryRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Orders are submitted to the selected dealer based on available stock.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: BusinessColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: BusinessTypography.heading,
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: BusinessColors.cardBackground,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: BusinessColors.cardBorder,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(
        icon,
        color: BusinessColors.primaryRed,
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
        ),
      ),
    );
  }

  Widget _summaryRow(String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: BusinessTypography.body,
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
}
