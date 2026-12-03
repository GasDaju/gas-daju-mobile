
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dealerOrderPage.dart';
import 'dealerProfile.dart';

class manageStockPage extends StatefulWidget {
  final Map<String, dynamic> profileData;

  const manageStockPage({
    super.key,
    required this.profileData,
  });

  @override
  State<manageStockPage> createState() => _manageStockPageState();
}

class _manageStockPageState extends State<manageStockPage> {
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

  File? headerLocalImage;
  String? headerProfileImageUrl;

  final TextEditingController searchController = TextEditingController();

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
    fetchInventory();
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

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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

          final search = searchController.text.toLowerCase();

          filteredStockItems = loadedItems.where((item) {
            final name = (item['cylinder_name'] ?? '')
                .toString()
                .toLowerCase();

            final brand = (item['brand'] ?? '')
                .toString()
                .toLowerCase();

            final type = (item['cylinder_type'] ?? '')
                .toString()
                .toLowerCase();

            return name.contains(search) ||
                brand.contains(search) ||
                type.contains(search);
          }).toList();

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
        final name = (item['cylinder_name'] ?? '')
            .toString()
            .toLowerCase();

        final brand = (item['brand'] ?? '')
            .toString()
            .toLowerCase();

        final type = (item['cylinder_type'] ?? '')
            .toString()
            .toLowerCase();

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

  // ADD STOCK DIALOG
  Future<void> showAddStockDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return AddStockDialog(primaryColor: primaryColor);
      },
    );

    if (result == null || !mounted) return;

    await addStock(
      name: result['name'],
      type: result['type'],
      quantity: result['quantity'],
      price: result['price'],
      available: result['available'],
    );
  }

  // ADD STOCK API
  Future<void> addStock({
    required String name,
    required String type,
    required int quantity,
    required double price,
    required bool available,
  }) async {
    try {
      final response = await apiRequest(
        method: 'POST',
        endpoint: '/api/inventory/',
        body: {
          'cylinder_name': name,
          'brand': name,
          'cylinder_type': type,
          'available_quantity': quantity,
          'price': price,
          'is_available': available,
        },
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stock added successfully!'),
          ),
        );

        await fetchInventory();
      } else {
        throw Exception(
          'Server error (${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add stock: $e')),
      );
    }
  }

  // EDIT STOCK DIALOG
  Future<void> showEditStockDialog(Map<String, dynamic> item) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return EditStockDialog(
          item: item,
          primaryColor: primaryColor,
        );
      },
    );

    if (result == null || !mounted) return;

    await updateStock(
      id: item['id'],
      name: result['name'],
      type: result['type'],
      quantity: result['quantity'],
      price: result['price'],
      available: result['available'],
    );
  }

  // UPDATE STOCK API
  Future<void> updateStock({
    required dynamic id,
    required String name,
    required String type,
    required int quantity,
    required double price,
    required bool available,
  }) async {
    try {
      final response = await apiRequest(
        method: 'PATCH',
        endpoint: '/api/inventory/$id/',
        body: {
          'cylinder_name': name,
          'brand': name,
          'cylinder_type': type,
          'available_quantity': quantity,
          'price': price,
          'is_available': available,
        },
      );

      if (response.statusCode == 200) {
        await fetchInventory();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stock updated successfully!'),
          ),
        );
      } else {
        throw Exception(
          'Server error (${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update stock: $e')),
      );
    }
  }

  // RESTOCK DIALOG
  Future<void> showRestockDialog(Map<String, dynamic> item) async {
    final current =
    ((item['available_quantity'] ?? 0) as num).toInt();

    final name =
    (item['cylinder_name'] ?? item['brand'] ?? '').toString();

    final type =
    (item['cylinder_type'] ?? 'DOMESTIC').toString();

    final price = double.tryParse(
      (item['price'] ?? 0).toString(),
    ) ??
        0.0;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return _RestockDialog(
          itemName: name,
          currentQuantity: current,
          primaryColor: primaryColor,
          onAdd: (amount) async {
            await updateStock(
              id: item['id'],
              name: name,
              type: type,
              quantity: current + amount,
              price: price,
              available: true,
            );
          },
        );
      },
    );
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
                '${item['cylinder_name'] ?? item['brand'] ?? 'this stock item'}?',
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

  // MAIN UI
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
                  GestureDetector(
                    onTap: goHome,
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
                  GestureDetector(
                    onTap: openProfile,
                    child: Builder(
                      builder: (context) {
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

                        return CircleAvatar(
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
                        );
                      },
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
                                  borderSide:
                                  const BorderSide(color: Colors.black),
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
                        ((item['available_quantity'] ?? 0) as num)
                            .toInt();

                        final name = (item['cylinder_name'] ??
                            item['brand'] ??
                            'Unnamed Cylinder')
                            .toString();

                        final type =
                        (item['cylinder_type'] ?? 'Unknown Type')
                            .toString();

                        final price = double.tryParse(
                          (item['price'] ?? 0).toString(),
                        ) ??
                            0.0;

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
                          type: type,
                          quantity: quantity,
                          price: price,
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DealerOrderPage(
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
    required String type,
    required int quantity,
    required double price,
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

          // PRICE DISPLAY - ONLY ONE RUPEE SYMBOL
          Text(
            'रु. ${price.toStringAsFixed(2)} per cylinder',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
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

// ADD STOCK DIALOG
class AddStockDialog extends StatefulWidget {
  final Color primaryColor;

  const AddStockDialog({
    super.key,
    required this.primaryColor,
  });

  @override
  State<AddStockDialog> createState() => _AddStockDialogState();
}

class _AddStockDialogState extends State<AddStockDialog> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  String cylinderType = 'DOMESTIC';
  bool isAvailable = true;

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    priceController.dispose();
    super.dispose();
  }

  void saveStock() {
    final name = nameController.text.trim();
    final quantity = int.tryParse(quantityController.text.trim());
    final price = double.tryParse(priceController.text.trim());

    if (name.isEmpty ||
        quantity == null ||
        quantity < 0 ||
        price == null ||
        price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid stock details and price.'),
        ),
      );
      return;
    }

    Navigator.pop(context, {
      'name': name,
      'type': cylinderType,
      'quantity': quantity,
      'price': price,
      'available': isAvailable,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Stock'),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.65,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Gas Brand / Cylinder Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                value: cylinderType,
                decoration: const InputDecoration(
                  labelText: 'Cylinder Type',
                  border: OutlineInputBorder(),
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
                    setState(() {
                      cylinderType = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 14),

              TextField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Available Quantity',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Price per Cylinder (NPR)',
                  prefixText: 'रु. ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Available for customers'),
                value: isAvailable,
                activeColor: widget.primaryColor,
                onChanged: (value) {
                  setState(() {
                    isAvailable = value;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.primaryColor,
            foregroundColor: Colors.white,
          ),
          onPressed: saveStock,
          child: const Text('Save Stock'),
        ),
      ],
    );
  }
}

// RESTOCK DIALOG
class _RestockDialog extends StatefulWidget {
  final String itemName;
  final int currentQuantity;
  final Color primaryColor;
  final Future<void> Function(int amount) onAdd;

  const _RestockDialog({
    required this.itemName,
    required this.currentQuantity,
    required this.primaryColor,
    required this.onAdd,
  });

  @override
  State<_RestockDialog> createState() => _RestockDialogState();
}

class _RestockDialogState extends State<_RestockDialog> {
  final TextEditingController quantityController =
  TextEditingController();

  bool isSubmitting = false;

  @override
  void dispose() {
    quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Restock Cylinder'),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.50,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cylinder: ${widget.itemName}'),
              const SizedBox(height: 8),
              Text('Current quantity: ${widget.currentQuantity}'),
              const SizedBox(height: 16),
              TextField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                enabled: !isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Quantity to add',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSubmitting
              ? null
              : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.primaryColor,
            foregroundColor: Colors.white,
          ),
          onPressed: isSubmitting
              ? null
              : () async {
            final amount = int.tryParse(
              quantityController.text.trim(),
            );

            if (amount == null || amount <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Enter a quantity greater than 0.',
                  ),
                ),
              );
              return;
            }

            setState(() {
              isSubmitting = true;
            });

            Navigator.of(context).pop();

            await widget.onAdd(amount);
          },
          child: isSubmitting
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Text('Add Quantity'),
        ),
      ],
    );
  }
}

