import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../login_page.dart';
import 'add_stock_page.dart';
import 'inventory_page.dart';
import 'sales_page.dart';
import 'orders_page.dart';
import 'drawer_tile.dart';
import 'staff_theme.dart';
import 'dashboard_tile.dart';
import 'low_stock_banner.dart';

enum _DrawerItem { dashboard, inventory, sales, orders }

class StaffDashboardPage extends StatefulWidget {
  const StaffDashboardPage({super.key});

  @override
  State<StaffDashboardPage> createState() => _StaffDashboardPageState();
}

class _StaffDashboardPageState extends State<StaffDashboardPage> {
  _DrawerItem _selected = _DrawerItem.dashboard;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inventorySub;

  final Set<String> _lowStockNotified = {};

  @override
  void initState() {
    super.initState();
    _inventorySub = FirebaseFirestore.instance
        .collection('inventory')
        .snapshots()
        .listen(_checkLowStock);
  }

  void _checkLowStock(QuerySnapshot<Map<String, dynamic>> snapshot) {
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final quantity = (data['quantity'] as num?)?.toInt() ?? 0;
      final minimumStock = (data['minimumStock'] as num?)?.toInt() ?? 0;
      final isLow = quantity <= minimumStock;

      if (isLow && !_lowStockNotified.contains(doc.id)) {
        _lowStockNotified.add(doc.id);
        final productName = (data['productName'] as String?) ?? 'Item';
        final size = (data['size'] as String?) ?? '';
        final isOut = quantity <= 0;

        if (!mounted) continue;
        showPhoneStyleNotification(
          context,
          title: isOut ? 'Out of stock' : 'Low stock',
          message: '$productName ($size) — $quantity left',
          icon: isOut ? Icons.error_outline : Icons.warning_amber_rounded,
          color: isOut ? Colors.red : Colors.orange,
        );
      } else if (!isLow) {
        _lowStockNotified.remove(doc.id); //notif for low stock
      }
    }
  }

  @override
  void dispose() {
    _inventorySub?.cancel();
    super.dispose();
  }

  String get _title {
    switch (_selected) {
      case _DrawerItem.dashboard:
        return 'Staff Dashboard';
      case _DrawerItem.inventory:
        return 'Inventory';
      case _DrawerItem.sales:
        return 'Sales';
      case _DrawerItem.orders:
        return 'Orders';
    }
  }

  Widget get _body {
    switch (_selected) {
      case _DrawerItem.dashboard:
        return DashboardHomePage(
          onManageOrders: () => setState(() => _selected = _DrawerItem.orders),
          onViewInventory: () =>
              setState(() => _selected = _DrawerItem.inventory),
          onViewSales: () => setState(() => _selected = _DrawerItem.sales),
        );
      case _DrawerItem.inventory:
        return const InventoryPage();
      case _DrawerItem.sales:
        return const SalesPage();
      case _DrawerItem.orders:
        return const OrdersPage();
    }
  }

  void _select(_DrawerItem item) {
    setState(() => _selected = item);
    Navigator.of(context).pop(); // close the drawer
  }

  Future<void> _logout() async {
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
              children: [
                Image.asset(
                  'assets/images/logoLandscape.png',
                  height: 80,
                  width: 100,
                ),
                const SizedBox(width: 8),
                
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
                    SizedBox(width: 12),
                    
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    DrawerTile(
                      icon: Icons.dashboard_outlined,
                      label: 'Staff Dashboard',
                      selected: _selected == _DrawerItem.dashboard,
                      onTap: () => _select(_DrawerItem.dashboard),
                    ),
                    DrawerTile(
                      icon: Icons.inventory_2_outlined,
                      label: 'Inventory',
                      selected: _selected == _DrawerItem.inventory,
                      onTap: () => _select(_DrawerItem.inventory),
                    ),
                    DrawerTile(
                      icon: Icons.point_of_sale_outlined,
                      label: 'Sales',
                      selected: _selected == _DrawerItem.sales,
                      onTap: () => _select(_DrawerItem.sales),
                    ),
                    DrawerTile(
                      icon: Icons.receipt_long_outlined,
                      label: 'Orders',
                      selected: _selected == _DrawerItem.orders,
                      onTap: () => _select(_DrawerItem.orders),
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
                onTap: _logout,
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

class DashboardHomePage extends StatelessWidget {
  const DashboardHomePage({
    super.key,
    required this.onManageOrders,
    required this.onViewInventory,
    required this.onViewSales,
  });

  final VoidCallback onManageOrders;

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
            padding: EdgeInsets.fromLTRB(20, 20, 20, 50),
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
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DashboardTile(
                          icon: Icons.add,
                          label: 'Add stock',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (context) => const AddStockPage()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DashboardTile(
                          icon: Icons.shopping_cart_outlined,
                          label: 'Manage Orders',
                          onTap: onManageOrders,
                        ),
                      ),
                    ],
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