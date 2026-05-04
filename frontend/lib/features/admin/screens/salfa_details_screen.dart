import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';

class SalfaDetailsScreen extends StatefulWidget {
  final String salfaId;
  const SalfaDetailsScreen({super.key, required this.salfaId});

  @override
  State<SalfaDetailsScreen> createState() => _SalfaDetailsScreenState();
}

class _SalfaDetailsScreenState extends State<SalfaDetailsScreen> with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _salfa;
  Map<String, dynamic>? _stats;
  List<dynamic> _payments = [];
  List<dynamic> _timeline = [];
  List<dynamic> _remaining = [];
  bool _isLoading = true;
  late TabController _tabController;

  // دالة لتحويل التاريخ إلى اسم شهر عربي وسنة (مثال: أيلول 2024)
  String _formatArabicMonthYear(String dateStr) {
    if (dateStr.isEmpty) return dateStr;
    try {
      final parts = dateStr.split('-');
      if (parts.length < 2) return dateStr;
      final year = parts[0];
      final month = int.tryParse(parts[1]) ?? 1;
      
      const months = [
        'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
        'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول'
      ];
      
      return '${months[month - 1]} $year';
    } catch (e) {
      return dateStr;
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchAll() async {
    setState(() => _isLoading = true);
    try {
      final res = await apiService.getSalfa(widget.salfaId);
      List<dynamic> payments = [];
      List<dynamic> timeline = [];
      List<dynamic> remaining = [];

      if (res['salfa']['status'] == 'active') {
        try {
          final now = DateTime.now();
          final monthStr = "${now.year}-${now.month.toString().padLeft(2, '0')}";
          final payRes = await apiService.getMonthPayments(widget.salfaId, monthStr);
          payments = payRes['payments'] ?? [];
          if (payments.isEmpty) {
            await apiService.generateMonthPayments(widget.salfaId, now);
            final p2 = await apiService.getMonthPayments(widget.salfaId, monthStr);
            payments = p2['payments'] ?? [];
          }
          final timeRes = await apiService.getTimeline(widget.salfaId);
          timeline = timeRes['timeline'] ?? [];
          final remRes = await apiService.getRemainingSlots(widget.salfaId);
          remaining = remRes['slots'] ?? [];
        } catch (e) {
          debugPrint('fetch error: $e');
        }
      }

      if (mounted) {
        setState(() {
          _salfa = res['salfa'];
          _stats = res['stats'];
          _payments = payments;
          _timeline = timeline;
          _remaining = remaining;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError(e);
      }
    }
  }

  void _showError(dynamic e) {
    String msg = 'حدث خطأ: $e';
    if (e is DioException && e.response?.data?['error'] != null) {
      msg = e.response!.data['error'];
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ============================================================
  // Actions
  // ============================================================

  void _activateSalfa() async {
    setState(() => _isLoading = true);
    try {
      await apiService.activateSalfa(widget.salfaId);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تفعيل السلفة بنجاح!')));
      _fetchAll();
    } catch (e) { setState(() => _isLoading = false); _showError(e); }
  }

  void _addMember() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E254A),
        title: const Text('إضافة مشترك', style: TextStyle(color: AppColors.goldAccent)),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: nameCtrl, style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'الاسم', prefixIcon: Icon(Icons.person)),
              validator: (v) => v!.isEmpty ? 'مطلوب' : null),
            const SizedBox(height: 12),
            TextFormField(controller: phoneCtrl, keyboardType: TextInputType.phone, style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'رقم الهاتف', prefixIcon: Icon(Icons.phone)),
              validator: (v) {
                if (v == null || v.isEmpty) return 'مطلوب';
                if (v.length != 11) return 'يجب أن يكون 11 رقماً';
                if (!v.startsWith('075') && !v.startsWith('077') && !v.startsWith('078') && !v.startsWith('079')) {
                  return 'يجب أن يبدأ بـ 075, 077, 078, أو 079';
                }
                return null;
              }),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                await apiService.addMember(widget.salfaId, {'name': nameCtrl.text.trim(), 'phone': phoneCtrl.text.trim(), 'share_count': 1.0});
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضافة')));
                _fetchAll();
              } catch (e) { setState(() => _isLoading = false); _showError(e); }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _drawFromBox(String memberId, String memberName) async {
    setState(() => _isLoading = true);
    try {
      final res = await apiService.drawFromBox(widget.salfaId, memberId);
      String msg = 'طگّت وياه! تم سحب $memberName للمركز ${res['result']['draw_order']}';
      if (res['auto_confirmed'] == true) msg += '\nختامها مسك! تم تأكيد الشخص الأخير تلقائياً!';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      _fetchAll();
    } catch (e) { setState(() => _isLoading = false); _showError(e); }
  }

  void _togglePayment(dynamic payment) async {
    final isPaid = payment['status'] == 'paid';
    setState(() => _isLoading = true);
    try {
      if (isPaid) {
        await apiService.markAsUnpaid(payment['id']);
      } else {
        await apiService.markAsPaid(payment['id']);
      }
      _fetchAll();
    } catch (e) { setState(() => _isLoading = false); _showError(e); }
  }

  void _toggleReceived(String resultId) async {
    setState(() => _isLoading = true);
    try {
      await apiService.toggleReceived(resultId);
      _fetchAll();
    } catch (e) { setState(() => _isLoading = false); _showError(e); }
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_salfa == null) return Scaffold(appBar: AppBar(title: const Text('تفاصيل السلفة')), body: const Center(child: Text('لا توجد بيانات')));

    final isSetup = _salfa!['status'] == 'setup';

    return Scaffold(
      appBar: AppBar(
        title: Text(_salfa!['name'] ?? ''),
        actions: [
          if (isSetup)
            IconButton(icon: const Icon(Icons.check_circle_outline, color: AppColors.success), tooltip: 'تفعيل السلفة', onPressed: _activateSalfa),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchAll),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.goldAccent,
          unselectedLabelColor: Colors.white54,
          indicatorColor: AppColors.goldAccent,
          tabs: const [
            Tab(icon: Icon(Icons.casino), text: 'صندوق القرعة'),
            Tab(icon: Icon(Icons.format_list_numbered), text: 'الأقساط'),
            Tab(icon: Icon(Icons.download_done), text: 'الاستلام'),
            Tab(icon: Icon(Icons.info_outline), text: 'معلومات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDrawBoxTab(isSetup),
          _buildPaymentsTab(),
          _buildReceivedTab(),
          _buildInfoTab(),
        ],
      ),
    );
  }

  // ============================================================
  // Tab 1: صندوق القرعة
  // ============================================================
  Widget _buildDrawBoxTab(bool isSetup) {
    if (isSetup) {
      return _buildSetupView();
    }

    final members = _salfa!['members'] as List<dynamic>? ?? [];
    
    // المشتركون الذين لم يُسحبوا بعد (متبقون في الصندوق)
    final drawnIds = _timeline.map((t) => t['member_id'].toString()).toSet();
    final inBox = members.where((m) => !drawnIds.contains(m['id'].toString())).toList();

    return RefreshIndicator(
      onRefresh: _fetchAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // الصندوق
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E254A),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.goldAccent.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.group, color: AppColors.goldAccent, size: 28),
                  const SizedBox(width: 8),
                  Text('الصابرين على البلوى (${inBox.length})', style: const TextStyle(color: AppColors.goldAccent, fontSize: 20, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 16),
                if (inBox.isEmpty)
                  const Center(child: Text('ختامها مسك! تمت القرعة بالكامل 🎉', style: TextStyle(color: Colors.white54)))
                else
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final membersList = List.from(inBox)..shuffle();
                        final winner = membersList.first;
                        _showDrawConfirm(winner);
                      },
                      icon: const Icon(Icons.shuffle, size: 28),
                      label: const Text('سحب اسم عشوائي من الصندوق', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // نتائج القرعة بالترتيب
          const Text('نتائج القرعة بالترتيب:', style: TextStyle(color: AppColors.goldAccent, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (_timeline.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('لم يتم سحب أي مشترك بعد', style: TextStyle(color: Colors.white54))))
          else
            ..._timeline.map((t) {
              final order = t['draw_order'];
              final name = t['member'] != null ? t['member']['name'] : '?';
              final date = _formatArabicMonthYear(t['receive_month'].toString().split('T').first);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: const Color(0xFF162035),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: AppColors.goldAccent, child: Text('$order', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                  title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text('موعد الاستلام: $date', style: const TextStyle(color: AppColors.emeraldGreenLight, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showDrawConfirm(dynamic member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // يمنع إغلاق النافذة بالنقر خارجها
      builder: (ctx) => _SpinningWheelDialog(winnerName: member['name'] ?? ''),
    );

    if (confirmed == true) {
      _drawFromBox(member['id'], member['name']);
    }
  }

  Widget _buildSetupView() {
    final members = _salfa!['members'] as List<dynamic>? ?? [];
    return RefreshIndicator(
      onRefresh: _fetchAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('المشتركون (${members.length}/${_salfa!['total_months']})', style: const TextStyle(color: AppColors.goldAccent, fontSize: 20, fontWeight: FontWeight.bold)),
            TextButton.icon(onPressed: _addMember, icon: const Icon(Icons.person_add), label: const Text('إضافة')),
          ]),
          const SizedBox(height: 8),
          const Text('💡 فعّل السلفة من زر الصح في الأعلى بعد اكتمال المشتركين', style: TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(height: 16),
          ...members.asMap().entries.map((e) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: AppColors.royalBlueLighter, child: Text('${e.key + 1}')),
              title: Text(e.value['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(e.value['phone'] ?? ''),
            ),
          )),
        ],
      ),
    );
  }

  // ============================================================
  // Tab 2: الأقساط (الدفع)
  // ============================================================
  Widget _buildPaymentsTab() {
    if (_salfa!['status'] == 'setup') {
      return const Center(child: Text('فعّل السلفة أولاً لرؤية الأقساط', style: TextStyle(color: Colors.white54)));
    }

    // ترتيب المشتركين حسب نتيجة القرعة
    final members = _salfa!['members'] as List<dynamic>? ?? [];
    final ordered = List.from(_timeline.map((t) {
      final m = members.firstWhere((m) => m['id'] == t['member_id'], orElse: () => null);
      if (m == null) return null;
      return {'member': m, 'draw_order': t['draw_order'], 'receive_month': t['receive_month']};
    }).where((x) => x != null));
    
    // أضف من لم تتم قرعتهم بعد في النهاية
    final drawnIds = _timeline.map((t) => t['member_id'].toString()).toSet();
    final notDrawn = members.where((m) => !drawnIds.contains(m['id'].toString())).toList();
    for (final m in notDrawn) {
      ordered.add({'member': m, 'draw_order': null, 'receive_month': null});
    }

    return RefreshIndicator(
      onRefresh: _fetchAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('اضغط على الأيقونة لتغيير حالة الدفع', style: TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(height: 12),
          ...ordered.map((item) {
            final m = item!['member'];
            final memberId = m['id'];
            final order = item['draw_order'];
            final receiveDate = item['receive_month'] != null ? _formatArabicMonthYear(item['receive_month'].toString().split('T').first) : null;

            dynamic payment;
            try { payment = _payments.firstWhere((p) => p['member_id'] == memberId); } catch (_) {}

            final isPaid = payment != null && payment['status'] == 'paid';

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: order != null
                    ? CircleAvatar(backgroundColor: AppColors.goldAccent, child: Text('$order', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))
                    : CircleAvatar(backgroundColor: Colors.grey.shade700, child: const Icon(Icons.hourglass_empty, color: Colors.white, size: 18)),
                title: Text(m['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: receiveDate != null
                    ? Text('شهر الاستلام: $receiveDate', style: const TextStyle(color: AppColors.emeraldGreenLight, fontSize: 12))
                    : const Text('لم تتم القرعة بعد', style: TextStyle(color: Colors.white38, fontSize: 12)),
                trailing: payment != null
                    ? Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(isPaid ? 'مدفوع' : 'غير مدفوع', style: TextStyle(fontSize: 12, color: isPaid ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(isPaid ? Icons.check_circle : Icons.radio_button_unchecked, color: isPaid ? AppColors.success : AppColors.error, size: 28),
                          onPressed: () => _togglePayment(payment),
                          tooltip: isPaid ? 'اضغط لإلغاء الدفع' : 'اضغط لتسجيل الدفع',
                        ),
                      ])
                    : null,
              ),
            );
          }),
        ],
      ),
    );
  }

  // ============================================================
  // Tab 3: الاستلام
  // ============================================================
  Widget _buildReceivedTab() {
    if (_timeline.isEmpty) {
      return const Center(child: Text('لم تتم أي قرعة بعد', style: TextStyle(color: Colors.white54)));
    }

    return RefreshIndicator(
      onRefresh: _fetchAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('اضغط لتغيير حالة الاستلام', style: TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(height: 12),
          ..._timeline.map((t) {
            final name = t['member'] != null ? t['member']['name'] : '?';
            final order = t['draw_order'];
            final date = _formatArabicMonthYear(t['receive_month'].toString().split('T').first);
            final isReceived = t['is_received'] == true;
            final resultId = t['id'];

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: isReceived ? const Color(0xFF1B3A2A) : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isReceived ? const BorderSide(color: AppColors.success, width: 1.5) : BorderSide.none,
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isReceived ? AppColors.success : AppColors.goldAccent,
                  child: Text('$order', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                subtitle: Text('موعد الاستلام: $date', style: TextStyle(color: isReceived ? AppColors.success : Colors.white54, fontSize: 13, fontWeight: FontWeight.bold)),
                trailing: isReceived 
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.success),
                      ),
                      child: const Text(
                        'استلم ✓',
                        style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                      ),
                    )
                  : GestureDetector(
                      onTap: () => _toggleReceived(resultId),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.error),
                        ),
                        child: const Text(
                          'لم يستلم',
                          style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ============================================================
  // Tab 4: معلومات السلفة
  // ============================================================
  Widget _buildInfoTab() {
    final salfa = _salfa!;
    final startDate = salfa['start_date']?.toString().split('T').first ?? '-';
    final endDate = salfa['end_date']?.toString().split('T').first ?? '-';
    final totalMonths = salfa['total_months'] ?? 0;
    final totalAmount = salfa['total_share_amount'] ?? 0;
    final installment = salfa['monthly_installment'] ?? 0;
    final memberCount = _stats?['total_members'] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _infoCard(Icons.calendar_today, 'بداية السلفة', startDate, AppColors.royalBlueLight),
          const SizedBox(height: 16),
          _infoCard(Icons.event_available, 'نهاية السلفة', endDate, AppColors.error),
          const SizedBox(height: 16),
          _infoCard(Icons.people, 'عدد المشتركين', '$memberCount مشترك', AppColors.emeraldGreenLight),
          const SizedBox(height: 16),
          _infoCard(Icons.attach_money, 'مبلغ السلفة الكلي', '$totalAmount د.ع', AppColors.goldAccent),
          const SizedBox(height: 16),
          _infoCard(Icons.payments, 'القسط الشهري', '$installment د.ع', AppColors.emeraldGreenLight),
          const SizedBox(height: 16),
          _infoCard(Icons.date_range, 'مدة السلفة', '$totalMonths شهر', AppColors.warning),
          const SizedBox(height: 16),
          _infoCard(Icons.info_outline, 'حالة السلفة', salfa['status'] == 'active' ? 'نشطة ✅' : salfa['status'] == 'setup' ? 'قيد الإعداد' : 'منتهية', salfa['status'] == 'active' ? AppColors.success : AppColors.warning),
        ],
      ),
    );
  }

  Widget _infoCard(IconData icon, String label, String value, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        trailing: Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
    );
  }
}

