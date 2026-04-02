import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('My Earnings', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Total Wallet Balance Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 8))
                ]
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                   const Text('Available Balance', style: TextStyle(color: Colors.white70, fontSize: 16)),
                   const SizedBox(height: 8),
                   const Text('₹12,450.00', style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
                   const SizedBox(height: 24),
                   SizedBox(
                     width: double.infinity,
                     child: ElevatedButton(
                       style: ElevatedButton.styleFrom(
                         backgroundColor: Colors.white,
                         foregroundColor: AppTheme.primaryColor,
                       ),
                       onPressed: () {
                         // Request Payout Logic
                       },
                       child: const Text('Request Payout', style: TextStyle(fontWeight: FontWeight.bold)),
                     ),
                   )
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            const Text('Recent Transactions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 16),
            
            // Transaction Lists
            _buildTransactionTile(
              title: 'Gold Premium Facial',
              date: 'Today, 04:30 PM',
              amount: '+₹999',
              isPositive: true,
            ),
            _buildTransactionTile(
              title: 'Payout to Bank ACC ends with 4991',
              date: 'Yesterday, 10:00 AM',
              amount: '-₹5,000',
              isPositive: false,
            ),
            _buildTransactionTile(
              title: 'Men\'s Haircut & Spa',
              date: '16 Mar 2026',
              amount: '+₹1,250',
              isPositive: true,
            ),
            _buildTransactionTile(
              title: 'Starter Product Kit Purchase',
              date: '15 Mar 2026',
              amount: '-₹2,500',
              isPositive: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionTile({required String title, required String date, required String amount, required bool isPositive}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4))
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isPositive ? Colors.green.shade50 : Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPositive ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, 
              color: isPositive ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(date, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(amount, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: isPositive ? Colors.green : Colors.black87)),
        ],
      ),
    );
  }
}
