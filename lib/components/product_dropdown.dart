import 'package:flutter/material.dart';
import 'package:my_app/services/product_service.dart';

class ProductDropdown extends StatefulWidget {
  final Map? value;
  final ValueChanged<Map?> onChanged;
  final String? labelText;
  final FormFieldValidator<Map?>? validator;

  const ProductDropdown({
    super.key,
    required this.onChanged,
    this.value,
    this.labelText = "Select Product",
    this.validator,
  });

  @override
  State<ProductDropdown> createState() => _ProductDropdownState();
}

class _ProductDropdownState extends State<ProductDropdown> {
  List _products = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ProductService.getProducts();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result.success) {
        _products = result.products ?? [];
      } else {
        _errorMessage = result.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 56,
        child: Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.green,
            ),
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "Error: $_errorMessage",
                style: const TextStyle(color: Colors.red),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.green),
              onPressed: _loadProducts,
            )
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      return DropdownButtonFormField<Map?>(
        decoration: InputDecoration(
          labelText: widget.labelText,
          border: const OutlineInputBorder(),
        ),
        disabledHint: const Text("No products available"),
        items: const [],
        onChanged: null,
      );
    }

    // Check if widget.value exists in the list to avoid duplicate values
    Map? selectedValue;
    if (widget.value != null) {
      try {
        selectedValue = _products.firstWhere(
          (p) => p['id']?.toString() == widget.value?['id']?.toString(),
        );
      } catch (_) {
        // Not found, leave as null
      }
    }

    return DropdownButtonFormField<Map?>(
      initialValue: selectedValue,
      decoration: InputDecoration(
        labelText: widget.labelText,
        border: const OutlineInputBorder(),
      ),
      items: _products.map<DropdownMenuItem<Map?>>((p) {
        final name = p['name']?.toString() ?? 'Product';
        final price = p['price']?.toString() ?? '0.00';
        return DropdownMenuItem<Map?>(
          value: p,
          child: Text("$name (₹$price)"),
        );
      }).toList(),
      onChanged: widget.onChanged,
      validator: widget.validator,
    );
  }
}
