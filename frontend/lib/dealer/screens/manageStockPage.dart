import 'package:flutter/material.dart';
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
  int selectedIndex = 1; // Manage Stock tab active

  final Color primaryColor = const Color(0xFFAD3636);
  final Color darkColor = const Color(0xFF480708);
  final Color backgroundColor = const Color(0xFFF5F0F0);

  // Sample stock data - replace with your actual data source
  final List<Map<String, dynamic>> stockItems = [
    {
      'name': '12.5kg Cylinder',
      'type': 'Domestic LPG',
      'quantity': 140,
      'capacity': 200,
      'status': 'Available',
      'unit': 'pcs',
    },
    {
      'name': '5kg Cylinder',
      'type': 'Domestic LPG',
      'quantity': 85,
      'capacity': 100,
      'status': 'Available',
      'unit': 'pcs',
    },
    {
      'name': '19kg Cylinder',
      'type': 'Commercial LPG',
      'quantity': 45,
      'capacity': 60,
      'status': 'Low Stock',
      'unit': 'pcs',
    },
    {
      'name': '47.5kg Cylinder',
      'type': 'Commercial LPG',
      'quantity': 12,
      'capacity': 30,
      'status': 'Low Stock',
      'unit': 'pcs',
    },
    {
      'name': 'Empty Cylinders',
      'type': 'Returned',
      'quantity': 38,
      'capacity': 50,
      'status': 'Available',
      'unit': 'pcs',
    },
  ];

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
                horizontal: 25,
                vertical: 20,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF7F7),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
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

                      const SizedBox(width: 12),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Greetings, ${widget.profileData['username'] ?? 'Dealer'}!',
                            style: const TextStyle(
                              fontSize: 16,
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

                              Text(
                                widget.profileData['location'] ??
                                    'Location unavailable',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF480708),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFAD3636),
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

            // DASHBOARD BODY
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(25, 20, 25, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // SEARCH BAR
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: TextField(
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

                        Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.black,
                            ),
                          ),
                          child: const Icon(
                            Icons.tune,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // STOCK STATISTICS
                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            title: 'Total Stock',
                            value: '280',
                            subtitle: 'pcs available',
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _statCard(
                            title: 'Low Stock',
                            value: '2',
                            subtitle: 'needs restock',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            title: 'Capacity',
                            value: '390',
                            subtitle: 'pcs total',
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _statCard(
                            title: 'Utilization',
                            value: '72%',
                            subtitle: 'of capacity',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ADD STOCK ACTION
                    _actionButton(
                      icon: Icons.add_circle_outline,
                      title: 'Add New Stock',
                      outline: true,
                    ),

                    const SizedBox(height: 20),

                    // STOCK LIST SECTION HEADER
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

                        Text(
                          'See All',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // STOCK LIST
                    ...List.generate(
                      stockItems.length,
                          (index) => _stockItemCard(
                        name: stockItems[index]['name'],
                        type: stockItems[index]['type'],
                        quantity: stockItems[index]['quantity'],
                        capacity: stockItems[index]['capacity'],
                        status: stockItems[index]['status'],
                        unit: stockItems[index]['unit'],
                      ),
                    ),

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
            if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => dealerProfile(
                    profileData: widget.profileData,
                  ),
                ),
              );
            } else {
              setState(() {
                selectedIndex = index;
              });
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
        border: Border.all(
          color: Colors.grey.shade300,
        ),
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

  // ACTION BUTTON
  Widget _actionButton({
    required IconData icon,
    required String title,
    bool outline = false,
  }) {
    return Container(
      height: 45,
      decoration: BoxDecoration(
        color: outline ? Colors.white : primaryColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: outline ? primaryColor : Colors.black,
          width: outline ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: outline ? primaryColor : Colors.white,
            size: 17,
          ),

          const SizedBox(width: 8),

          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: outline ? primaryColor : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // STOCK ITEM CARD
  Widget _stockItemCard({
    required String name,
    required String type,
    required int quantity,
    required int capacity,
    required String status,
    required String unit,
  }) {
    final double progress = quantity / capacity;
    final bool isLow = status == 'Low Stock';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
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
                  color: isLow ? Colors.orange.shade50 : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isLow ? Colors.orange : Colors.grey.shade300,
                  ),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    color: isLow ? Colors.orange.shade800 : Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Quantity row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$quantity / $capacity $unit',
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

          // Progress bar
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

          // Action buttons
          Row(
            children: [
              Expanded(
                child: _stockActionButton(
                  icon: Icons.edit,
                  label: 'Edit',
                  onTap: () {
                    // Handle edit
                  },
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: _stockActionButton(
                  icon: Icons.add,
                  label: 'Restock',
                  primary: true,
                  onTap: () {
                    // Handle restock
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // STOCK ACTION BUTTON (small, inside card)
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

            const SizedBox(width: 6),

            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: primary ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}