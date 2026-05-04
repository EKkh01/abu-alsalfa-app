import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/api_service.dart';
import '../../auth/screens/login_screen.dart';
import 'member_salfa_details_screen.dart';

class MemberDashboard extends StatefulWidget {
  const MemberDashboard({super.key});

  @override
  State<MemberDashboard> createState() => _MemberDashboardState();
}

class _MemberDashboardState extends State<MemberDashboard> {
  List<dynamic> _salfas = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSalfas();
  }

  Future<void> _fetchSalfas() async {
    setState(() => _isLoading = true);
    try {
      final res = await apiService.getSalafs();
      if (mounted) {
        setState(() {
          _salfas = res['salafs'] ?? [];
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
        title: const Text('سلفاتي المشترك بها'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'تسجيل الخروج',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _salfas.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 100,
                        color: Colors.white24,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'أنت لست مشتركاً في أي سلفة حالياً',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white54,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اطلب من "أبو السلفة" إضافتك لتظهر سلفاتك هنا',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchSalfas,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _salfas.length,
                    itemBuilder: (ctx, i) {
                      final s = _salfas[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.goldAccent,
                            child: Icon(Icons.workspace_premium, color: Colors.black),
                          ),
                          title: Text(
                            s['name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'كود السلفة: ${s['join_code'] ?? '-'}',
                            style: const TextStyle(color: AppColors.goldAccent),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 16),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MemberSalfaDetailsScreen(salfaId: s['id']),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
