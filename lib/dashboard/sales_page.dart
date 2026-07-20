import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'staff_theme.dart';

class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: staffBrandColor,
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
                .collection('sales')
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
                    'No sales recorded yet.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                );
              }

              final Map<String, _SalesSummary> summaries = {};

              for (final doc in docs) {
                final data = doc.data();

                final productName =
                    (data['productName'] as String?) ?? 'Unnamed';
                final size = (data['size'] as String?) ?? '—';
                final quantitySold =
                    (data['quantitySold'] as num?)?.toInt() ?? 0;
                final totalSale =
                    (data['totalSale'] as num?)?.toDouble() ?? 0.0;

                final key = '$productName|$size';
                final existing = summaries[key];

                if (existing != null) {
                  summaries[key] = existing.copyWith(
                    quantitySold: existing.quantitySold + quantitySold,
                    totalSale: existing.totalSale + totalSale,
                  );
                } else {
                  summaries[key] = _SalesSummary(
                    productName: productName,
                    size: size,
                    quantitySold: quantitySold,
                    totalSale: totalSale,
                  );
                }
              }

              final rows = summaries.values.toList()
                ..sort((a, b) => a.productName.compareTo(b.productName));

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
                      itemCount: rows.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) =>
                          _TableRow(summary: rows[index]),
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

class _SalesSummary {
  const _SalesSummary({
    required this.productName,
    required this.size,
    required this.quantitySold,
    required this.totalSale,
  });

  final String productName;
  final String size;
  final int quantitySold;
  final double totalSale;

  _SalesSummary copyWith({int? quantitySold, double? totalSale}) {
    return _SalesSummary(
      productName: productName,
      size: size,
      quantitySold: quantitySold ?? this.quantitySold,
      totalSale: totalSale ?? this.totalSale,
    );
  }
}

const _kNameFlex = 3;
const _kSizeFlex = 2;
const _kQtyFlex = 2;
const _kTotalFlex = 3;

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
            child: Text('Qty Sold', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: _kTotalFlex,
            child:
                Text('Total Sale', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.summary});

  final _SalesSummary summary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: _kNameFlex,
            child: Text(
              summary.productName,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
          Expanded(
            flex: _kSizeFlex,
            child: Text(
              summary.size,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: _kQtyFlex,
            child: Text(
              summary.quantitySold.toString(),
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: _kTotalFlex,
            child: Text(
              '\u20b1${summary.totalSale.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}