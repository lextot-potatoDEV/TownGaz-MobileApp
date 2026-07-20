import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const String _productName = 'LPG Cylinder';
const List<String> _sizeOptions = ['2.7kg', '11kg', '22kg', '50kg'];
const List<String> _paymentOptions = [
  'Cash on Delivery',
  'GCash',
  'Bank Transfer',
];

class OrderPage extends StatefulWidget {
  const OrderPage({super.key, this.initialSize});

  final String? initialSize;

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _quantityController = TextEditingController();

  String? _selectedSize;
  String? _selectedPayment;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _selectedSize =
        _sizeOptions.contains(widget.initialSize) ? widget.initialSize : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSize == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a size')),
      );
      return;
    }

    if (_selectedPayment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a mode of payment')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final size = _selectedSize!;
      final quantity = int.parse(_quantityController.text.trim());

      // Look up the current price for this size so the order always
      // reflects the live price, not a stale one from the browse screen.
      final inventorySnapshot = await FirebaseFirestore.instance
          .collection('inventory')
          .where('productName', isEqualTo: _productName)
          .where('size', isEqualTo: size)
          .limit(1)
          .get();

      if (inventorySnapshot.docs.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('That size is currently unavailable.'),
          ),
        );
        setState(() => _isSaving = false);
        return;
      }

      final unitPrice =
          (inventorySnapshot.docs.first.data()['unitPrice'] as num?)
                  ?.toDouble() ??
              0.0;

      await FirebaseFirestore.instance.collection('orders').add({
        'customerName': _nameController.text.trim(),
        'address': _addressController.text.trim(),
        'productName': _productName,
        'size': size,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'modeOfPayment': _selectedPayment,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order placed! Staff will confirm it shortly.'),
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to place order: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Place Order')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Address
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    prefixIcon: Icon(Icons.home_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Product — fixed to LPG Cylinder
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
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (value) => setState(() => _selectedSize = value),
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a size';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Quantity
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity',
                    hintText: 'e.g. 1',
                    prefixIcon: Icon(Icons.numbers_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the quantity';
                    }
                    final qty = int.tryParse(value.trim());
                    if (qty == null || qty <= 0) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Mode of payment
                DropdownButtonFormField<String>(
                  initialValue: _selectedPayment,
                  decoration: const InputDecoration(
                    labelText: 'Mode of Payment',
                    prefixIcon: Icon(Icons.payment_outlined),
                  ),
                  hint: const Text('Select mode of payment'),
                  items: _paymentOptions
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _selectedPayment = value),
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a mode of payment';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _placeOrder,
                    style: ElevatedButton.styleFrom(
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
                        : const Text('Place Order',
                            style: TextStyle(fontSize: 16)),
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