// ============================================================
// Spinning Wheel Dialog
// ============================================================
class _SpinningWheelDialog extends StatefulWidget {
  final String winnerName;
  const _SpinningWheelDialog({required this.winnerName});

  @override
  State<_SpinningWheelDialog> createState() => _SpinningWheelDialogState();
}

class _SpinningWheelDialogState extends State<_SpinningWheelDialog> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  bool _isSpinning = true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    // دوران العجلة بشكل سريع ثم التوقف
    _ctrl.forward().then((_) {
      if (mounted) setState(() => _isSpinning = false);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E254A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(_isSpinning ? 'الفرّيرة تفتر...' : 'طگّت وياه!', style: const TextStyle(color: AppColors.goldAccent, fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // العجلة
          SizedBox(
            height: 180,
            width: 180,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) {
                // دوران سريع جداً ومستمر
                return Transform.rotate(
                  angle: Curves.easeOutCirc.transform(_ctrl.value) * 2 * 3.14159 * 15,
                  child: child,
                );
              },
              child: CustomPaint(painter: _CleanWheelPainter()),
            ),
          ),
          const SizedBox(height: 24),
          // إظهار الاسم بعد التوقف
          if (!_isSpinning)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(color: AppColors.success.withOpacity(0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.success)),
              child: Text(widget.winnerName, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            )
          else
            const SizedBox(height: 54), // لتثبيت الارتفاع أثناء الدوران
        ],
      ),
      actions: _isSpinning ? [] : [
        Center(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldAccent,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تمت الإضافة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

class _CleanWheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    
    // ألوان متناسقة ومميزة بدون نصوص لمنع الازدحام
    final colors = [
      AppColors.royalBlueLight, AppColors.goldAccent, AppColors.success, AppColors.error,
      Colors.purpleAccent, Colors.orange, Colors.tealAccent, Colors.pinkAccent,
    ];
    
    final sweepAngle = (2 * 3.14159) / colors.length;
    for (int i = 0; i < colors.length; i++) {
      paint.color = colors[i];
      canvas.drawArc(rect, i * sweepAngle, sweepAngle, true, paint);
    }
    
    // نقطة المركز الدائرية
    paint.color = Colors.white;
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 15, paint);
    paint.color = AppColors.royalBlue;
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 10, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
