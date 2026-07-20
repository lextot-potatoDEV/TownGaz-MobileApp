import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'staff_theme.dart';

const String _productName = 'LPG Cylinder';

/// Selectable cylinder sizes shown in the dropdown.
const List<String> _sizeOptions = ['2.7kg', '11kg', '22kg', '50kg'];

/// Selectable minimum-stock thresholds shown in the dropdown.
const List<int> _minimumStockOptions = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50];

class AddStockPage extends StatefulWidget {
  const AddStockPage({super.key});

  @override
  State<AddStockPage> createState() => _AddStockPageState();
}

class _AddStockPageState extends State<AddStockPage> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  String? _selectedSize;
  int? _selectedMinimumStock;
  bool _isSaving = false;

  @override
  void dispose() {
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  void _clearFields() {
    _priceController.clear();
    _stockController.clear();
    setState(() {
      _selectedSize = null;
      _selectedMinimumStock = null;
    });
  }

  /// Generates the next sequential, zero-padded document ID (001, 002, ...)
  /// for a brand-new inventory row, using a counter document so IDs stay
  /// unique and gap-free even if multiple staff save at the same time.
  Future<String> _getNextInventoryId() async {
    final counterRef =
        FirebaseFirestore.instance.collection('counters').doc('inventory');

    final nextId = await FirebaseFirestore.instance.runTransaction((tx) async {
      final snapshot = await tx.get(counterRef);
      final current = (snapshot.data()?['lastId'] as num?)?.toInt() ?? 0;
      final next = current + 1;
      tx.set(counterRef, {'lastId': next});
      return next;
    });

    return nextId.toString().padLeft(3, '0');
  }

  Future<void> _saveStock() async {
    if (_selectedSize == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a size')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_selectedMinimumStock == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a minimum stock level')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final size = _selectedSize!;
      final price = double.parse(_priceController.text.trim());
      final stockToAdd = int.parse(_stockController.text.trim());
      final minimumStock = _selectedMinimumStock!;

      final inventoryRef = FirebaseFirestore.instance.collection('inventory');

      // Look for an existing row with the same product AND size.
      final existing = await inventoryRef
          .where('productName', isEqualTo: _productName)
          .where('size', isEqualTo: size)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        await existing.docs.first.reference.update({
          'quantity': FieldValue.increment(stockToAdd),
          'unitPrice': price,
          'minimumStock': minimumStock,
        });
      } else {
        final newId = await _getNextInventoryId();
        await inventoryRef.doc(newId).set({
          'productName': _productName,
          'size': size,
          'quantity': stockToAdd,
          'unitPrice': price,
          'minimumStock': minimumStock,
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock added successfully!')),
      );

      _clearFields();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add stock: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Stock')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product — fixed to LPG Cylinder, no selection needed.
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Product',
                    prefixIcon: Icon(Icons.propane_tank_outlined),
                  ),
                  child: const Text(_productName),
                ),
                const SizedBox(height: 16),

                // Size dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedSize,
                  decoration: const InputDecoration(
                    labelText: 'Size',
                    prefixIcon: Icon(Icons.straighten_outlined),
                  ),
                  hint: const Text('Select size'),
                  items: _sizeOptions
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedSize = value);
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a size';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Price
                TextFormField(
                  controller: _priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Price',
                    hintText: 'e.g. 850',
                    prefixIcon: Icon(Icons.attach_money_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the price';
                    }
                    final price = double.tryParse(value.trim());
                    if (price == null || price < 0) {
                      return 'Please enter a valid price';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Stock / quantity
                TextFormField(
                  controller: _stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stock',
                    hintText: 'e.g. 50',
                    prefixIcon: Icon(Icons.numbers_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the stock quantity';
                    }
                    final qty = int.tryParse(value.trim());
                    if (qty == null || qty < 0) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Minimum stock dropdown
                DropdownButtonFormField<int>(
                  initialValue: _selectedMinimumStock,
                  decoration: const InputDecoration(
                    labelText: 'Minimum Stock',
                    prefixIcon: Icon(Icons.warning_amber_outlined),
                  ),
                  hint: const Text('Select minimum stock'),
                  items: _minimumStockOptions
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedMinimumStock = value);
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a minimum stock level';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveStock,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: staffBrandColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text('Save', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}