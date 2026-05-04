import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/services/api_service.dart';
import '../../admin/screens/admin_dashboard.dart';
import '../../member/screens/member_dashboard.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _isAdmin = true; // Default to admin for easier use or let it be false

  void _login() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال رقم الهاتف')),
      );
      return;
    }

    if (!AppUtils.isValidIraqiPhone(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال رقم هاتف عراقي صحيح (مثال: 07701234567)')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isAdmin) {
        // تسجيل دخول الآدمن بالاسم ورقم الهاتف
        final name = _nameController.text.trim();
        if (name.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الرجاء إدخال اسم الآدمن')),
          );
          setState(() => _isLoading = false);
          return;
        }

        await apiService.adminLogin(name, phone);
        if (mounted) {
          // الانتقال للوحة التحكم
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminDashboard()),
          );
        }
      } else {
        // تسجيل دخول المشترك بواسطة كود السلفة
        final code = _codeController.text.trim();
        if (code.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الرجاء إدخال كود السلفة')),
          );
          setState(() => _isLoading = false);
          return;
        }

        final res = await apiService.memberLogin(phone, code);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['message'] ?? 'تم الدخول بنجاح')),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MemberDashboard()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String msg = 'حدث خطأ: $e';
        if (e is DioException && e.response?.data != null) {
          final data = e.response!.data;
          if (data is Map && data['error'] != null) {
            msg = data['error'].toString();
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.account_balance_wallet,
                  size: 100,
                  color: AppColors.goldAccent,
                ),
                const SizedBox(height: 24),
                Text(
                  _isAdmin ? 'لوحة الإدارة' : 'أبو السلفة',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: AppColors.goldAccent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isAdmin ? 'إدارة جمعياتك المالية بأمان وشفافية' : 'تابع سلفاتك ومواعيد الدفع والاستلام',
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Toggle Selection Buttons
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E254A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isAdmin = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isAdmin ? AppColors.goldAccent : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'أبو السلفة (الآدمن)',
                              style: TextStyle(
                                color: _isAdmin ? Colors.black : Colors.white60,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isAdmin = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isAdmin ? AppColors.goldAccent : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'مشترك في سلفة',
                              style: TextStyle(
                                color: !_isAdmin ? Colors.black : Colors.white60,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // رقم الهاتف
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    hintText: '07X XXXX XXXX',
                    prefixIcon: Icon(Icons.phone, color: Colors.white54),
                  ),
                ),
                const SizedBox(height: 16),

                // اسم الآدمن (يظهر فقط للآدمن)
                if (_isAdmin) ...[
                  TextField(
                    controller: _nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'اسم الآدمن',
                      prefixIcon: Icon(Icons.person, color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // كود السلفة للمشتركين
                if (!_isAdmin) ...[
                  TextField(
                    controller: _codeController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'كود السلفة',
                      hintText: 'SALFA-XXXXXX',
                      prefixIcon: Icon(Icons.vpn_key, color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                
                const SizedBox(height: 24),

                // زر الدخول
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _isAdmin ? 'تسجيل الدخول كآدمن' : 'دخول لرؤية السلفة',
                            style: const TextStyle(fontSize: 18),
                          ),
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
