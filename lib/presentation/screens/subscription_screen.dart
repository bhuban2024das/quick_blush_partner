import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Subscription Plans', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Your Plan',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Text(
              'Unlock premium job leads, priority matching, and reduced commission rates.',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 32),
            
            _buildPlanCard(
              title: 'Gold Premium',
              price: '₹999 / month',
              features: [
                'Unlimited Bookings',
                'Priority Matching in your area',
                '0% Commission on first 10 jobs',
                'Premium Support'
              ],
              isPopular: true,
              onTap: () {},
            ),
            const SizedBox(height: 24),
            _buildPlanCard(
              title: 'Silver Basic',
              price: '₹499 / month',
              features: [
                'Up to 50 Bookings per month',
                'Standard Commission Rates',
                'Standard Support'
              ],
              isPopular: false,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard({
    required String title,
    required String price,
    required List<String> features,
    required bool isPopular,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isPopular ? AppTheme.primaryColor : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isPopular ? AppTheme.primaryColor : Colors.grey.shade200, width: 2),
        boxShadow: [
          BoxShadow(
            color: isPopular ? AppTheme.primaryColor.withOpacity(0.3) : Colors.black.withOpacity(0.04),
            blurRadius: isPopular ? 20 : 10,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPopular)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: const Text('MOST POPULAR', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: isPopular ? Colors.white : Colors.black87)),
          const SizedBox(height: 8),
          Text(price, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: isPopular ? Colors.white.withOpacity(0.9) : AppTheme.primaryColor)),
          const SizedBox(height: 24),
          const Divider(color: Colors.white24),
          const SizedBox(height: 16),
          ...features.map((feature) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, color: isPopular ? Colors.white : Colors.green, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(feature, style: TextStyle(color: isPopular ? Colors.white : Colors.grey.shade800, fontSize: 15))),
              ],
            ),
          )),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isPopular ? Colors.white : AppTheme.primaryColor,
                foregroundColor: isPopular ? AppTheme.primaryColor : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: onTap,
              child: Text('Select Plan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          )
        ],
      ),
    );
  }
}
