import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/services/api_service.dart';
import '../../admin/screens/admin_dashboard.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isAdmin = false;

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
        // تسجيل دخول الآدمن
        final password = _passwordController.text;
        if (password.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الرجاء إدخال كلمة المرور')),
          );
          setState(() => _isLoading = false);
          return;
        }

        await apiService.adminLogin(phone, password);
        if (mounted) {
          // الانتقال للوحة التحكم
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminDashboard()),
          );
        }
      } else {
        // تسجيل دخول المشترك (طلب OTP)
        await apiService.sendOTP(phone);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إرسال رمز التحقق إلى هاتفك!')),
          );
          // الانتقال لشاشة إدخال رمز التحقق (OTP)
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OTPScreen(phone: phone)),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e')),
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
                  'إدارة جمعياتك المالية بأمان وشفافية',
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),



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

                // كلمة المرور (تظهر فقط للآدمن)
                if (_isAdmin)
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور',
                      prefixIcon: Icon(Icons.lock, color: Colors.white54),
                    ),
                  ),
                
                const SizedBox(height: 32),

                // زر الدخول
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _isAdmin ? 'تسجيل الدخول' : 'إرسال رمز التحقق',
                            style: const TextStyle(fontSize: 18),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // زر التحويل بين المشترك والمدير
                TextButton(
                  onPressed: () => setState(() => _isAdmin = !_isAdmin),
                  child: Text(
                    _isAdmin ? 'أنا مشترك عادي (تسجيل برقم الهاتف)' : 'تسجيل دخول أبو السلفة (الآدمن)',
                    style: const TextStyle(color: Colors.white54, decoration: TextDecoration.underline),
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
