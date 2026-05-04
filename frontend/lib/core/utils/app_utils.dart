import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

class AppUtils {
  /// تنسيق المبلغ بالدينار العراقي
  static String formatCurrency(double amount) {
    final formatter = NumberFormat('#,###', 'ar');
    return '${formatter.format(amount)} د.ع';
  }

  /// تنسيق التاريخ بالعربية العراقية
  static String formatMonthYear(DateTime date) {
    final month = AppConstants.iraqiMonths[date.month - 1];
    return '$month ${date.year}';
  }

  /// تنسيق التاريخ الكامل
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// تحويل ShareCount لنص عربي
  static String shareCountToText(double count) {
    if (count == 0.5) return 'نصف سهم';
    if (count == 1.0) return 'سهم كامل';
    if (count == 2.0) return 'سهمان';
    return '$count سهم';
  }

  /// تحويل ShareCount لأيقونة
  static String shareCountToIcon(double count) {
    if (count == 0.5) return '½';
    if (count == 1.0) return '①';
    if (count == 2.0) return '②';
    return '$count';
  }

  /// التحقق من رقم الهاتف العراقي
  static bool isValidIraqiPhone(String phone) {
    final regex = RegExp(r'^(07[3-9]\d{8})$');
    return regex.hasMatch(phone.replaceAll(RegExp(r'[\s\-\+]'), ''));
  }

  /// تطبيع رقم الهاتف
  static String normalizePhone(String phone) {
    return phone.replaceAll(RegExp(r'[\s\-\+]'), '');
  }

  /// ترقيم الدور
  static String orderToArabic(int order) {
    const numbers = ['الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس',
      'السادس', 'السابع', 'الثامن', 'التاسع', 'العاشر'];
    if (order <= 10) return numbers[order - 1];
    return 'الـ$order';
  }
}
