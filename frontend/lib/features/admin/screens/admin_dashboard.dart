import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';
import '../../auth/screens/login_screen.dart';
import 'create_salfa_screen.dart';
import 'salfa_details_screen.dart';
import 'vip_activation_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List<dynamic> _salafs = [];
  bool _isLoading = true;
  bool _isVIP = false;
  String _userName = '';
  String _userPhone = '';

  @override
  void initState() {
    super.initState();
    _fetchSalafs();
  }

  Future<void> _fetchSalafs() async {
    try {
      final res = await apiService.getSalafs();
      final user = await apiService.getSavedUser();
      
      if (mounted) {
        setState(() {
          _salafs = res['salafs'] ?? [];
          _isVIP = user?['is_vip'] == true;
          _userName = user?['name'] ?? 'مستخدم';
          _userPhone = user?['phone'] ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      // التعامل مع الخطأ
    }
  }

  void _logout() async {
    await apiService.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم أبو السلفة'),
        actions: [
          if (!_isVIP)
            TextButton.icon(
              onPressed: () async {
                final result = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipActivationScreen()));
                if (result == true) {
                  _fetchSalafs();
                }
              },
              icon: const Icon(Icons.workspace_premium, color: AppColors.goldAccent),
              label: const Text('VIP', style: TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold)),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'تسجيل الخروج',
          ),
        ],
      ),
      body: Column(
        children: [
          // Header showing user info
          if (!_isLoading)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF1E254A),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مرحباً، $_userName 👋',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_android, size: 16, color: Colors.white54),
                      const SizedBox(width: 4),
                      Text(
                        _userPhone,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white54,
                          letterSpacing: 1,
                        ),
                      ),
                      if (_isVIP) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.goldAccent.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.goldAccent),
                          ),
                          child: const Text('حساب VIP 👑', style: TextStyle(color: AppColors.goldAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                        )
                      ]
                    ],
                  ),
                ],
              ),
            ),
          
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _salafs.isEmpty
                    ? _buildEmptyState(context)
                    : _buildSalafsList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (!_isVIP && _salafs.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('النسخة المجانية تسمح بإنشاء سلفة واحدة فقط. يرجى الترقية إلى VIP.')),
            );
            final result = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipActivationScreen()));
            if (result == true) _fetchSalafs();
            return;
          }

          final result = await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateSalfaScreen()),
          );
          if (result == true) {
            setState(() => _isLoading = true);
            _fetchSalafs();
          }
        },
        backgroundColor: AppColors.goldAccent,
        icon: const Icon(Icons.add, color: Colors.black),
        label: const Text('سلفة جديدة', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.folder_open,
            size: 100,
            color: Colors.white24,
          ),
          const SizedBox(height: 16),
          Text(
            'لا توجد سلفات حالياً',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'اضغط على الزر في الأسفل لإنشاء سلفة جديدة',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildSalafsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _salafs.length,
      itemBuilder: (context, index) {
        final salfa = _salafs[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              backgroundColor: AppColors.royalBlueLight,
              child: Icon(Icons.group, color: Colors.white),
            ),
            title: Text(salfa['name'] ?? 'بدون اسم', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('حالة السلفة: ${salfa['status'] == 'active' ? 'نشطة' : 'قيد الإعداد'}'),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SalfaDetailsScreen(salfaId: salfa['id']),
                ),
              ).then((_) => _fetchSalafs());
            },
          ),
        );
      },
    );
  }
}
