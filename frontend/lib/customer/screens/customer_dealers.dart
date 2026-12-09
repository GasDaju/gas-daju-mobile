
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class CustomerDealers extends StatefulWidget {
  final VoidCallback? onBack;
  final Map<String, dynamic> profileData;

  const CustomerDealers({
    super.key,
    required this.profileData,
    this.onBack,
  });

  @override
  State<CustomerDealers> createState() => _CustomerDealersState();
}

class _CustomerDealersState extends State<CustomerDealers> {
  final TextEditingController _searchController =
  TextEditingController();

  final FlutterSecureStorage _secureStorage =
  const FlutterSecureStorage();

  final String baseUrl =
      'https://gas-daju-backend.onrender.com';

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);
  final Color headerColor = const Color(0xFFFFF7F7);

  List<Map<String, dynamic>> _dealers = [];

  bool _isLoading = true;
  String? _errorMessage;
  String _searchText = '';

  File? _headerLocalImage;
  String? _headerProfileImageUrl;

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
      final savedPath =
      await _secureStorage.read(key: _localImageKey);

      final savedUrl =
      await _secureStorage.read(key: _remoteImageKey);

      final profileDataUrl =
      _extractImageUrl(widget.profileData);

      if (!mounted) return;

      setState(() {
        if (savedPath != null &&
            savedPath.isNotEmpty &&
            File(savedPath).existsSync()) {
          _headerLocalImage = File(savedPath);
        } else {
          _headerLocalImage = null;
        }

        if (savedUrl != null && savedUrl.isNotEmpty) {
          _headerProfileImageUrl = savedUrl;
        } else if (profileDataUrl != null &&
            profileDataUrl.isNotEmpty) {
          _headerProfileImageUrl = profileDataUrl;
        } else {
          _headerProfileImageUrl = null;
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
    _fetchDealers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // BACK BUTTON

  void _goBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.pop(context);
    }
  }

  // FETCH DEALERS

  Future<void> _fetchDealers() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token =
      await _secureStorage.read(key: 'accessToken');

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/dealers/list/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        final List<dynamic> records = decoded is List
            ? decoded
            : (decoded is Map && decoded['results'] is List)
            ? decoded['results']
            : [];

        final dealers = records
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (!mounted) return;

        setState(() {
          _dealers = dealers;
          _isLoading = false;
        });
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        throw Exception(
          'You do not have permission to view dealers. '
              'Please check your account.',
        );
      } else {
        throw Exception(
          'Unable to load dealer information '
              '(${response.statusCode}).',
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

  // FILTER DEALERS

  List<Map<String, dynamic>> get _filteredDealers {
    return _dealers.where((dealer) {
      final shopName =
      (dealer['shop_name'] ?? '').toString().toLowerCase();

      final owner =
      (dealer['owner_name'] ?? '').toString().toLowerCase();

      final city =
      (dealer['city'] ?? '').toString().toLowerCase();

      final address =
      (dealer['address'] ?? '').toString().toLowerCase();

      return shopName.contains(_searchText) ||
          owner.contains(_searchText) ||
          city.contains(_searchText) ||
          address.contains(_searchText);
    }).toList();
  }

  // CUSTOMER-STYLE HEADER

  Widget _buildHeader() {
    final profile = widget.profileData;

    final username = (profile['full_name'] ??
        profile['username'] ??
        'Customer')
        .toString();

    final location =
    (profile['location'] ?? 'Location not available')
        .toString();

    ImageProvider? imageProvider;

    if (_headerLocalImage != null &&
        _headerLocalImage!.existsSync()) {
      imageProvider = FileImage(_headerLocalImage!);
    } else if (_headerProfileImageUrl != null &&
        _headerProfileImageUrl!.isNotEmpty) {
      String url = _headerProfileImageUrl!;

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
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: headerColor,
      ),
      child: Row(
        children: [
          // BACK BUTTON

          GestureDetector(
            onTap: _goBack,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: primaryColor,
                ),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: 17,
                color: darkColor,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // PROFILE AVATAR

          CircleAvatar(
            radius: 22,
            backgroundColor:
            primaryColor.withValues(alpha: 0.12),
            backgroundImage: imageProvider,
            onBackgroundImageError: imageProvider != null
                ? (exception, stackTrace) {
              debugPrint(
                'Header image error: $exception',
              );
            }
                : null,
            child: imageProvider == null
                ? Icon(
              Icons.person_outline,
              color: darkColor,
              size: 23,
            )
                : null,
          ),

          const SizedBox(width: 10),

          // USERNAME AND LOCATION

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $username!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: darkColor,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: primaryColor,
                    ),

                    const SizedBox(width: 3),

                    Expanded(
                      child: Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // CUSTOMER BADGE

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.black,
                width: 1.2,
              ),
            ),
            child: const Text(
              'Customer',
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

  // SEARCH BAR

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 50,
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchText = value.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search dealer name or location...',
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: primaryColor,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();

                    setState(() {
                      _searchText = '';
                    });
                  },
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
          onTap: _isLoading ? null : _fetchDealers,
          child: Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: Colors.black,
              ),
            ),
            child: Icon(
              Icons.refresh,
              color: primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  // DEALER CARD

  Widget _dealerCard(Map<String, dynamic> dealer) {
    final shopName =
        dealer['shop_name']?.toString() ?? 'Unnamed Dealer';

    final owner =
        dealer['owner_name']?.toString() ?? 'Not available';

    final phone = dealer['phone_number']?.toString() ??
        dealer['phone']?.toString() ??
        'Not available';

    final address =
        dealer['address']?.toString() ?? 'Not available';

    final city =
        dealer['city']?.toString() ?? 'Not available';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor:
                primaryColor.withValues(alpha: 0.10),
                child: Icon(
                  Icons.store_outlined,
                  color: primaryColor,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shopName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: darkColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Dealer #${dealer['id'] ?? '-'}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 25),

          _detailRow(
            Icons.person_outline,
            'Owner',
            owner,
          ),

          const SizedBox(height: 12),

          _detailRow(
            Icons.phone_outlined,
            'Phone',
            phone,
          ),

          const SizedBox(height: 12),

          _detailRow(
            Icons.location_on_outlined,
            'Address',
            address,
          ),

          const SizedBox(height: 12),

          _detailRow(
            Icons.location_city_outlined,
            'City',
            city,
          ),
        ],
      ),
    );
  }

  // DEALER DETAILS ROW

  Widget _detailRow(
      IconData icon,
      String title,
      String value,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: primaryColor,
        ),

        const SizedBox(width: 10),

        SizedBox(
          width: 60,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ),

        const SizedBox(width: 5),

        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: darkColor,
            ),
          ),
        ),
      ],
    );
  }

  // EMPTY STATE

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.store_outlined,
              size: 60,
              color: primaryColor,
            ),

            const SizedBox(height: 16),

            Text(
              _searchText.isEmpty
                  ? 'No Dealers Available'
                  : 'No Matching Dealers',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkColor,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              _searchText.isEmpty
                  ? 'Dealer information will appear here '
                  'when records are available.'
                  : 'Try searching with another name or location.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ERROR STATE

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red,
            ),

            const SizedBox(height: 12),

            const Text(
              'Unable to Load Dealers',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              _errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 15),

            ElevatedButton(
              onPressed: _fetchDealers,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    final dealers = _filteredDealers;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // CUSTOMER HEADER

            _buildHeader(),

            // PAGE CONTENT

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      25,
                      20,
                      25,
                      15,
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Find Dealers',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: darkColor,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          'Explore LPG dealers near you',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),

                        const SizedBox(height: 16),

                        _buildSearchBar(),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _isLoading
                        ? Center(
                      child: CircularProgressIndicator(
                        color: primaryColor,
                      ),
                    )
                        : _errorMessage != null
                        ? _errorState()
                        : RefreshIndicator(
                      color: primaryColor,
                      onRefresh: _fetchDealers,
                      child: dealers.isEmpty
                          ? ListView(
                        physics:
                        const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: 300,
                            child: _emptyState(),
                          ),
                        ],
                      )
                          : ListView(
                        physics:
                        const AlwaysScrollableScrollPhysics(),
                        padding:
                        const EdgeInsets.fromLTRB(
                          25,
                          5,
                          25,
                          20,
                        ),
                        children: [
                          Text(
                            'Dealers Found: ${dealers.length}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight:
                              FontWeight.bold,
                              color: darkColor,
                            ),
                          ),

                          const SizedBox(height: 14),

                          ...dealers.map(_dealerCard),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
