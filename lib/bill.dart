import 'package:flutter/material.dart';
import 'package:my_app/services/bill_service.dart';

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
    if (!mounted) return;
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

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      if (dateStr.length >= 10) {
        final datePart = dateStr.substring(0, 10);
        final parts = datePart.split('-');
        if (parts.length == 3) {
          return '${parts[2]}/${parts[1]}/${parts[0]}'; // DD/MM/YYYY
        }
        return datePart;
      }
    } catch (_) {}
    return dateStr;
  }

  void _showBillDetails(Map b) {
    final customerName = b['customer_name']?.toString() ?? 'Walk-in Customer';
    final customerPhone = b['customer_phone']?.toString() ?? b['phone']?.toString() ?? '';
    final billNumber = b['bill_number']?.toString() ?? b['invoice_no']?.toString() ?? 'ID: ${b['id'] ?? '-'}';
    final billDate = _formatDate(b['bill_date']?.toString() ?? b['date']?.toString() ?? b['created_at']?.toString());
    
    final totalAmount = b['total_amount']?.toString() ?? b['total']?.toString() ?? b['grand_total']?.toString() ?? '0.00';
    final tax = b['tax']?.toString() ?? b['tax_amount']?.toString() ?? '0.00';
    final discount = b['discount']?.toString() ?? b['discount_amount']?.toString() ?? '0.00';
    
    // Attempt to extract bill items if they exist
    final List items = b['items'] ?? b['products'] ?? b['details'] ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Center(
                  child: Container(
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Invoice Receipt",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "₹$totalAmount",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Bill Details Section
                const Text("BILL DETAILS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                _buildReceiptRow("Invoice No", billNumber),
                _buildReceiptRow("Date", billDate),
                _buildReceiptRow("Customer Name", customerName),
                if (customerPhone.isNotEmpty) _buildReceiptRow("Phone Number", customerPhone),
                const Divider(height: 24),

                // Items Section
                if (items.isNotEmpty) ...[
                  const Text("ITEMS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  ...items.map((item) {
                    final itemName = item['product_name']?.toString() ?? item['name']?.toString() ?? 'Product';
                    final qty = item['quantity']?.toString() ?? item['qty']?.toString() ?? '1';
                    final price = item['price']?.toString() ?? item['rate']?.toString() ?? '0.00';
                    final itemTotal = (double.tryParse(qty) ?? 1) * (double.tryParse(price) ?? 0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              "$itemName x $qty",
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text("₹${itemTotal.toStringAsFixed(2)}"),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 24),
                ],

                // Summary Section
                const Text("SUMMARY", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                if (double.tryParse(discount) != null && double.parse(discount) > 0)
                  _buildReceiptRow("Discount", "- ₹${double.parse(discount).toStringAsFixed(2)}", isNegative: true),
                if (double.tryParse(tax) != null && double.parse(tax) > 0)
                  _buildReceiptRow("Tax", "+ ₹${double.parse(tax).toStringAsFixed(2)}"),
                
                _buildReceiptRow(
                  "Grand Total",
                  "₹$totalAmount",
                  isBold: true,
                ),
                const SizedBox(height: 24),
                
                // Actions
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text("Close", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, bool isNegative = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isBold ? Colors.black : Colors.grey.shade700,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isNegative ? Colors.red : (isBold ? Colors.green.shade800 : Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadBills,
        color: Colors.green,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.green),
      );
    }

    if (_errorMessage != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Icon(Icons.error_outline, color: Colors.red.shade300, size: 48),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _errorMessage!,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _loadBills,
              style: TextButton.styleFrom(foregroundColor: Colors.green),
              child: const Text("Retry"),
            ),
          ),
        ],
      );
    }

    if (_bills.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 150),
          Icon(Icons.receipt_outlined, color: Colors.grey.shade400, size: 64),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              "No bills generated yet",
              style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _bills.length,
      itemBuilder: (context, index) {
        final b = _bills[index];
        final customerName = b['customer_name']?.toString() ?? 'Walk-in Customer';
        final billNumber = b['bill_number']?.toString() ?? b['invoice_no']?.toString() ?? 'ID: ${b['id'] ?? '-'}';
        final billDate = _formatDate(b['bill_date']?.toString() ?? b['date']?.toString() ?? b['created_at']?.toString());
        final totalAmount = b['total_amount']?.toString() ?? b['total']?.toString() ?? b['grand_total']?.toString() ?? '0.00';

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade50,
              child: Icon(Icons.receipt_long, color: Colors.green.shade700),
            ),
            title: Text(
              customerName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Bill No: $billNumber",
                    style: const TextStyle(color: Colors.black87),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 12, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        billDate,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            trailing: Text(
              "₹$totalAmount",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.green.shade800,
              ),
            ),
            onTap: () => _showBillDetails(b),
          ),
        );
      },
    );
  }
}

