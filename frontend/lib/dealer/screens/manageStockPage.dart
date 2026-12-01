
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dealerProfile.dart';

class manageStock extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const manageStock({
    super.key,
    required this.profileData,
  });

  @override
  State<manageStock> createState() => _manageStockState();
}

class _manageStockState extends State<manageStock> {
  int selectedIndex = 1;

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  final FlutterSecureStorage storage = const FlutterSecureStorage();

  final String baseUrl = 'https://gas-daju-backend.onrender.com';

  List<Map<String, dynamic>> stockItems = [];
  List<Map<String, dynamic>> filteredStockItems = [];

  bool isLoading = true;
  String? errorMessage;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchInventory();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // GET A VALID ACCESS TOKEN
  Future<String?> getAccessToken() async {
    String? accessToken = await storage.read(key: 'accessToken');
    String? refreshToken = await storage.read(key: 'refreshToken');

    if (accessToken == null) return null;

    // Check/refresh token only when an API request returns 401.
    return accessToken;
  }

  // REFRESH ACCESS TOKEN
  Future<String?> refreshAccessToken() async {
    String? refreshToken = await storage.read(key: 'refreshToken');

    if (refreshToken == null) return null;

    final response = await http.post(
      Uri.parse('$baseUrl/api/token/refresh/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refresh': refreshToken}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final newAccessToken = data['access'];

      if (newAccessToken != null) {
        await storage.write(
          key: 'accessToken',
          value: newAccessToken,
        );
        return newAccessToken;
      }
    }

    return null;
  }

  // AUTHENTICATED API REQUEST
  Future<http.Response> apiRequest({
    required String method,
    required String endpoint,
    Map<String, dynamic>? body,
  }) async {
    String? accessToken = await storage.read(key: 'accessToken');

    if (accessToken == null) {
      throw Exception('Please log in again. Access token not found.');
    }

    Future<http.Response> sendRequest(String token) async {
      final url = Uri.parse('$baseUrl$endpoint');

      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      if (method == 'GET') {
        return http.get(url, headers: headers);
      } else if (method == 'POST') {
        return http.post(
          url,
          headers: headers,
          body: jsonEncode(body),
        );
      } else if (method == 'PATCH') {
        return http.patch(
          url,
          headers: headers,
          body: jsonEncode(body),
        );
      } else if (method == 'DELETE') {
        return http.delete(url, headers: headers);
      }

      throw Exception('Unsupported HTTP method.');
    }

    http.Response response = await sendRequest(accessToken);

    if (response.statusCode == 401) {
      String? newToken = await refreshAccessToken();

      if (newToken != null) {
        response = await sendRequest(newToken);
      }
    }

    return response;
  }

