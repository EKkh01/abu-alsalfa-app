import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';
import 'vip_activation_screen.dart';

class CreateSalfaScreen extends StatefulWidget {
  const CreateSalfaScreen({super.key});

  @override
  State<CreateSalfaScreen> createState() => _CreateSalfaScreenState();
}

class _CreateSalfaScreenState extends State<CreateSalfaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _totalShareAmountController = TextEditingController();
  final _monthlyInstallmentController = TextEditingController();
  final _totalMonthsController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _totalMonthsController.addListener(_updateEndDate);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _totalShareAmountController.dispose();
    _monthlyInstallmentController.dispose();
    _totalMonthsController.dispose();
    super.dispose();
  }

  void _updateEndDate() {
    if (_startDate != null && _totalMonthsController.text.isNotEmpty) {
      int? months = int.tryParse(_totalMonthsController.text);
      if (months != null && months > 0) {
        setState(() {
          _endDate = DateTime(
            _startDate!.year,
            _startDate!.month + months,
            _startDate!.day,
          );
        });
      }
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تاريخ بداية السلفة')),
      );
      return;
    }
    if (_endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تاريخ نهاية السلفة')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // --- التحقق من قيود النسخة المجانية للمشتركين ---
      final user = await apiService.getSavedUser();
      final isVIP = user?['is_vip'] ?? false;
      final amount = double.parse(_totalShareAmountController.text);
      final memberCount = int.parse(_totalMonthsController.text);

      if (!isVIP) {
        if (amount > 1000000) {
          _showVIPUpgradeDialog('الحد الأقصى لمبلغ السلفة في النسخة المجانية هو 1,000,000 د.ع. يرجى الترقية لـ VIP للمبالغ الأكبر.');
          setState(() => _isLoading = false);
          return;
        }
        if (memberCount > 5) {
          _showVIPUpgradeDialog('الحد الأقصى للمشاركين في النسخة المجانية هو 5 أشخاص فقط. يرجى الترقية لـ VIP لإضافة عدد أكبر.');
          setState(() => _isLoading = false);
          return;
        }
      }

      final data = {
        'name': _nameController.text.trim(),
        'total_share_amount': amount,
        'monthly_installment': double.parse(_monthlyInstallmentController.text),
        'total_months': memberCount,
        'start_date': _startDate!.toUtc().toIso8601String(),
        'end_date': _endDate!.toUtc().toIso8601String(),
      };

      await apiService.createSalfa(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إنشاء السلفة بنجاح!')),
        );
        Navigator.of(context).pop(true);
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

  void _showVIPUpgradeDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E254A),
        title: const Text('ترقية الحساب 🌟', style: TextStyle(color: AppColors.goldAccent)),
        content: Text(message, style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const VipActivationScreen()));
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.goldAccent),
            child: const Text('تفعيل VIP الآن', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() {
        _startDate = date;
        _updateEndDate();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعداد السلفة الجديدة'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. اسم السلفة
                const Text('1. اسم السلفة', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'مثال: سلفة الأقارب، سلفة الدوام',
                    prefixIcon: Icon(Icons.group_work, color: Colors.white54),
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 24),

                // 2. المبلغ
                const Text('2. المبلغ (الذي يستلمه الفائز)', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _totalShareAmountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'مثال: 1000000',
                    prefixIcon: Icon(Icons.attach_money, color: Colors.white54),
                    suffixText: 'د.ع',
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 24),

                // 3. القسط
                const Text('3. القسط (المبلغ الذي يدفعه المشارك)', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _monthlyInstallmentController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'مثال: 100000',
                    prefixIcon: Icon(Icons.payments, color: Colors.white54),
                    suffixText: 'د.ع',
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 24),

                // 4. عدد المشاركين
                const Text('4. عدد المشاركين', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _totalMonthsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'مثال: 10 مشاركين',
                    prefixIcon: Icon(Icons.people, color: Colors.white54),
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 24),

                // 5. الشهر واليوم الذي تبدأ به السلفة
                const Text('5. تاريخ بداية السلفة (الشهر واليوم)', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF1E254A), borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      _startDate == null ? 'لم يتم الاختيار' : '${_startDate!.year}/${_startDate!.month}/${_startDate!.day}',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    trailing: ElevatedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: const Text('اختيار'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        minimumSize: const Size(0, 40),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 6. الشهر واليوم الذي تنتهي به السلفة
                const Text('6. تاريخ نهاية السلفة (يتم حسابه تلقائياً)', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF1E254A), borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      _endDate == null ? 'أدخل تاريخ البداية وعدد المشاركين' : '${_endDate!.year}/${_endDate!.month}/${_endDate!.day}',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    trailing: const Icon(Icons.lock, color: Colors.white54, size: 18),
                  ),
                ),
                const SizedBox(height: 48),

                // زر الحفظ
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.goldAccent,
                      foregroundColor: Colors.black,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.black)
                        : const Text(
                            'حفظ السلفة',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
