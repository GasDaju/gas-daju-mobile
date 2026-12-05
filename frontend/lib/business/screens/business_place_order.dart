
import 'package:flutter/material.dart';
import '../../theme/business_theme.dart';

class BusinessPlaceOrder extends StatefulWidget {
  const BusinessPlaceOrder({super.key});

  @override
  State<BusinessPlaceOrder> createState() => _BusinessPlaceOrderState();
}

class _BusinessPlaceOrderState extends State<BusinessPlaceOrder> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _quantityController =
  TextEditingController();

  String _selectedCategory = 'Domestic';
  String? _selectedDealer;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _submitOrder() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Order submission will be available after backend integration.',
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
      body: SingleChildScrollView(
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
                'Provide your requirements to prepare a bulk order request.',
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
                      value: 'Domestic',
                      groupValue: _selectedCategory,
                      activeColor: BusinessColors.primaryRed,
                      title: const Text('Domestic LPG'),
                      subtitle: const Text(
                        'For household use',
                      ),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                    ),
                    RadioListTile<String>(
                      value: 'Commercial',
                      groupValue: _selectedCategory,
                      activeColor: BusinessColors.primaryRed,
                      title: const Text('Commercial LPG'),
                      subtitle: const Text(
                        'For business and commercial use',
                      ),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                    ),
                  ],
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

              _sectionTitle('Select Dealer'),

              const SizedBox(height: 10),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    Icon(
                      Icons.store_outlined,
                      size: 36,
                      color: BusinessColors.primaryRed,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No Dealers Available',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: BusinessColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Verified dealer records will appear here when available.',
                      textAlign: TextAlign.center,
                      style: BusinessTypography.body,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              _sectionTitle('Order Summary'),

              const SizedBox(height: 10),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryRow(
                      'Category',
                      '$_selectedCategory LPG',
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
                      'Dealer',
                      _selectedDealer ?? 'Not selected',
                    ),
                    const Divider(height: 22),
                    _summaryRow(
                      'Order Status',
                      'Not submitted',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitOrder,
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: const Text('Submit Order Request'),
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
                'Note: Order submission will be enabled after backend integration and dealer availability.',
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
