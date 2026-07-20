import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Shows pending customer orders and lets staff confirm them
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  String _buildSaleDocId(String productName, String size, String dateStr) {
    String slug(String input) => input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'(^-+)|(-+$)'), '');
    return '${slug(productName)}_${slug(size)}_$dateStr';
  }

  Future<void> _confirmOrder(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> orderDoc,
  ) async {
    final data = orderDoc.data()!;
    final productName = (data['productName'] as String?) ?? 'LPG Cylinder';
    final size = (data['size'] as String?) ?? '';
    final quantity = (data['quantity'] as num?)?.toInt() ?? 0;
    final unitPrice = (data['unitPrice'] as num?)?.toDouble() ?? 0.0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Order'),
        content: Text(
          'Confirm this order for $quantity x $productName ($size)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.green),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      final inventoryQuery = await FirebaseFirestore.instance
          .collection('inventory')
          .where('productName', isEqualTo: productName)
          .where('size', isEqualTo: size)
          .limit(1)
          .get();

      if (inventoryQuery.docs.isEmpty) {
        throw Exception('Matching inventory item not found.');
      }

      final inventoryRef = inventoryQuery.docs.first.reference;

      final now = DateTime.now();
      final dateStr = '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final saleAmount = quantity * unitPrice;
      final saleDocId = _buildSaleDocId(productName, size, dateStr);
      final saleRef =
          FirebaseFirestore.instance.collection('sales').doc(saleDocId);
      final orderRef = orderDoc.reference;

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final inventorySnap = await tx.get(inventoryRef);
        final currentQuantity =
            (inventorySnap.data()?['quantity'] as num?)?.toInt() ?? 0;

        if (currentQuantity < quantity) {
          throw Exception(
            'Not enough stock. Only $currentQuantity left for $productName ($size).',
          );
        }

        final existingSale = await tx.get(saleRef);
        if (existingSale.exists) {
          tx.update(saleRef, {
            'quantitySold': FieldValue.increment(quantity),
            'totalSale': FieldValue.increment(saleAmount),
          });
        } else {
          tx.set(saleRef, {
            'productName': productName,
            'size': size,
            'quantitySold': quantity,
            'unitPrice': unitPrice,
            'totalSale': saleAmount,
            'date': dateStr,
            'recordedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.update(inventoryRef, {'quantity': FieldValue.increment(-quantity)});
        tx.update(orderRef, {
          'status': 'confirmed',
          'confirmedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order confirmed!')),
      );
    } catch (e) {
      if (!context.mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to confirm order: $message')),
      );
    }
  }

  Future<void> _cancelOrder(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> orderDoc,
  ) async {
    final data = orderDoc.data()!;
    final customerName = (data['customerName'] as String?) ?? 'this customer';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Order'),
        content: Text(
          'Are you sure you want to cancel and delete the order from "$customerName"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Back'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      await orderDoc.reference.delete();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order cancelled and removed.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to cancel order: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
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
              'No pending orders.',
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

            final customerName =
                (data['customerName'] as String?) ?? 'Unknown';
            final address = (data['address'] as String?) ?? '—';
            final productName =
                (data['productName'] as String?) ?? 'LPG Cylinder';
            final size = (data['size'] as String?) ?? '—';
            final quantity = (data['quantity'] as num?)?.toString() ?? '0';
            final modeOfPayment =
                (data['modeOfPayment'] as String?) ?? '—';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Address: $address'),
                    Text('Product: $productName ($size)'),
                    Text('Quantity: $quantity'),
                    Text('Mode of Payment: $modeOfPayment'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _cancelOrder(context, doc),
                          icon: const Icon(Icons.close),
                          label: const Text('Cancel'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _confirmOrder(context, doc),
                          icon: const Icon(Icons.check),
                          label: const Text('Confirm'),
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