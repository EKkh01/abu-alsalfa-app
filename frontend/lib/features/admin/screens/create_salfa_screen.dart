import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';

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
  void dispose() {
    _nameController.dispose();
    _totalShareAmountController.dispose();
    _monthlyInstallmentController.dispose();
    _totalMonthsController.dispose();
    super.dispose();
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
      final data = {
        'name': _nameController.text.trim(),
        'total_share_amount': double.parse(_totalShareAmountController.text),
        'monthly_installment': double.parse(_monthlyInstallmentController.text),
        'total_months': int.parse(_totalMonthsController.text),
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

  void _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() => _startDate = date);
    }
  }

  void _pickEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: _startDate ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (date != null) {
      setState(() => _endDate = date);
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
                const Text('6. تاريخ نهاية السلفة (يتم إدخاله يدوياً)', style: TextStyle(color: AppColors.goldAccent, fontSize: 16)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF1E254A), borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      _endDate == null ? 'لم يتم الاختيار' : '${_endDate!.year}/${_endDate!.month}/${_endDate!.day}',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    trailing: ElevatedButton.icon(
                      onPressed: _pickEndDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: const Text('اختيار'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        minimumSize: const Size(0, 40),
                      ),
                    ),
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
