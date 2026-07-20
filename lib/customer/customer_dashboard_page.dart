import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carousel_slider/carousel_slider.dart' as cs;
import 'package:towngaz_flutter/dashboard/staff_theme.dart';
import '../login_page.dart';
import 'order_page.dart';

/// Public browse page for customers
class CustomerDashboardPage extends StatelessWidget {
  const CustomerDashboardPage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: staffBrandColor,
          foregroundColor: Colors.white,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Image(
                image: AssetImage('assets/images/invLogoLandscape.png'),
                height: 90,
                width: 110,
              ),
            ],
          ),

          actions: [
            IconButton(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(child: Text("Products", style: TextStyle(color: Colors.white))),
              Tab(child: Text("Safety Tips", style: TextStyle(color: Colors.white))),
              Tab(child: Text("FAQ", style: TextStyle(color: Colors.white))),
              
            ],
          ),
        ),
        
        body: const TabBarView(
          children: [
            _ProductsTab(),
            _SafetyTab(),
            _FaqTab(),
          ],
        ),
      ),
    );
  }
}


/// "Product" tab — live inventory browsing and available Promos
class _ProductsTab extends StatelessWidget {
  const _ProductsTab();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 👇 Auto-sliding promo banners
        cs.CarouselSlider(
          options: cs.CarouselOptions(
            height: 240,
            autoPlay: true,                // auto move enabled
            autoPlayInterval: const Duration(seconds: 3),
            enlargeCenterPage: true,
            viewportFraction: 1.0,         // full width
          ),
          items: [
            'assets/images/promo1.png',
            'assets/images/promo2.png',
            'assets/images/promo3.png',
            
          ].map((path) {
            return Builder(
              builder: (context) {
                return Image.asset(
                  path,
                  fit: BoxFit.cover,
                  width: double.infinity,
                );
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        const Divider(),

        //  Product list below banners
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('inventory')
                .orderBy('size')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Something went wrong: ${snapshot.error}'),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No products available yet.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data();

                  final productName =
                      (data['productName'] as String?) ?? 'LPG Cylinder';
                  final size = (data['size'] as String?) ?? '—';
                  final quantity = (data['quantity'] as num?)?.toInt() ?? 0;
                  final unitPrice =
                      (data['unitPrice'] as num?)?.toDouble() ?? 0.0;
                  final inStock = quantity > 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/images/LPGimage.png',
                            height: 50,
                            width: 50,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$productName - $size',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\u20b1${unitPrice.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  inStock ? 'In Stock' : 'Out of Stock',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: inStock ? Colors.green : Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: inStock
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            OrderPage(initialSize: size),
                                      ),
                                    );
                                  }
                                : null,
                            child: const Text('Buy'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "Safety Tips" some tips for customer safety
class _SafetyTab extends StatelessWidget {
  const _SafetyTab();

  static const List<String> _steps = [
    'Siguraduhing na nasa well ventilated area ang ating mga LPG Cylinder.',
    'Dapat may tamang distansya sa apoy pag nagluluto.',
    'Gumamit ng tamang hose at regulator para sa ating LPG.',
    'Siguraduhin na ito ay may tamang markings tulad ng PS at ICC para makasiguro sa kalidad',
    'Laging bantayan at wag iiwan ang ating niluluto',
    'Laging siguraduhin na nakasara ang burner at ang regulator pagkatapos mag-luto',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _steps.length,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color.fromARGB(255, 0, 101, 91),
              foregroundColor: Colors.white,
              child: Text('${index + 1}'),
            ),
            title: Text(_steps[index]),
          ),
        );
      },
    );
  }
}

/// "FAQ" tab — static list of frequently asked questions.
class _FaqTab extends StatelessWidget {
  const _FaqTab();

  static const List<(String, String)> _faqs = [
    (
      'What payment methods are accepted?',
      'We accept Cash on Delivery, GCash, and Bank Transfer.',
    ),
    (
      'How long does delivery take?',
      'Orders are typically delivered the same day once confirmed by our staff.',
    ),
    (
      'Can I cancel my order after placing it?',
      'Please contact our staff directly. Orders that have not been confirmed yet can still be cancelled.',
    ),
    (
      'What LPG cylinder sizes are available?',
      'We currently carry 2.7kg, 11kg, 22kg, and 50kg cylinders.',
    ),
    (
      'Do I need an account to order?',
      'Yes. Register as a Customer to get an account — customer accounts are approved automatically, so you can start ordering right away.',
    ),
  ];

  

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _faqs.length,
      itemBuilder: (context, index) {
        final (question, answer) = _faqs[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            title: Text(
              question,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(answer)],
          ),
        );
      },
    );
  }
}

