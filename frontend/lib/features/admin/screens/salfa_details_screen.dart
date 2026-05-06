import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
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

  void _deleteSalfa() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E254A),
        title: const Text('حذف السلفة؟ 🗑️', style: TextStyle(color: Colors.white)),
        content: const Text('هل أنت متأكد من رغبتك في حذف هذه السلفة نهائياً؟ هذا الإجراء لا يمكن التراجع عنه.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      try {
        await apiService.deleteSalfa(widget.salfaId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف السلفة بنجاح')));
          Navigator.pop(context, true);
        }
      } catch (e) {
        setState(() => _isLoading = false);
        _showError(e);
      }
    }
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _spinAndDrawOne(inBox),
                        icon: const Icon(Icons.shuffle, size: 24),
                        label: const Text('عشوائي (عجلة)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.goldAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        onPressed: () => _showManualCountDialog(inBox),
                        icon: const Icon(Icons.touch_app, size: 24),
                        label: const Text('اختيار يدوي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlueLight,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ],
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

  void _spinAndDrawOne(List<dynamic> inBox) async {
    if (inBox.isEmpty) return;
    final randomIndex = math.Random().nextInt(inBox.length);
    final member = inBox[randomIndex];
    final nextOrder = _timeline.length + 1;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SpinningWheelDialog(winnerName: member['name'] ?? '', order: nextOrder),
    );

    if (confirmed == true) {
      _drawFromBox(member['id'], member['name']);
    }
  }

  void _showManualCountDialog(List<dynamic> inBox) {
    int drawCount = 1;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E254A),
          title: const Text('الاختيار اليدوي', style: TextStyle(color: AppColors.goldAccent)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('اختر عدد الأشخاص الذين تريد سحبهم يدوياً:', style: TextStyle(color: Colors.white)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.white, size: 32),
                    onPressed: drawCount > 1 ? () => setState(() => drawCount--) : null,
                  ),
                  const SizedBox(width: 16),
                  Text('$drawCount', style: const TextStyle(color: AppColors.goldAccent, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 16),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: Colors.white, size: 32),
                    onPressed: drawCount < inBox.length ? () => setState(() => drawCount++) : null,
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showManualSelectionDialog(inBox, drawCount);
              },
              child: const Text('تم'),
            ),
          ],
        )
      )
    );
  }

  void _showManualSelectionDialog(List<dynamic> inBox, int requiredCount) {
    List<dynamic> selectedMembers = [];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E254A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16, right: 16, top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تحديد $requiredCount أشخاص', style: const TextStyle(color: AppColors.goldAccent, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('الرجاء تحديد $requiredCount أسماء من القائمة أدناه:', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  Container(
                    height: 300,
                    decoration: BoxDecoration(
                      color: const Color(0xFF162035),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.builder(
                      itemCount: inBox.length,
                      itemBuilder: (context, index) {
                        final m = inBox[index];
                        final isSelected = selectedMembers.contains(m);
                        return CheckboxListTile(
                          title: Text(m['name'], style: const TextStyle(color: Colors.white)),
                          value: isSelected,
                          activeColor: AppColors.success,
                          onChanged: (val) {
                            setModalState(() {
                              if (val == true) {
                                if (selectedMembers.length < requiredCount) {
                                  selectedMembers.add(m);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم الوصول للحد الأقصى ($requiredCount)')));
                                }
                              } else {
                                selectedMembers.remove(m);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        if (selectedMembers.length != requiredCount) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('يجب تحديد $requiredCount أسماء بالضبط!')));
                          return;
                        }
                        Navigator.pop(context);
                        _executeDraw(requiredCount, 'manual', selectedMembers, inBox);
                      },
                      child: const Text('تنفيذ السحب اليدوي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _executeDraw(int count, String method, List<dynamic> selected, List<dynamic> inBox) async {
    List<dynamic> winners = [];
    if (method == 'random') {
      final shuffled = List.from(inBox)..shuffle();
      winners = shuffled.take(count).toList();
      
      if (count == 1) {
        _showDrawConfirm(winners.first);
        return;
      }
    } else {
      winners = selected;
    }

    final names = winners.map((e) => e['name']).join('، ');
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E254A),
        title: Text(method == 'random' ? 'نتيجة القرعة العشوائية' : 'تأكيد السحب اليدوي', style: const TextStyle(color: AppColors.goldAccent)),
        content: Text('سيتم سحب:\n$names', style: const TextStyle(color: Colors.white, fontSize: 18)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: Colors.white54))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد السحب')),
        ],
      )
    );
    
    if (confirm == true) {
      _drawMultipleFromBox(winners);
    }
  }

  void _drawMultipleFromBox(List<dynamic> winners) async {
    setState(() => _isLoading = true);
    try {
      for (var w in winners) {
        await apiService.drawFromBox(widget.salfaId, w['id']);
      }
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل نتيجة القرعة بنجاح!')));
      _fetchAll();
    } catch (e) {
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  void _showDrawConfirm(dynamic member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _SpinningWheelDialog(winnerName: member['name'] ?? '', order: _timeline.length + 1),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: CircleAvatar(backgroundColor: AppColors.royalBlueLighter, radius: 18, child: Text('${e.key + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              title: Text(e.value['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: Text(e.value['phone'] ?? '', style: const TextStyle(fontSize: 12)),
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
            
            String statusText = isPaid ? 'مدفوع' : 'غير مدفوع';
            if (isPaid && payment != null && _salfa!['start_date'] != null && payment['month_date'] != null) {
              try {
                final startDate = DateTime.parse(_salfa!['start_date'].toString());
                final monthDate = DateTime.parse(payment['month_date'].toString());
                
                int nextMonth = monthDate.month + 1;
                if (nextMonth > 12) nextMonth = 1;
                
                statusText = 'القادم: ${startDate.day}/$nextMonth';
              } catch (e) {
                // Ignore parse error
              }
            }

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
                        Text(statusText, style: TextStyle(fontSize: 12, color: isPaid ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(isPaid ? Icons.check_circle : Icons.radio_button_unchecked, color: isPaid ? AppColors.success : AppColors.error, size: 28),
                          onPressed: isPaid 
                              ? () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الدفع. لا يمكن الإلغاء حتى يحين موعد القسط القادم.')))
                              : () => _togglePayment(payment),
                          tooltip: isPaid ? 'تم الدفع (مغلق)' : 'اضغط لتسجيل الدفع',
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
            final rawDate = t['receive_month']?.toString().split('T').first ?? '';
            final date = _formatArabicMonthYear(rawDate);
            final isReceived = t['is_received'] == true;
            final resultId = t['id'];
            
            final receiveDate = DateTime.tryParse(rawDate);
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            bool isEligible = true;
            if (receiveDate != null) {
              final rDate = DateTime(receiveDate.year, receiveDate.month, receiveDate.day);
              isEligible = !today.isBefore(rDate);
            }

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
                      onTap: () {
                        if (!isEligible) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يحن موعد الاستلام بعد!')));
                          return;
                        }
                        _toggleReceived(resultId);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isEligible ? Colors.red.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isEligible ? AppColors.error : Colors.grey),
                        ),
                        child: Text(
                          'لم يستلم',
                          style: TextStyle(color: isEligible ? AppColors.error : Colors.grey, fontWeight: FontWeight.bold),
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
          const SizedBox(height: 16),
          
          // كود الانضمام
          if (salfa['join_code'] != null) ...[
            _infoCard(
              Icons.vpn_key, 
              'كود السلفة للمشتركين', 
              salfa['join_code'].toString(), 
              AppColors.goldAccent,
              onTap: () => _copyToClipboard(salfa['join_code'].toString()),
            ),
            const SizedBox(height: 32),
          ],

          // قائمة المشتركين
          const Align(
            alignment: Alignment.centerRight,
            child: Text('المشتركون في السلفة 👥', style: TextStyle(color: AppColors.goldAccent, fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 12),
          if (salfa['members'] != null)
            ...salfa['members'].map((m) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: const Color(0xFF162035),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: const CircleAvatar(radius: 18, backgroundColor: AppColors.royalBlueLight, child: Icon(Icons.person, color: Colors.white, size: 18)),
                title: Text(m['name'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(m['phone'] ?? '', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ),
            )),
          const SizedBox(height: 32),

          // زر حذف السلفة
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _deleteSalfa,
              icon: const Icon(Icons.delete_forever),
              label: const Text('حذف السلفة نهائياً 🗑️', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(IconData icon, String label, String value, Color color, {VoidCallback? onTap}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(Icons.copy, size: 18, color: color.withOpacity(0.7)),
            ],
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم نسخ الكود: $text 📋', style: const TextStyle(fontFamily: 'Tajawal')),
        backgroundColor: AppColors.emeraldGreen,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}


class _SpinningWheelDialog extends StatefulWidget {
  final String winnerName;
  final int order;
  const _SpinningWheelDialog({required this.winnerName, required this.order});

  @override
  State<_SpinningWheelDialog> createState() => _SpinningWheelDialogState();
}

class _SpinningWheelDialogState extends State<_SpinningWheelDialog> with TickerProviderStateMixin {
  late AnimationController _controller;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward().then((_) {
      if (mounted) setState(() => _isFinished = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E254A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        _isFinished ? 'مبرووووك الفائز! 🎉' : 'جارِ تدوير العجلة... 🎰',
        style: const TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
      content: SizedBox(
        height: 240,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_isFinished) ...[
              RotationTransition(
                turns: _controller,
                child: const Icon(
                  Icons.casino_outlined,
                  size: 100,
                  color: AppColors.goldAccent,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'من صاحب الحظ السعيد؟...',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ] else ...[
              const Icon(
                Icons.stars,
                size: 60,
                color: AppColors.emeraldGreenLight,
              ),
              const SizedBox(height: 16),
              Text(
                'المشترك الفائز بالمركز ${widget.order} هو:',
                style: const TextStyle(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                widget.winnerName,
                style: const TextStyle(
                  color: AppColors.goldAccent,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
      actions: _isFinished ? [
        Center(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldAccent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تأكيد وحفظ النتيجة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ] : [],
    );
  }
}

