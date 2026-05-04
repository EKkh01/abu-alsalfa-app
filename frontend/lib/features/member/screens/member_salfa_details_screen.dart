import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';

class MemberSalfaDetailsScreen extends StatefulWidget {
  final String salfaId;
  const MemberSalfaDetailsScreen({super.key, required this.salfaId});

  @override
  State<MemberSalfaDetailsScreen> createState() => _MemberSalfaDetailsScreenState();
}

class _MemberSalfaDetailsScreenState extends State<MemberSalfaDetailsScreen> with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _salfa;
  Map<String, dynamic>? _stats;
  List<dynamic> _payments = [];
  List<dynamic> _timeline = [];
  bool _isLoading = true;
  late TabController _tabController;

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
    _tabController = TabController(length: 3, vsync: this);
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

      if (res['salfa']['status'] == 'active') {
        try {
          final now = DateTime.now();
          final monthStr = "${now.year}-${now.month.toString().padLeft(2, '0')}";
          final payRes = await apiService.getMonthPayments(widget.salfaId, monthStr);
          payments = payRes['payments'] ?? [];
          final timeRes = await apiService.getTimeline(widget.salfaId);
          timeline = timeRes['timeline'] ?? [];
        } catch (e) {
          debugPrint('member fetch err: $e');
        }
      }

      if (mounted) {
        setState(() {
          _salfa = res['salfa'];
          _stats = res['stats'];
          _payments = payments;
          _timeline = timeline;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_salfa == null) return Scaffold(appBar: AppBar(title: const Text('تفاصيل السلفة')), body: const Center(child: Text('لا توجد بيانات')));

    return Scaffold(
      appBar: AppBar(
        title: Text(_salfa!['name'] ?? ''),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.goldAccent,
          unselectedLabelColor: Colors.white54,
          indicatorColor: AppColors.goldAccent,
          tabs: const [
            Tab(icon: Icon(Icons.format_list_numbered), text: 'الأقساط'),
            Tab(icon: Icon(Icons.download_done), text: 'الاستلام'),
            Tab(icon: Icon(Icons.info_outline), text: 'معلومات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPaymentsTab(),
          _buildReceivedTab(),
          _buildInfoTab(),
        ],
      ),
    );
  }

  Widget _buildPaymentsTab() {
    if (_salfa!['status'] == 'setup') {
      return const Center(child: Text('السلفة قيد الإعداد بعد ولم يتم تفعيلها', style: TextStyle(color: Colors.white54)));
    }

    final members = _salfa!['members'] as List<dynamic>? ?? [];
    return RefreshIndicator(
      onRefresh: _fetchAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: members.length,
        itemBuilder: (ctx, i) {
          final m = members[i];
          final memberId = m['id'];
          dynamic payment;
          try { payment = _payments.firstWhere((p) => p['member_id'] == memberId); } catch (_) {}
          final isPaid = payment != null && payment['status'] == 'paid';

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.grey.shade800,
                child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              title: Text(m['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: payment != null
                  ? Text(
                      isPaid ? 'مدفوع ✓' : 'غير مدفوع',
                      style: TextStyle(
                        fontSize: 14,
                        color: isPaid ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }

  Widget _buildReceivedTab() {
    if (_timeline.isEmpty) {
      return const Center(child: Text('لم تتم أي قرعة بعد', style: TextStyle(color: Colors.white54)));
    }

    return RefreshIndicator(
      onRefresh: _fetchAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _timeline.length,
        itemBuilder: (ctx, i) {
          final t = _timeline[i];
          final name = t['member'] != null ? t['member']['name'] : '?';
          final order = t['draw_order'];
          final date = _formatArabicMonthYear(t['receive_month']?.toString().split('T').first ?? '');
          final isReceived = t['is_received'] == true;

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
              subtitle: Text('موعد الاستلام: $date', style: TextStyle(color: isReceived ? AppColors.success : Colors.white54, fontSize: 13)),
              trailing: isReceived
                  ? const Text('استلم ✓', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold))
                  : const Text('قيد الانتظار', style: TextStyle(color: Colors.white54)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTab() {
    final salfa = _salfa!;
    final startDate = salfa['start_date']?.toString().split('T').first ?? '-';
    final endDate = salfa['end_date']?.toString().split('T').first ?? '-';
    final totalMonths = salfa['total_months'] ?? 0;
    final totalAmount = salfa['total_share_amount'] ?? 0;
    final installment = salfa['monthly_installment'] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _infoCard(Icons.calendar_today, 'بداية السلفة', startDate, AppColors.royalBlueLight),
          const SizedBox(height: 16),
          _infoCard(Icons.event_available, 'نهاية السلفة', endDate, AppColors.error),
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
