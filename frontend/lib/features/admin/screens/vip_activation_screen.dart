import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';

class VipActivationScreen extends StatefulWidget {
  const VipActivationScreen({super.key});

  @override
  State<VipActivationScreen> createState() => _VipActivationScreenState();
}

class _VipActivationScreenState extends State<VipActivationScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;

  void _activateCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إدخال كود التفعيل')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await apiService.activateVIPCode(code);
      
      // Update local user data
      final user = await apiService.getSavedUser();
      if (user != null) {
        user['is_vip'] = true;
        await apiService.updateSavedUser(user);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res['message'] ?? 'تم تفعيل الاشتراك بنجاح!'),
          backgroundColor: AppColors.success,
        ));
        Navigator.pop(context, true); // true = success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('خطأ: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _requestVIPCode() async {
    setState(() => _isLoading = true);
    try {
      final res = await apiService.requestVIPCode();
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1E254A),
            title: const Text('تم رفع الطلب بنجاح! 🎉', style: TextStyle(color: AppColors.success)),
            content: Text(
              res['message'] ?? 'تم إرسال طلبك بنجاح. يرجى مراسلتنا على الانستغرام @qimadev (قمة المشاريع) لاستلام كود التفعيل الخاص بك.',
              style: const TextStyle(color: Colors.white, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('حسناً', style: TextStyle(color: Colors.white54)),
              ),
            ],
          )
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString();
        if (errorMsg.contains('لديك طلب')) {
          errorMsg = 'لديك طلب اشتراك مسبق قيد الانتظار! يرجى مراسلتنا على الانستغرام @qimadev لاستلام كودك.';
        } else {
          errorMsg = 'حدث خطأ أثناء رفع الطلب. يرجى المحاولة لاحقاً.';
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _contactInsta() {
    // صفحة الانستغرام
    const instaPage = "qimadev"; 
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E254A),
        title: const Text('تواصل معنا على انستغرام 📸', style: TextStyle(color: AppColors.goldAccent)),
        content: const Text(
          'للحصول على كود التفعيل، يرجى مراسلتنا على صفحة "قمة المشاريع":\n\n@qimadev\n\nأرسل لنا رقم هاتفك لكي نقوم بتفعيل حسابك VIP فوراً.',
          style: TextStyle(color: Colors.white, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق', style: TextStyle(color: Colors.white54)),
          ),
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('اشتراك VIP 🌟', style: TextStyle(color: AppColors.goldAccent)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(Icons.workspace_premium, size: 100, color: AppColors.goldAccent),
            const SizedBox(height: 24),
            const Text(
              'قم بترقية حسابك إلى VIP',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'احصل على ميزات إدارة غير محدودة لعدد السلف والمشتركين، والعديد من الميزات الحصرية القادمة.',
              style: TextStyle(fontSize: 16, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            
            // Request VIP Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _requestVIPCode,
                icon: const Icon(Icons.send, color: Colors.white),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: AppColors.goldAccent, width: 1),
                ),
                label: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('طلب كود اشتراك جديد', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            
            const SizedBox(height: 48),
            
            // Code Input
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF162035),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.goldAccent.withOpacity(0.5)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('أدخل كود التفعيل هنا:', style: TextStyle(color: Colors.white, fontSize: 16)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codeController,
                    style: const TextStyle(color: AppColors.goldAccent, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: 'VIP-XXXX-XXXX',
                      hintStyle: TextStyle(color: Colors.white24, letterSpacing: 1),
                      filled: true,
                      fillColor: const Color(0xFF1E254A),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _activateCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldAccent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isLoading 
                        ? const CircularProgressIndicator(color: Colors.black)
                        : const Text('تفعيل الكود', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            const Text('ليس لديك كود؟', style: TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _contactInsta,
              icon: const Icon(Icons.camera_alt, color: AppColors.success),
              label: const Text('تواصل معنا على انستغرام', style: TextStyle(color: AppColors.success, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
