
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../theme/business_theme.dart';

class CustomerPlaceOrder extends StatefulWidget {
  const CustomerPlaceOrder({super.key});

  @override
  State<CustomerPlaceOrder> createState() =>
      _CustomerPlaceOrderState();
}

class _CustomerPlaceOrderState extends State<CustomerPlaceOrder> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _quantityController =
  TextEditingController();

  final FlutterSecureStorage _secureStorage =
  const FlutterSecureStorage();

  final String baseUrl =
      'https://gas-daju-backend.onrender.com';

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

  // Only show domestic LPG for household customers.

  List<Map<String, dynamic>> get _filteredInventory {
    return _inventory.where((item) {
      return item['cylinder_type']?.toString().toUpperCase() ==
          'DOMESTIC';
    }).toList();
  }

  // Get selected inventory item.

  Map<String, dynamic>? get _selectedItem {
    for (final item in _inventory) {
      final id = int.tryParse(item['id']?.toString() ?? '');

      if (id == _selectedInventoryId) {
        return item;
      }
    }

    return null;
  }

  // Read price from backend inventory.

  double? _getPrice(Map<String, dynamic> item) {
    final value = item['price'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  // Format price in Nepali rupees.

  String _formatPrice(double? price) {
    if (price == null) return 'Price unavailable';

    if (price == price.roundToDouble()) {
      return 'Rs. ${price.toStringAsFixed(0)}';
    }

    return 'Rs. ${price.toStringAsFixed(2)}';
  }

  // Calculate total price.

  int get _enteredQuantity {
    return int.tryParse(_quantityController.text.trim()) ?? 0;
  }

  double? get _totalPrice {
    final item = _selectedItem;

    if (item == null || _enteredQuantity <= 0) {
      return null;
    }

    final price = _getPrice(item);

    if (price == null) return null;

    return price * _enteredQuantity;
  }

  // Get dealer name from inventory information.

  String _dealerName(Map<String, dynamic> item) {
    final dealer = item['dealer'];

    if (dealer is Map) {
      return dealer['business_name']?.toString() ??
          dealer['shop_name']?.toString() ??
          dealer['name']?.toString() ??
          dealer['dealer_name']?.toString() ??
          'Dealer';
    }

    if (dealer != null) {
      return 'Dealer #$dealer';
    }

    return 'Dealer';
  }

  // Fetch available inventory from backend.

  Future<void> _fetchInventory() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final token = await _secureStorage.read(
        key: 'accessToken',
      );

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

        final List<dynamic> records = decoded is List
            ? decoded
            : decoded is Map && decoded['results'] is List
            ? decoded['results']
            : [];

        final items = records
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          _inventory = items;
          _isLoading = false;

          // Clear selection if selected stock is unavailable.

          if (!_filteredInventory.any((item) {
            return int.tryParse(item['id']?.toString() ?? '') ==
                _selectedInventoryId;
          })) {
            _selectedInventoryId = null;
          }
        });
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        throw Exception(
          'Session expired. Please log in again.',
        );
      } else {
        throw Exception(
          'Could not load available LPG stock.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // Validate and submit customer order.

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final selectedItem = _selectedItem;

    if (selectedItem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select available LPG stock.'),
        ),
      );
      return;
    }

    final price = _getPrice(selectedItem);

    if (price == null || price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The selected LPG item does not have a valid price.',
          ),
        ),
      );
      return;
    }

    final quantity =
    int.parse(_quantityController.text.trim());

    final availableQuantity = int.tryParse(
      selectedItem['available_quantity']?.toString() ?? '',
    ) ??
        0;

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
      final token = await _secureStorage.read(
        key: 'accessToken',
      );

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
          _selectedInventoryId = null;
        });

        _quantityController.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Your LPG order was submitted successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );

        await _fetchInventory();
      } else {
        String message = 'Order submission failed.';

        try {
          final body = jsonDecode(response.body);

          if (body is Map && body.isNotEmpty) {
            final firstValue = body.values.first;

            message = firstValue is List
                ? firstValue.join(', ')
                : firstValue.toString();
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

    final selectedPrice = selectedItem == null
        ? null
        : _getPrice(selectedItem);

    final totalPrice = _totalPrice;

    return Scaffold(
      backgroundColor: BusinessColors.screenBackground,
      appBar: AppBar(
        backgroundColor: BusinessColors.headerBackground,
        elevation: 0,
        title: Text(
          'Place Order',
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
                  'Select your preferred LPG brand and enter the required quantity.',
                  style: BusinessTypography.body,
                ),

                const SizedBox(height: 24),

                _sectionTitle('Cylinder Category'),

                const SizedBox(height: 10),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(),
                  child: Row(
                    children: [
                      Icon(
                        Icons.home_outlined,
                        size: 30,
                        color: BusinessColors.primaryRed,
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Domestic LPG',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'For household use',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.check_circle,
                        color: BusinessColors.primaryRed,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                _sectionTitle('Select Available Stock'),

                const SizedBox(height: 10),

                if (_errorMessage != null)
                  Container(
                    width: double.infinity,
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
                    child: const Column(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 35,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No domestic LPG stock is currently available.',
                          textAlign: TextAlign.center,
                        ),
                      ],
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
                        final id = int.tryParse(
                          item['id']?.toString() ?? '',
                        );

                        final price = _getPrice(item);

                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(
                            '${item['brand'] ?? 'LPG'} - '
                                '${_dealerName(item)} '
                                '(${_formatPrice(price)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).where((item) {
                        return item.value != null;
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
                  onChanged: (_) {
                    setState(() {});
                  },
                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Please enter the required quantity';
                    }

                    final quantity =
                    int.tryParse(value.trim());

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
                        'Domestic LPG',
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
                        'Price per cylinder',
                        selectedItem == null
                            ? 'Not selected'
                            : _formatPrice(selectedPrice),
                      ),

                      const Divider(height: 22),

                      _summaryRow(
                        'Quantity',
                        _quantityController.text.isEmpty
                            ? 'Not entered'
                            : '${_quantityController.text} cylinders',
                      ),

                      const Divider(height: 22),

                      _summaryRow(
                        'Total Price',
                        _formatPrice(totalPrice),
                        isTotal: true,
                      ),

                      const Divider(height: 22),

                      _summaryRow(
                        'Order Status',
                        _orderStatus,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isSubmitting ||
                        _errorMessage != null ||
                        _filteredInventory.isEmpty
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
                      backgroundColor:
                      BusinessColors.primaryRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Your order request will be sent to the selected LPG dealer.',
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

  // SECTION TITLE

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: BusinessTypography.heading,
    );
  }

  // CARD DECORATION

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: BusinessColors.cardBackground,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: BusinessColors.cardBorder,
      ),
    );
  }

  // INPUT DECORATION

  InputDecoration _inputDecoration(
      String hint,
      IconData icon,
      ) {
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

  // ORDER SUMMARY ROW

  Widget _summaryRow(
      String title,
      String value, {
        bool isTotal = false,
      }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: isTotal
              ? const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          )
              : BusinessTypography.body,
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isTotal ? 16 : 13,
              fontWeight:
              isTotal ? FontWeight.bold : FontWeight.w600,
              color: isTotal
                  ? BusinessColors.primaryRed
                  : BusinessColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