  // FETCH INVENTORY
  Future<void> fetchInventory() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await apiRequest(
        method: 'GET',
        endpoint: '/api/inventory/',
      );

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);

        final List<dynamic> data = decodedData is List
            ? decodedData
            : decodedData['results'] ?? [];

        final loadedItems = data.map((item) {
          return Map<String, dynamic>.from(item);
        }).toList();

        if (!mounted) return;

        setState(() {
          stockItems = loadedItems;
          filteredStockItems = loadedItems;
          isLoading = false;
        });
      } else {
        throw Exception(
          'Failed to load stock (${response.statusCode}): ${response.body}',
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

  // SEARCH
  void searchStock(String query) {
    final search = query.toLowerCase();

    setState(() {
      filteredStockItems = stockItems.where((item) {
        final name =
        (item['cylinder_name'] ?? '').toString().toLowerCase();
        final brand = (item['brand'] ?? '').toString().toLowerCase();
        final type =
        (item['cylinder_type'] ?? '').toString().toLowerCase();

        return name.contains(search) ||
            brand.contains(search) ||
            type.contains(search);
      }).toList();
    });
  }

  // STATISTICS
  int get totalStock {
    return stockItems.fold(
      0,
          (sum, item) =>
      sum + ((item['available_quantity'] ?? 0) as num).toInt(),
    );
  }

  int get lowStockCount {
    return stockItems.where((item) {
      return ((item['available_quantity'] ?? 0) as num) <= 5;
    }).length;
  }

  int get totalItems => stockItems.length;

  int get unavailableCount {
    return stockItems.where((item) {
      return item['is_available'] == false ||
          ((item['available_quantity'] ?? 0) as num) == 0;
    }).length;
  }

  int get maxStockQuantity {
    if (stockItems.isEmpty) return 1;

    int maximum = 0;

    for (final item in stockItems) {
      final quantity =
      ((item['available_quantity'] ?? 0) as num).toInt();

      if (quantity > maximum) maximum = quantity;
    }

    return maximum == 0 ? 1 : maximum;
  }

  // ADD STOCK
  Future<void> showAddStockDialog() async {
    final nameController = TextEditingController();
    final brandController = TextEditingController();
    final quantityController = TextEditingController();

    String cylinderType = 'DOMESTIC';
    bool isAvailable = true;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add New Stock'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Cylinder Name',
                        hintText: 'e.g. 12.5kg',
                      ),
                    ),
                    TextField(
                      controller: brandController,
                      decoration: const InputDecoration(
                        labelText: 'Gas Brand',
                        hintText: 'e.g. Nepal Gas',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: cylinderType,
                      decoration: const InputDecoration(
                        labelText: 'Cylinder Type',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'DOMESTIC',
                          child: Text('Domestic'),
                        ),
                        DropdownMenuItem(
                          value: 'COMMERCIAL',
                          child: Text('Commercial'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            cylinderType = value;
                          });
                        }
                      },
                    ),
                    TextField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Available Quantity',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available for customers'),
                      value: isAvailable,
                      activeColor: primaryColor,
                      onChanged: (value) {
                        setDialogState(() {
                          isAvailable = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty ||
                        brandController.text.trim().isEmpty ||
                        quantityController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please fill all fields.'),
                        ),
                      );
                      return;
                    }

                    final quantity =
                    int.tryParse(quantityController.text.trim());

                    if (quantity == null || quantity < 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enter a valid quantity.'),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await addStock(
                      name: nameController.text.trim(),
                      brand: brandController.text.trim(),
                      type: cylinderType,
                      quantity: quantity,
                      available: isAvailable,
                    );
                  },
                  child: const Text('Save Stock'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    brandController.dispose();
    quantityController.dispose();
  }

  Future<void> addStock({
    required String name,
    required String brand,
    required String type,
    required int quantity,
    required bool available,
  }) async {
    try {
      final response = await apiRequest(
        method: 'POST',
        endpoint: '/api/inventory/',
        body: {
          'cylinder_name': name,
          'brand': brand,
          'cylinder_type': type,
          'available_quantity': quantity,
          'is_available': available,
        },
      );

      if (response.statusCode == 201) {
        await fetchInventory();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock added successfully!')),
        );
      } else {
        throw Exception(response.body);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add stock: $e')),
      );
    }
  }

  // EDIT STOCK
  Future<void> showEditStockDialog(
      Map<String, dynamic> item,
      ) async {
    final nameController = TextEditingController(
      text: (item['cylinder_name'] ?? '').toString(),
    );
    final brandController = TextEditingController(
      text: (item['brand'] ?? '').toString(),
    );
    final quantityController = TextEditingController(
      text: (item['available_quantity'] ?? 0).toString(),
    );

    String cylinderType =
    (item['cylinder_type'] ?? 'DOMESTIC').toString();
    bool isAvailable = item['is_available'] == true;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Stock'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Cylinder Name',
                      ),
                    ),
                    TextField(
                      controller: brandController,
                      decoration: const InputDecoration(
                        labelText: 'Brand',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: cylinderType,
                      decoration: const InputDecoration(
                        labelText: 'Cylinder Type',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'DOMESTIC',
                          child: Text('Domestic'),
                        ),
                        DropdownMenuItem(
                          value: 'COMMERCIAL',
                          child: Text('Commercial'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            cylinderType = value;
                          });
                        }
                      },
                    ),
                    TextField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available for customers'),
                      value: isAvailable,
                      activeColor: primaryColor,
                      onChanged: (value) {
                        setDialogState(() {
                          isAvailable = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final quantity =
                    int.tryParse(quantityController.text.trim());

                    if (nameController.text.trim().isEmpty ||
                        brandController.text.trim().isEmpty ||
                        quantity == null ||
                        quantity < 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter valid details.'),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await updateStock(
                      id: item['id'],
                      name: nameController.text.trim(),
                      brand: brandController.text.trim(),
                      type: cylinderType,
                      quantity: quantity,
                      available: isAvailable,
                    );
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    brandController.dispose();
    quantityController.dispose();
  }

  Future<void> updateStock({
    required dynamic id,
    required String name,
    required String brand,
    required String type,
    required int quantity,
    required bool available,
  }) async {
    try {
      final response = await apiRequest(
        method: 'PATCH',
        endpoint: '/api/inventory/$id/',
        body: {
          'cylinder_name': name,
          'brand': brand,
          'cylinder_type': type,
          'available_quantity': quantity,
          'is_available': available,
        },
      );

      if (response.statusCode == 200) {
        await fetchInventory();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock updated successfully!')),
        );
      } else {
        throw Exception(response.body);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update stock: $e')),
      );
    }
  }

  // RESTOCK
  Future<void> showRestockDialog(
      Map<String, dynamic> item,
      ) async {
    final quantityController = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Restock Cylinder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Current quantity: ${item['available_quantity'] ?? 0}',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantity to add',
                  hintText: 'Enter additional cylinders',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final amount =
                int.tryParse(quantityController.text.trim());

                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a quantity greater than 0.'),
                    ),
                  );
                  return;
                }

                final current =
                ((item['available_quantity'] ?? 0) as num).toInt();

                final newQuantity = current + amount;

                Navigator.pop(dialogContext);

                await updateStock(
                  id: item['id'],
                  name: (item['cylinder_name'] ?? '').toString(),
                  brand: (item['brand'] ?? '').toString(),
                  type: (item['cylinder_type'] ?? 'DOMESTIC').toString(),
                  quantity: newQuantity,
                  available: true,
                );
              },
              child: const Text('Add Quantity'),
            ),
          ],
        );
      },
    );

    quantityController.dispose();
  }

  // DELETE STOCK
  Future<void> deleteStock(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Stock'),
          content: Text(
            'Are you sure you want to delete '
                '${item['cylinder_name'] ?? 'this stock item'}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final response = await apiRequest(
        method: 'DELETE',
        endpoint: '/api/inventory/${item['id']}/',
      );

      if (response.statusCode == 204 ||
          response.statusCode == 200) {
        await fetchInventory();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock deleted.')),
        );
      } else {
        throw Exception(response.body);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete stock: $e')),
      );
    }
  }

  // GO HOME
  void goHome() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  // UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Container(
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
                  // BACK TO HOME
                  GestureDetector(
                    onTap: goHome,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: primaryColor,
                        ),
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

                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFFFFF7F7),
                    child: Container(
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
                    ),
                  ),

                  const SizedBox(width: 10),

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
            ),

            // BODY
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SEARCH
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: TextField(
                              controller: searchController,
                              onChanged: searchStock,
                              decoration: InputDecoration(
                                hintText: 'Search cylinders or stock...',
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
                                contentPadding:
                                const EdgeInsets.symmetric(vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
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
                          onTap: fetchInventory,
                          child: Container(
                            height: 48,
                            width: 48,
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

                    const SizedBox(height: 20),

                    // STATISTICS
                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            title: 'Total Stock',
                            value: '$totalStock',
                            subtitle: 'pcs available',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _statCard(
                            title: 'Low Stock',
                            value: '$lowStockCount',
                            subtitle: 'items at 5 or less',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            title: 'Stock Items',
                            value: '$totalItems',
                            subtitle: 'different items',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _statCard(
                            title: 'Unavailable',
                            value: '$unavailableCount',
                            subtitle: 'items unavailable',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ADD STOCK
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: showAddStockDialog,
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('Add New Stock'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: primaryColor,
                          side: BorderSide(
                            color: primaryColor,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Stock Items',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF480708),
                          ),
                        ),
                        GestureDetector(
                          onTap: fetchInventory,
                          child: Text(
                            'Refresh',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),

                    if (!isLoading && errorMessage != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: fetchInventory,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),

                    if (!isLoading &&
                        errorMessage == null &&
                        filteredStockItems.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(30),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 45,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                stockItems.isEmpty
                                    ? 'No stock added yet.'
                                    : 'No matching stock found.',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // STOCK LIST
                    if (!isLoading && errorMessage == null)
                      ...filteredStockItems.map((item) {
                        final quantity =
                        ((item['available_quantity'] ?? 0) as num).toInt();

                        final name =
                        (item['cylinder_name'] ?? 'Unnamed Cylinder')
                            .toString();

                        final brand =
                        (item['brand'] ?? 'Unknown Brand').toString();

                        final type =
                        (item['cylinder_type'] ?? 'Unknown Type')
                            .toString();

                        final isAvailable =
                            item['is_available'] == true && quantity > 0;

                        final status = quantity <= 5 && quantity > 0
                            ? 'Low Stock'
                            : isAvailable
                            ? 'Available'
                            : 'Unavailable';

                        return _stockItemCard(
                          item: item,
                          name: name,
                          brand: brand,
                          type: type,
                          quantity: quantity,
                          status: status,
                          isAvailable: isAvailable,
                        );
                      }),

                    const SizedBox(height: 20),
                  ],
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
            if (index == 0) {
              goHome();
            } else if (index == 1) {
              setState(() {
                selectedIndex = 1;
              });
            } else if (index == 2) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Order page will be connected next.'),
                ),
              );
            } else if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => dealerProfile(
                    profileData: widget.profileData,
                  ),
                ),
              );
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

  // STATISTIC CARD
  Widget _statCard({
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

  // STOCK ITEM CARD
  Widget _stockItemCard({
    required Map<String, dynamic> item,
    required String name,
    required String brand,
    required String type,
    required int quantity,
    required String status,
    required bool isAvailable,
  }) {
    final double progress = quantity / maxStockQuantity;
    final bool isLow = quantity <= 5 && quantity > 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      brand,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      type,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isLow
                      ? Colors.orange.shade50
                      : isAvailable
                      ? Colors.green.shade50
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isLow
                        ? Colors.orange
                        : isAvailable
                        ? Colors.green
                        : Colors.grey,
                  ),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    color: isLow
                        ? Colors.orange.shade800
                        : isAvailable
                        ? Colors.green.shade800
                        : Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$quantity pcs available',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                isLow ? Colors.orange : primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _stockActionButton(
                  icon: Icons.edit,
                  label: 'Edit',
                  onTap: () => showEditStockDialog(item),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _stockActionButton(
                  icon: Icons.add,
                  label: 'Restock',
                  primary: true,
                  onTap: () => showRestockDialog(item),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _stockActionButton(
                  icon: Icons.delete_outline,
                  label: 'Delete',
                  onTap: () => deleteStock(item),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // STOCK ACTION BUTTON
  Widget _stockActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: primary ? primaryColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: primary ? Colors.black : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: primary ? Colors.white : Colors.grey.shade700,
              size: 16,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: primary ? Colors.white : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
