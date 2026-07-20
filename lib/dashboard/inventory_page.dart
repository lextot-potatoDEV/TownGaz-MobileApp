import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'staff_theme.dart';

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: staffBrandColor, // Background color of the whole page
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('inventory')
                .orderBy('productName')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Something went wrong: ${snapshot.error}'),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No inventory items yet.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: staffBrandColorLight,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                  ),

                  const _TableHeader(),
                  const Divider(height: 1),

                  Expanded(
                    child: ListView.separated(
                      itemCount: docs.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final data = docs[index].data();

                        final productName =
                            (data['productName'] as String?) ?? 'Unnamed';
                        final size =
                            (data['size'] as String?) ?? '—';
                        final quantity =
                            (data['quantity'] as num?)?.toInt() ?? 0;
                        final unitPrice =
                            (data['unitPrice'] as num?)?.toDouble() ?? 0.0;
                        final minimumStock =
                            (data['minimumStock'] as num?)?.toInt() ?? 0;

                        return _TableRow(
                          productName: productName,
                          size: size,
                          quantity: quantity,
                          unitPrice: unitPrice,
                          minimumStock: minimumStock,
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _kNameFlex = 3;
const _kSizeFlex = 2;
const _kQtyFlex = 2;
const _kPriceFlex = 2;
const _kStatusFlex = 3;

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
    return Container(
      color: staffBrandColorLight,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: const [
          Expanded(flex: _kNameFlex, child: Text('Product', style: style)),
          Expanded(flex: _kSizeFlex, child: Text('Size', style: style)),
          Expanded(
            flex: _kQtyFlex,
            child: Text('Qty', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: _kPriceFlex,
            child: Text('Price', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: _kStatusFlex,
            child: Text('Status', style: style, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.productName,
    required this.size,
    required this.quantity,
    required this.unitPrice,
    required this.minimumStock,
  });

  final String productName;
  final String size;
  final int quantity;
  final double unitPrice;
  final int minimumStock;

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = quantity <= 0;
    final isLowStock = !isOutOfStock && quantity <= minimumStock;

    final statusLabel = isOutOfStock
        ? 'Out of Stock'
        : isLowStock
            ? 'Low Stock'
            : 'In Stock';
    final statusColor = isOutOfStock
        ? Colors.red
        : isLowStock
            ? Colors.orange
            : Colors.green;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: _kNameFlex,
            child: Text(
              productName,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
          Expanded(
            flex: _kSizeFlex,
            child: Text(
              size,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: _kQtyFlex,
            child: Text(
              quantity.toString(),
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: _kPriceFlex,
            child: Text(
              '\u20b1${unitPrice.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: _kStatusFlex,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: statusColor.shade800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}