// EDIT STOCK DIALOG
class EditStockDialog extends StatefulWidget {
  final Map<String, dynamic> item;
  final Color primaryColor;

  const EditStockDialog({
    super.key,
    required this.item,
    required this.primaryColor,
  });

  @override
  State<EditStockDialog> createState() => _EditStockDialogState();
}

class _EditStockDialogState extends State<EditStockDialog> {
  late TextEditingController nameController;
  late TextEditingController quantityController;
  late TextEditingController priceController;

  late String cylinderType;
  late bool isAvailable;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: (widget.item['cylinder_name'] ??
          widget.item['brand'] ??
          '')
          .toString(),
    );

    quantityController = TextEditingController(
      text: (widget.item['available_quantity'] ?? 0).toString(),
    );

    priceController = TextEditingController(
      text: (widget.item['price'] ?? 0).toString(),
    );

    cylinderType =
        (widget.item['cylinder_type'] ?? 'DOMESTIC').toString();

    if (cylinderType != 'DOMESTIC' &&
        cylinderType != 'COMMERCIAL') {
      cylinderType = 'DOMESTIC';
    }

    isAvailable = widget.item['is_available'] == true;
  }

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    priceController.dispose();
    super.dispose();
  }

  void saveChanges() {
    final name = nameController.text.trim();
    final quantity = int.tryParse(quantityController.text.trim());
    final price = double.tryParse(priceController.text.trim());

    if (name.isEmpty ||
        quantity == null ||
        quantity < 0 ||
        price == null ||
        price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid stock details and price.'),
        ),
      );
      return;
    }

    Navigator.pop(context, {
      'name': name,
      'type': cylinderType,
      'quantity': quantity,
      'price': price,
      'available': isAvailable,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Stock'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Gas Brand / Cylinder Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              value: cylinderType,
              decoration: const InputDecoration(
                labelText: 'Cylinder Type',
                border: OutlineInputBorder(),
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
                  setState(() {
                    cylinderType = value;
                  });
                }
              },
            ),
            const SizedBox(height: 14),

            TextField(
              controller: quantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Available Quantity',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Price per Cylinder (NPR)',
                prefixText: 'रु. ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available for customers'),
              value: isAvailable,
              activeColor: widget.primaryColor,
              onChanged: (value) {
                setState(() {
                  isAvailable = value;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.primaryColor,
            foregroundColor: Colors.white,
          ),
          onPressed: saveChanges,
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}
