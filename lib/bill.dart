import 'package:flutter/material.dart';
import 'package:my_app/services/bill_service.dart';
import 'package:my_app/services/product_service.dart';
import 'package:my_app/components/product_dropdown.dart';

class BillPage extends StatefulWidget {
  const BillPage({super.key});

  @override
  State<BillPage> createState() => _BillPageState();
}

class _BillPageState extends State<BillPage> {
  List _bills = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadBills();
  }

  Future<void> _loadBills() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await BillService.getBills();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result.success) {
        _bills = result.bills ?? [];
      } else {
        _errorMessage = result.message;
      }
    });
  }

  Future<void> _confirmDelete(Map bill) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Bill"),
        content: Text("Delete bill #${bill['bill_no']}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await BillService.deleteBill(bill['id']);
    if (!mounted) return;

    if (result.success) {
      _loadBills();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Bill deleted")));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? "Failed to delete")),
      );
    }
  }

  void _openBillForm({Map? existing}) async {
    final saved = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BillFormPage(existing: existing)),
    );
    if (saved == true) _loadBills();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(onRefresh: _loadBills, child: _buildBody()),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openBillForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Center(child: Text(_errorMessage!, textAlign: TextAlign.center)),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _loadBills,
              child: const Text("Retry"),
            ),
          ),
        ],
      );
    }

    if (_bills.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 150),
          Center(child: Text("No bills yet")),
        ],
      );
    }

    return ListView.builder(
      itemCount: _bills.length,
      itemBuilder: (context, index) {
        final b = _bills[index];
        return Dismissible(
          key: ValueKey(b['id']),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          confirmDismiss: (_) async {
            await _confirmDelete(b);
            return false;
          },
          child: ListTile(
            title: Text("#${b['bill_no']} — ${b['customer_name']}"),
            subtitle: Text(b['date']?.toString() ?? ""),
            trailing: Text("₹${b['total']}"),
            onTap: () => _openBillForm(existing: b),
          ),
        );
      },
    );
  }
}

// ---------------- Bill Add/Edit Form ----------------

class BillFormPage extends StatefulWidget {
  final Map? existing;
  const BillFormPage({super.key, this.existing});

  @override
  State<BillFormPage> createState() => _BillFormPageState();
}

class _BillFormPageState extends State<BillFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _dateController;
  late TextEditingController _billNoController;
  late TextEditingController _customerController;
  late TextEditingController _contactController;
  late TextEditingController _notesController;

  List _availableProducts = [];
  List<Map<String, dynamic>> _lineItems =
      []; // each: {product_id, name, unit, size, price, qty, total}
  bool _isSaving = false;
  bool _isLoadingProducts = true;
  String? _errorMessage;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _dateController = TextEditingController(
      text:
          e?['date']?.toString() ??
          DateTime.now().toIso8601String().split('T').first,
    );
    _billNoController = TextEditingController(
      text: e?['bill_no']?.toString() ?? '',
    );
    _customerController = TextEditingController(
      text: e?['customer_name']?.toString() ?? '',
    );
    _contactController = TextEditingController(
      text: e?['contact_number']?.toString() ?? '',
    );
    _notesController = TextEditingController(
      text: e?['notes']?.toString() ?? '',
    );

    if (e != null && e['bill_products'] != null) {
      _lineItems = List<Map<String, dynamic>>.from(
        (e['bill_products'] as List).map(
          (bp) => {
            'product_id': bp['product_id'],
            'name': bp['product']?['name'] ?? '',
            'unit': bp['unit'],
            'size': bp['size'],
            'price': bp['price'].toString(),
            'total': bp['total'].toString(),
          },
        ),
      );
    }

    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final result = await ProductService.getProducts();
    if (!mounted) return;
    setState(() {
      _isLoadingProducts = false;
      _availableProducts = result.products ?? [];
    });
  }

  void _addLineItem() {
    if (_availableProducts.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        Map? selectedProduct = _availableProducts.first;
        final unitController = TextEditingController();
        final sizeController = TextEditingController();
        final priceController = TextEditingController(
          text: selectedProduct?['price']?.toString() ?? '',
        );

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Add Item",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ProductDropdown(
                    value: selectedProduct,
                    onChanged: (v) {
                      setSheetState(() {
                        selectedProduct = v;
                        if (v != null) {
                          priceController.text = v['price']?.toString() ?? '';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: unitController,
                    decoration: const InputDecoration(
                      labelText: "Unit (e.g. pcs, kg)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sizeController,
                    decoration: const InputDecoration(
                      labelText: "Size / Qty",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: "Price",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final price =
                            double.tryParse(priceController.text) ?? 0;
                        if (selectedProduct == null || price <= 0) return;

                        setState(() {
                          _lineItems.add({
                            'product_id': selectedProduct!['id'],
                            'name': selectedProduct!['name'],
                            'unit': unitController.text,
                            'size': sizeController.text,
                            'price': price.toString(),
                            'total': price.toString(), // adjust if size represents quantity to multiply
                          });
                        });

                        Navigator.pop(context);
                      },
                      child: const Text("Add"),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  double get _grandTotal => _lineItems.fold(
    0.0,
    (sum, item) => sum + (double.tryParse(item['total'].toString()) ?? 0),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_lineItems.isEmpty) {
      setState(() => _errorMessage = "Add at least one product");
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final result = await BillService.saveBill(
      id: isEditing ? widget.existing!['id'] : null,
      date: _dateController.text,
      billNo: _billNoController.text,
      customerName: _customerController.text,
      contactNumber: _contactController.text,
      notes: _notesController.text,
      products: _lineItems
          .map(
            (item) => {
              'product_id': item['product_id'],
              'unit': item['unit'],
              'size': item['size'],
              'price': double.tryParse(item['price'].toString()) ?? 0,
              'total': double.tryParse(item['total'].toString()) ?? 0,
            },
          )
          .toList(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result.success) {
      Navigator.pop(context, true);
    } else {
      setState(() => _errorMessage = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? "Edit Bill" : "New Bill")),
      body: _isLoadingProducts
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage != null) ...[
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _billNoController,
                      decoration: const InputDecoration(
                        labelText: "Bill No.",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? "Required" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dateController,
                      decoration: const InputDecoration(
                        labelText: "Date (YYYY-MM-DD)",
                        border: OutlineInputBorder(),
                      ),
                      readOnly: true,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          _dateController.text = picked
                              .toIso8601String()
                              .split('T')
                              .first;
                        }
                      },
                      validator: (v) =>
                          (v == null || v.isEmpty) ? "Required" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customerController,
                      decoration: const InputDecoration(
                        labelText: "Customer Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? "Required" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: "Contact Number",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: "Notes",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Text(
                          "Items",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _addLineItem,
                          icon: const Icon(Icons.add),
                          label: const Text("Add Item"),
                        ),
                      ],
                    ),
                    if (_lineItems.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text("No items added yet"),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _lineItems.length,
                        itemBuilder: (context, index) {
                          final item = _lineItems[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item['name']),
                            subtitle: Text(
                              "${item['unit'] ?? ''} ${item['size'] ?? ''}"
                                  .trim(),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("₹${item['total']}"),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => setState(
                                    () => _lineItems.removeAt(index),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Total",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          "₹${_grandTotal.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(14),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isEditing ? "Update Bill" : "Save Bill"),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
