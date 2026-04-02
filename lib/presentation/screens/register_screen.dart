import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import 'otp_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();
  final _ageController = TextEditingController();
  final _experienceController = TextEditingController();
  
  List<String> _selectedCategoryIds = [];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _addressController.dispose();
    _ageController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _register() async {
    if (_nameController.text.isEmpty || _mobileController.text.isEmpty || _passwordController.text.isEmpty || _selectedCategoryIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill required fields and select at least one category.')));
      return;
    }

    final data = {
      "name": _nameController.text.trim(),
      "email": _emailController.text.trim(),
      "mobile": _mobileController.text.trim(),
      "password": _passwordController.text,
      "address": _addressController.text.trim(),
      "age": _ageController.text.trim(),
      "photo": "https://ui-avatars.com/api/?name=Partner", // Fallback generated avatar
      "experienceYears": _experienceController.text.trim(),
      "serviceCategoryIds": _selectedCategoryIds,
    };

    final authNotifier = ref.read(authNotifierProvider.notifier);
    final success = await authNotifier.register(data);

    if (success && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => OtpScreen(mobileNumber: _mobileController.text.trim())),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registration failed. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryProvider);
    final isLoading = ref.watch(authNotifierProvider) is AsyncLoading;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
            const Text('Join Quick Blush', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 8),
            Text('Partner with us and increase your earnings. Please fill out your details.', style: TextStyle(fontSize: 16, color: Colors.grey.shade600, height: 1.5)),
            const SizedBox(height: 32),
            
            // Registration Form
            TextField(controller: _nameController, decoration: const InputDecoration(hintText: 'Full Name', prefixIcon: Icon(Icons.person_outline), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none))),
            const SizedBox(height: 16),
            TextField(controller: _mobileController, decoration: const InputDecoration(hintText: 'Mobile Number', prefixIcon: Icon(Icons.phone_android_outlined), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none))),
            const SizedBox(height: 16),
            TextField(controller: _emailController, decoration: const InputDecoration(hintText: 'Email Address', prefixIcon: Icon(Icons.email_outlined), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none))),
            const SizedBox(height: 16),
            TextField(controller: _passwordController, obscureText: true, decoration: const InputDecoration(hintText: 'Password', prefixIcon: Icon(Icons.lock_outline), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none))),
            const SizedBox(height: 16),
            TextField(controller: _addressController, decoration: const InputDecoration(hintText: 'Address', prefixIcon: Icon(Icons.location_on_outlined), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none))),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: TextField(controller: _ageController, decoration: const InputDecoration(hintText: 'Age', prefixIcon: Icon(Icons.calendar_today_outlined), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none)))),
                const SizedBox(width: 16),
                Expanded(child: TextField(controller: _experienceController, decoration: const InputDecoration(hintText: 'Years Exp.', prefixIcon: Icon(Icons.work_outline), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none)))),
              ],
            ),
            
            const SizedBox(height: 24),
            const Text('Select Service Categories', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 12),
            
            // Categories Selection
            categoriesAsync.when(
              data: (categories) {
                if (categories.isEmpty) return const Text('No categories found.');
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final catId = cat['_id']?.toString() ?? cat['id']?.toString() ?? '';
                    final catName = cat['name']?.toString() ?? 'Category';
                    final isSelected = _selectedCategoryIds.contains(catId);
                    
                    return ChoiceChip(
                      label: Text(catName),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedCategoryIds.add(catId);
                          } else {
                            _selectedCategoryIds.remove(catId);
                          }
                        });
                      },
                      selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                      labelStyle: TextStyle(color: isSelected ? AppTheme.primaryColor : Colors.black87),
                    );
                  }).toList(),
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, st) => const Text('Failed to load categories'),
            ),
            
            const SizedBox(height: 40),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: isLoading ? null : _register,
                child: isLoading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
                    : const Text('Continue', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
