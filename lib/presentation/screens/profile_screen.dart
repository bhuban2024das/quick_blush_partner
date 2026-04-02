import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/profile_provider.dart';
import 'login_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const deepPink = Color(0xFFB81D4C);
    const lightPink = Color(0xFFE2537D);
    final profileAsync = ref.watch(vendorProfileProvider);
    
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {},
        ),
        title: const Text('Menu', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Top Profile Card - FIXED (Not Scrollable)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [deepPink, lightPink],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: deepPink.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 28,
                        backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=32'),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: profileAsync.when(
                          data: (profile) {
                            final data = profile['vendor'] ?? profile['data'] ?? profile;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['name']?.toString() ?? 'Vendor Name',
                                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  data['mobile']?.toString() ?? '+91 XXXXX XXXXX',
                                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                                ),
                              ],
                            );
                          },
                          loading: () => const CircularProgressIndicator(color: Colors.white),
                          error: (e, st) => const Text('Error loading profile', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ym PARTNERS',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.2),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('View Profile >', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                      )
                    ],
                  )
                ],
              ),
            ),
          ),
          
          // SCROLLABLE CONTENT BELOW
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Menu Items List
                  Container(
                    color: Colors.transparent,
                    child: Column(
                      children: [
                        _buildMenuItem(Icons.account_balance_wallet_outlined, 'Wallet and Accounts'),
                        _buildMenuItem(Icons.shopping_bag_outlined, 'YM Product Purchase'),
                        _buildMenuItem(Icons.confirmation_number_outlined, 'Tickets'),
                        _buildMenuItem(Icons.warning_amber_rounded, 'Strikes'),
                        _buildMenuItem(Icons.event_available_outlined, 'Leave & Working days'),
                        _buildMenuItem(Icons.insights, 'SP performance'),
                        _buildMenuItem(Icons.play_circle_outline, 'YM Circle'),
                        _buildMenuItem(Icons.video_library_outlined, 'Training Videos'),
                        _buildMenuItem(Icons.support_agent_outlined, 'Request customer booking'),
                        _buildMenuItem(Icons.emoji_events_outlined, 'Rewards and Penalties'),
                        _buildMenuItem(Icons.phone_in_talk_outlined, 'Emergency Number'),
                        _buildMenuItem(Icons.group_add_outlined, 'Refer A Friend'),
                        _buildMenuItem(Icons.health_and_safety_outlined, 'Loan and Insurance'),
                        _buildMenuItem(Icons.help_outline, 'Help & Support'),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Footer Section
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('ym PARTNERS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.grey)),
                        const SizedBox(height: 4),
                        const Text('v7.4.4.0(318)(C)', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 16),
                        _buildFooterLink('Complaints & Suggestions'),
                        _buildFooterLink('SP Agreement'),
                        _buildFooterLink('Download Yes Madam App'),
                        _buildFooterLink('Rate Yes Madam'),
                        _buildFooterLink('Rate Us'),
                        _buildFooterLink('Privacy Policy'),
                        _buildFooterLink('Terms & Conditions'),
                        _buildFooterLink('Preferences'),
                        
                        // Logout Handle inside FooterLink
                        InkWell(
                          onTap: () async {
                            await ref.read(authLogoutProvider)();
                            if (context.mounted) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                                (route) => false,
                              );
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: const Text('Log out', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 24),
                        
                        // Social Row
                        Row(
                          children: [
                            _buildSocialIcon(Icons.facebook),
                            const SizedBox(width: 16),
                            _buildSocialIcon(Icons.play_arrow),
                            const SizedBox(width: 16),
                            _buildSocialIcon(Icons.camera_alt_outlined),
                            const SizedBox(width: 16),
                            const Icon(Icons.close, color: Colors.grey), // X substitute
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Row(
                          children: [
                            Text('Show more ', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            Icon(Icons.favorite, color: Colors.red, size: 14),
                            Text(' on Social Media', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))
        ]
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.grey.shade700, size: 22),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        onTap: () {},
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
      ),
    );
  }
  
  Widget _buildFooterLink(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Text(title, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }
  
  Widget _buildSocialIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: const BoxDecoration(color: Colors.grey, shape: BoxShape.circle),
      child: Icon(icon, color: Colors.white, size: 16),
    );
  }
}
