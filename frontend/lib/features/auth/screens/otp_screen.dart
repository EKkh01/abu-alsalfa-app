import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';
import '../../member/screens/member_dashboard.dart';

class OTPScreen extends StatefulWidget {
  final String phone;
  const OTPScreen({super.key, required this.phone});

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final _otpController = TextEditingController();
  final _nameController = TextEditingController(); // في حال كان مستخدم جديد
  bool _isLoading = false;

  void _verify() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال رمز التحقق المكون من 6 أرقام')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim().isEmpty ? null : _nameController.text.trim();
      await apiService.verifyOTP(widget.phone, otp, name: name);
      
      if (mounted) {
        // الانتقال للشاشة الرئيسية للمشترك
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MemberDashboard()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('رمز غير صحيح أو منتهي الصلاحية')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التحقق من الهاتف'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.message,
                  size: 80,
                  color: AppColors.goldAccent,
                ),
                const SizedBox(height: 24),
                Text(
                  'أدخل الرمز المرسل إلى',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.phone,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.royalBlueLight,
                  ),
                ),
                const SizedBox(height: 32),

                // حقل الـ OTP
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 8),
                  decoration: const InputDecoration(
                    hintText: '------',
                    counterText: '', // لإخفاء العداد
                  ),
                ),
                const SizedBox(height: 16),

                // اسم المستخدم (اختياري، يفيد إذا كان رقم جديد)
                TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'اسمك الكامل (في حال كنت مستخدم جديد)',
                    prefixIcon: Icon(Icons.person, color: Colors.white54),
                  ),
                ),
                const SizedBox(height: 32),

                // زر التحقق
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _verify,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'تأكيد الدخول',
                            style: TextStyle(fontSize: 18),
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
