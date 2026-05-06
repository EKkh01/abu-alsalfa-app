/// ثوابت التطبيق
class AppConstants {
  // API Base URL
  static const String apiBaseUrl = 'https://abu-alsalfa-app-production.up.railway.app/api'; // Windows / iOS
  // static const String apiBaseUrl = 'http://10.0.2.2:8080/api'; // Android emulator

  // JWT Storage Key
  static const String jwtTokenKey = 'jwt_token';
  static const String userDataKey = 'user_data';

  // Share types
  static const double halfShare = 0.5;
  static const double fullShare = 1.0;
  static const double doubleShare = 2.0;

  // Iraqi months in Arabic
  static const List<String> iraqiMonths = [
    'كانون الثاني',  // January
    'شباط',          // February
    'آذار',          // March
    'نيسان',         // April
    'أيار',          // May
    'حزيران',        // June
    'تموز',          // July
    'آب',            // August
    'أيلول',         // September
    'تشرين الأول',   // October
    'تشرين الثاني',  // November
    'كانون الأول',   // December
  ];

  // Wheel colors (for spin wheel segments)
  static const List<int> wheelColors = [
    0xFF1A237E, // dark blue
    0xFF3949AB, // blue
    0xFF5C6BC0, // light blue
    0xFF1B5E20, // dark green
    0xFF2E7D32, // green
    0xFF43A047, // light green
    0xFF880E4F, // dark pink
    0xFFC62828, // dark red
    0xFF4A148C, // dark purple
    0xFF6A1B9A, // purple
    0xFF0277BD, // dark cyan
    0xFF00838F, // teal
  ];
}

/// أسماء Routes
class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String otpVerify = '/otp-verify';
  static const String adminLogin = '/admin-login';
  static const String setupAdmin = '/setup-admin';
  static const String dashboard = '/dashboard';
  static const String salfaDetail = '/salfa/:id';
  static const String createSalfa = '/salfa/create';
  static const String editSalfa = '/salfa/:id/edit';
  static const String members = '/salfa/:id/members';
  static const String addMember = '/salfa/:id/members/add';
  static const String spinWheel = '/salfa/:id/draw';
  static const String timeline = '/salfa/:id/timeline';
  static const String payments = '/salfa/:id/payments';
}
