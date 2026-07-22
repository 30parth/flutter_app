import 'package:flutter/material.dart';
import 'package:my_app/services/product_service.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  List _products = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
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

  // Shared bottom sheet for both Add and Edit
  void _openProductForm({Map? existing}) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: existing?['name']?.toString() ?? '',
    );
    final priceController = TextEditingController(
      text: existing?['price']?.toString() ?? '',
    );
    final descController = TextEditingController(
      text: existing?['description']?.toString() ?? '',
    );
    final isEditing = existing != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        bool isSaving = false;
        String? errorMessage;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? "Edit Product" : "Add Product",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (errorMessage != null) ...[
                      Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Product Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? "Enter a name" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: "Price",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return "Enter a price";
                        }
                        if (double.tryParse(v) == null) {
                          return "Enter a valid number";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Description (optional)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;

                                setSheetState(() {
                                  isSaving = true;
                                  errorMessage = null;
                                });

                                final result = isEditing
                                    ? await ProductService.updateProduct(
                                        id: existing['id'],
                                        name: nameController.text,
                                        price: priceController.text,
                                        description: descController.text,
                                      )
                                    : await ProductService.addProduct(
                                        name: nameController.text,
                                        price: priceController.text,
                                        description: descController.text,
                                      );

                                if (!context.mounted) return;

                                if (result.success) {
                                  Navigator.pop(context);
                                  _loadProducts();
                                  ScaffoldMessenger.of(
                                    context,
                                  ).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEditing
                                            ? "Product updated"
                                            : "Product added",
                                      ),
                                    ),
                                  );
                                } else {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorMessage = result.message;
                                  });
                                }
                              },
                        child: isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(isEditing ? "Update" : "Save"),
                      ),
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

  Future<void> _confirmDelete(Map product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Product"),
        content: Text(
          "Are you sure you want to delete \"${product['name']}\"?",
        ),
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

    final result = await ProductService.deleteProduct(product['id']);

    if (!mounted) return;

    if (result.success) {
      setState(() {
        _products.removeWhere((item) => item['id'] == product['id']);
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Product deleted")));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? "Failed to delete")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(onRefresh: _loadProducts, child: _buildBody()),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openProductForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Icon(Icons.error_outline, color: Colors.red.shade300, size: 48),
          const SizedBox(height: 12),
          Center(child: Text(_errorMessage!, textAlign: TextAlign.center)),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _loadProducts,
              child: const Text("Retry"),
            ),
          ),
        ],
      );
    }

    if (_products.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 150),
          Center(child: Text("No products yet")),
        ],
      );
    }

    return ListView.builder(
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final p = _products[index];
        return Dismissible(
          key: ValueKey(p['id']),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          confirmDismiss: (_) async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text("Delete Product"),
                content: Text(
                  "Are you sure you want to delete \"${p['name']}\"?",
                ),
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

            if (confirm != true) return false;

            final result = await ProductService.deleteProduct(p['id']);

            if (!context.mounted) return false;

            if (result.success) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Product deleted")),
              );
              return true;
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(result.message ?? "Failed to delete")),
              );
              return false;
            }
          },
          onDismissed: (_) {
            setState(() {
              _products.removeWhere((item) => item['id'] == p['id']);
            });
          },
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Text(p["name"]?.toString() ?? ""),
              subtitle:
                  p["description"] != null &&
                      p["description"].toString().isNotEmpty
                  ? Text(
                      p["description"].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("₹${p["price"] ?? '-'}"),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmDelete(p),
                  ),
                ],
              ),
              onTap: () => _openProductForm(existing: p),
            ),
          ),
        );
      },
    );
  }
}
