import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/constants/app_constants.dart';

/// خدمة API المركزية لتطبيق أبو السلفة
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final _storage = const FlutterSecureStorage();
  late final Dio _dio;

  void initialize() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ));

    // Interceptor لإضافة JWT تلقائياً
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: AppConstants.jwtTokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          // انتهت الجلسة - يجب تسجيل الدخول مجدداً
          _storage.delete(key: AppConstants.jwtTokenKey);
        }
        handler.next(error);
      },
    ));
  }

  // ===== Auth =====
  Future<Map<String, dynamic>> sendOTP(String phone) async {
    final res = await _dio.post('/auth/send-otp', data: {'phone': phone});
    return res.data;
  }

  Future<Map<String, dynamic>> verifyOTP(String phone, String otp, {String? name}) async {
    final res = await _dio.post('/auth/verify-otp', data: {
      'phone': phone,
      'otp': otp,
      if (name != null) 'name': name,
    });
    await _saveToken(res.data['token']);
    if (res.data['user'] != null) {
      await _storage.write(key: AppConstants.userDataKey, value: jsonEncode(res.data['user']));
    }
    return res.data;
  }
  Future<Map<String, dynamic>> memberLogin(String phone, String code) async {
    final res = await _dio.post('/auth/member/login', data: {'phone': phone, 'code': code});
    await _saveToken(res.data['token']);
    if (res.data['user'] != null) {
      await _storage.write(key: AppConstants.userDataKey, value: jsonEncode(res.data['user']));
    }
    return res.data;
  }
  Future<Map<String, dynamic>> adminLogin(String name, String phone) async {
    final res = await _dio.post('/auth/admin/login', data: {
      'name': name,
      'phone': phone,
    });
    await _saveToken(res.data['token']);
    if (res.data['user'] != null) {
      await _storage.write(key: AppConstants.userDataKey, value: jsonEncode(res.data['user']));
    }
    return res.data;
  }

  Future<Map<String, dynamic>> setupAdmin(String phone, String name, String password) async {
    final res = await _dio.post('/auth/setup-admin', data: {
      'phone': phone,
      'name': name,
      'password': password,
    });
    await _saveToken(res.data['token']);
    if (res.data['user'] != null) {
      await _storage.write(key: AppConstants.userDataKey, value: jsonEncode(res.data['user']));
    }
    return res.data;
  }

  // ===== Salafs =====
  Future<Map<String, dynamic>> createSalfa(Map<String, dynamic> data) async {
    final res = await _dio.post('/salafs', data: data);
    return res.data;
  }

  Future<Map<String, dynamic>> getSalafs() async {
    final res = await _dio.get('/salafs');
    return res.data;
  }

  Future<Map<String, dynamic>> getSalfa(String id) async {
    final res = await _dio.get('/salafs/$id');
    return res.data;
  }

  Future<Map<String, dynamic>> updateSalfa(String id, Map<String, dynamic> data) async {
    final res = await _dio.put('/salafs/$id', data: data);
    return res.data;
  }

  Future<void> activateSalfa(String id) async {
    await _dio.patch('/salafs/$id/activate');
  }

  // ===== Members =====
  Future<Map<String, dynamic>> addMember(String salfaId, Map<String, dynamic> data) async {
    final res = await _dio.post('/salafs/$salfaId/members', data: data);
    return res.data;
  }

  Future<Map<String, dynamic>> getMembers(String salfaId) async {
    final res = await _dio.get('/salafs/$salfaId/members');
    return res.data;
  }

  Future<void> deleteMember(String salfaId, String memberId) async {
    await _dio.delete('/salafs/$salfaId/members/$memberId');
  }

  // ===== Draw =====
  Future<Map<String, dynamic>> getRemainingSlots(String salfaId) async {
    final res = await _dio.get('/salafs/$salfaId/draw/remaining');
    return res.data;
  }

  Future<Map<String, dynamic>> performDraw(String salfaId, String memberId) async {
    final res = await _dio.post('/salafs/$salfaId/draw', data: {'member_id': memberId});
    return res.data;
  }

  Future<Map<String, dynamic>> confirmLast(String salfaId) async {
    final res = await _dio.post('/salafs/$salfaId/draw/confirm-last');
    return res.data;
  }

  Future<Map<String, dynamic>> drawFromBox(String salfaId, String memberId) async {
    final res = await _dio.post('/salafs/$salfaId/draw/from-box', data: {'member_id': memberId});
    return res.data;
  }

  Future<Map<String, dynamic>> toggleReceived(String resultId) async {
    final res = await _dio.patch('/draw/$resultId/toggle-received');
    return res.data;
  }

  Future<Map<String, dynamic>> getTimeline(String salfaId) async {
    final res = await _dio.get('/salafs/$salfaId/timeline');
    return res.data;
  }

  // ===== Payments =====
  Future<Map<String, dynamic>> generateMonthPayments(String salfaId, DateTime month) async {
    final res = await _dio.post('/salafs/$salfaId/payments/generate', data: {
      'month': month.toUtc().toIso8601String(),
    });
    return res.data;
  }

  Future<Map<String, dynamic>> getMonthPayments(String salfaId, String month) async {
    final res = await _dio.get('/salafs/$salfaId/payments', queryParameters: {'month': month});
    return res.data;
  }

  Future<Map<String, dynamic>> markAsPaid(String paymentId, {double? amountPaid, String? notes}) async {
    final res = await _dio.patch('/payments/$paymentId/pay', data: {
      if (amountPaid != null) 'amount_paid': amountPaid,
      if (notes != null) 'notes': notes,
    });
    return res.data;
  }

  Future<Map<String, dynamic>> markAsUnpaid(String paymentId) async {
    final res = await _dio.patch('/payments/$paymentId/unpay');
    return res.data;
  }

  // ===== VIP Subscription =====
  Future<Map<String, dynamic>> activateVIPCode(String code) async {
    final res = await _dio.post('/vip/activate', data: {'code': code});
    return res.data;
  }

  Future<Map<String, dynamic>> requestVIPCode() async {
    final res = await _dio.post('/vip/request');
    return res.data;
  }

  // ===== Delete Salfa =====
  Future<Map<String, dynamic>> deleteSalfa(String salfaId) async {
    final res = await _dio.delete('/salafs/$salfaId');
    return res.data;
  }

  // ===== Helpers =====
  Future<void> _saveToken(String token) async {
    await _storage.write(key: AppConstants.jwtTokenKey, value: token);
  }

  Future<void> logout() async {
    await _storage.delete(key: AppConstants.jwtTokenKey);
    await _storage.delete(key: AppConstants.userDataKey);
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: AppConstants.jwtTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<Map<String, dynamic>?> getSavedUser() async {
    final data = await _storage.read(key: AppConstants.userDataKey);
    if (data == null) return null;
    return jsonDecode(data);
  }

  Future<void> updateSavedUser(Map<String, dynamic> newUserData) async {
    await _storage.write(key: AppConstants.userDataKey, value: jsonEncode(newUserData));
  }
}

final apiService = ApiService();
