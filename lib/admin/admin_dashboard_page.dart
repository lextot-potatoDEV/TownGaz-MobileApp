import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../login_page.dart';
import '../dashboard/inventory_page.dart';
import '../dashboard/sales_page.dart';
import '../dashboard/drawer_tile.dart';
import '../dashboard/staff_theme.dart';
import '../dashboard/dashboard_tile.dart';

enum _AdminDrawerItem { dashboard, inventory, sales }

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  _AdminDrawerItem _selected = _AdminDrawerItem.dashboard;

  String get _title {
    switch (_selected) {
      case _AdminDrawerItem.dashboard:
        return 'Admin Dashboard';
      case _AdminDrawerItem.inventory:
        return 'Inventory';
      case _AdminDrawerItem.sales:
        return 'Sales';
    }
  }

  Widget get _body {
    switch (_selected) {
      case _AdminDrawerItem.dashboard:
        return _AdminHomeContent(
          onViewInventory: () =>
              setState(() => _selected = _AdminDrawerItem.inventory),
          onViewSales: () =>
              setState(() => _selected = _AdminDrawerItem.sales),
        );
      case _AdminDrawerItem.inventory:
        return const InventoryPage();
      case _AdminDrawerItem.sales:
        return const SalesPage();
    }
  }

  void _select(_AdminDrawerItem item) {
    setState(() => _selected = item);
    Navigator.of(context).pop(); // close the drawer
  }

  Future<void> _confirmLogout() async {
    Navigator.of(context).pop(); // close the drawer first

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

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: staffBrandColor,
        foregroundColor: Colors.white,
        title: Text(_title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Image(
                  image: AssetImage('assets/images/logoLandscape.png'),
                  height: 40,
                  width: 70,
                ),
              ],
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              const DrawerHeader(
                child: Row(
                  children: [
                    Image(
                      image: AssetImage('assets/images/invLogoLandscape.png'),
                      height: 150,
                      width: 180,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    DrawerTile(
                      icon: Icons.dashboard_outlined,
                      label: 'Admin Dashboard',
                      selected: _selected == _AdminDrawerItem.dashboard,
                      onTap: () => _select(_AdminDrawerItem.dashboard),
                    ),
                    DrawerTile(
                      icon: Icons.inventory_2_outlined,
                      label: 'Inventory',
                      selected: _selected == _AdminDrawerItem.inventory,
                      onTap: () => _select(_AdminDrawerItem.inventory),
                    ),
                    DrawerTile(
                      icon: Icons.point_of_sale_outlined,
                      label: 'Sales',
                      selected: _selected == _AdminDrawerItem.sales,
                      onTap: () => _select(_AdminDrawerItem.sales),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.white),
                title: const Text(
                  'Logout',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: _confirmLogout,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      body: _body,
    );
  }
}

class _AdminHomeContent extends StatelessWidget {
  const _AdminHomeContent({
    required this.onViewInventory,
    required this.onViewSales,
  });

  final VoidCallback onViewInventory;
  final VoidCallback onViewSales;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: staffBrandColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Text(
              'Welcome',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color.fromARGB(255, 0, 101, 91),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color:Color.fromARGB(255, 0, 101, 91),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color:Color.fromARGB(255, 0, 101, 91)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: const _PendingApprovalsList(),

                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: DashboardTile(
                          icon: Icons.inventory_2_outlined,
                          label: 'Inventory',
                          onTap: onViewInventory,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DashboardTile(
                          icon: Icons.point_of_sale_outlined,
                          label: 'Sales',
                          onTap: onViewSales,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingApprovalsList extends StatelessWidget {
  const _PendingApprovalsList();

  Future<void> _confirmAndApprove(BuildContext context, String uid, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Account'),
        content: Text('Are you sure you want to approve "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.green),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'status': 'approved',
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account approved!')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to approve: $e')),
      );
    }
  }

  Future<void> _confirmAndReject(
      BuildContext context, String uid, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Account'),
        content: Text(
          'Are you sure you want to reject and delete "$name"\'s account request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account rejected and removed.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reject: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('status', isEqualTo: 'pending')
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
              'No pending accounts.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();

            final fullName = (data['fullName'] as String?) ?? 'Unnamed';
            final email = (data['email'] as String?) ?? '—';
            final age = (data['age'] as num?)?.toString() ?? '—';
            final address = (data['address'] as String?) ?? '—';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Email: $email'),
                    Text('Age: $age'),
                    Text('Address: $address'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              _confirmAndReject(context, doc.id, fullName),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () =>
                              _confirmAndApprove(context, doc.id, fullName),
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}