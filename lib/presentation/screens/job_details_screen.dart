import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class JobDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> job;

  const JobDetailsScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final status = job['status']?.toString() ?? 'UNKNOWN';
    final serviceData = job['service'] ?? {};
    final categoryData = serviceData['category'] ?? {};
    final categoryName = categoryData['name'] ?? 'Beauty Service';
    final serviceName = serviceData['name'] ?? 'Service';
    final description = serviceData['description']?.toString() ?? '';
    
    final double basePrice = double.tryParse(serviceData['price']?.toString() ?? '0') ?? 0.0;
    final int quantity = int.tryParse(job['quantity']?.toString() ?? '1') ?? 1;

    final rawId = job['id']?.toString() ?? job['_id']?.toString() ?? 'Unknown';
    final orderId = rawId.length > 8 ? rawId.substring(0, 8) : rawId;
    
    final dateStr = job['bookingDate'] ?? job['date'] ?? 'Upcoming';
    
    String timeStr = job['bookingTime'] ?? job['time'] ?? '';
    if (timeStr.isEmpty || timeStr.toLowerCase().contains('instant')) {
      timeStr = 'Instant Booking';
    }

    final customerName = job['user']?['name']?.toString() ?? 'Customer';
    final customerPhone = job['user']?['phone']?.toString() ?? 'Not available';
    
    final address = job['address']?.toString() ?? 
                    job['user']?['address']?.toString() ?? 
                    'Customer Location Not Provided';
                    
    final paymentStatus = (job['paymentStatus'] ?? job['payment']?['status'] ?? 'PENDING').toString().toUpperCase();

    // Addons
    final List<dynamic> addons = job['addons'] is List ? job['addons'] : [];
    double addonsTotal = 0.0;
    for (var addon in addons) {
      addonsTotal += double.tryParse(addon['price']?.toString() ?? '0') ?? 0.0;
    }

    final double itemTotal = (basePrice * quantity) + addonsTotal;
    final double transportCharges = double.tryParse(job['transportCharges']?.toString() ?? '0') ?? 0.0;
    final double totalEarning = itemTotal + transportCharges;

    String displayDate = 'Upcoming';
    try {
      if (dateStr != 'Upcoming') {
        final d = DateTime.parse(dateStr.toString()).toLocal();
        final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        displayDate = '${d.day} ${months[d.month - 1]} (${days[d.weekday - 1]})';
      }
    } catch (_) {}

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Job Details', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              decoration: BoxDecoration(
                color: (status == 'COMPLETED' || status == 'SERVICE_ENDED') ? Colors.green.shade50 : AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: (status == 'COMPLETED' || status == 'SERVICE_ENDED') ? Colors.green.shade200 : AppTheme.primaryColor.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Order ID: $orderId', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 14)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: paymentStatus == 'PAID' ? Colors.green : Colors.orange,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(paymentStatus, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                      )
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: (status == 'COMPLETED' || status == 'SERVICE_ENDED') ? Colors.green.shade700 : AppTheme.primaryColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Customer Info Section
            const Text(
              'Customer Information',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.amber,
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(customerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.phone, size: 14, color: Colors.grey.shade600),
                                const SizedBox(width: 4),
                                Text(customerPhone, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on, color: AppTheme.primaryColor, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Service Location', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              address,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Service Details Section
            const Text(
              'Service Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(categoryName, style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(serviceName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                      Text('${quantity}x ₹${basePrice.toStringAsFixed(0)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.brown)),
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(description, style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4)),
                  ],
                  if (addons.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Add-ons included:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade800)),
                    const SizedBox(height: 6),
                    ...addons.map((addon) {
                      final addonName = addon['name'] ?? 'Addon';
                      final addonPrice = double.tryParse(addon['price']?.toString() ?? '0') ?? 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.add_circle, size: 12, color: Colors.green),
                                const SizedBox(width: 6),
                                Text(addonName, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                              ],
                            ),
                            Text('+₹${addonPrice.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.brown)),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Scheduled Date', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(displayDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Time Slot', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(timeStr, style: TextStyle(
                            fontWeight: FontWeight.bold, 
                            fontSize: 14,
                            color: timeStr == 'Instant Booking' ? AppTheme.primaryColor : Colors.black87
                          )),
                        ],
                      )
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            
            // Payment Summary
            const Text(
              'Payment Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _buildPaymentRow('Item Total', '₹${itemTotal.toStringAsFixed(0)}'),
                  const SizedBox(height: 8),
                  _buildPaymentRow('Taxes & Fees', '₹0'),
                  if (transportCharges > 0) ...[
                    const SizedBox(height: 8),
                    _buildPaymentRow('Transport Charges', '+₹${transportCharges.toStringAsFixed(0)}'),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Earning',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.black87),
                      ),
                      Text(
                        '₹${totalEarning.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.green),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}
