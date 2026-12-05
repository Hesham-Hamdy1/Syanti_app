import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'mock_data.dart';
import 'supabase_config.dart';

/// خطأ مقروء للمستخدم بدل رسائل المكتبة الإنجليزية.
class BackendError implements Exception {
  const BackendError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// كل التعامل مع السحابة هنا. لو المشروع مش متظبط (زي وقت الاختبارات)
/// الدوال بترجع من غير شبكة، والتطبيق يشتغل على البيانات المحلية.
class Backend {
  Backend._();

  static bool _ready = false;

  // الاختبارات بتقفل السحابة عشان الشاشات تمشي على البيانات المحلية.
  static bool _localForTests = false;

  @visibleForTesting
  static set localForTests(bool value) => _localForTests = value;

  static bool get isReady => _ready;

  static bool get isConfigured =>
      !_localForTests && SupabaseConfig.isConfigured;

  static SupabaseClient get _db => Supabase.instance.client;

  static Future<void> init() async {
    if (!isConfigured || _ready) return;
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    _ready = true;
    // بيانات النسخة التجريبية ما تظهرش في التطبيق الحقيقي قبل أول تحميل.
    _clearData();
  }

  // ---------- الحسابات ----------

  /// إنشاء الحساب بيتم من دالة السيرفر عشان يتأكد الإيميل فورًا.
  static Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String userType,
  }) async {
    if (!_ready) {
      throw const BackendError('السحابة غير مهيأة');
    }

    final FunctionResponse response = await _db.functions.invoke(
      'signup',
      body: <String, dynamic>{
        'name': name,
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'userType': userType,
      },
    );

    final dynamic data = response.data;
    if (data is! Map || data['ok'] != true) {
      final String? message = data is Map ? data['error']?.toString() : null;
      throw BackendError(message ?? 'تعذر إنشاء الحساب، حاول تاني');
    }

    final AuthResponse session = await _db.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final User? user = session.user;
    if (user == null) {
      throw const BackendError('تم إنشاء الحساب، سجل الدخول');
    }

    return _profileFor(user);
  }

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    if (!_ready) {
      throw const BackendError('السحابة غير مهيأة');
    }

    final AuthResponse response = await _db.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final User? user = response.user;
    if (user == null) {
      throw const BackendError('تعذر تسجيل الدخول، حاول تاني');
    }

    return _profileFor(user);
  }

  static Future<Map<String, dynamic>?> restoreSession() async {
    if (!_ready) return null;

    final User? user = _db.auth.currentUser;
    if (user == null) return null;

    return _profileFor(user);
  }

  static Future<void> logout() async {
    if (!_ready) return;
    try {
      await _db.auth.signOut();
    } finally {
      // بيانات الحساب القديم تتمسح حتى لو الشبكة وقعت.
      _clearLocalAccount();
    }
  }

  static Future<void> resetPassword(String email, {String? redirectTo}) async {
    if (!_ready) {
      throw const BackendError('السحابة غير مهيأة');
    }
    await _db.auth.resetPasswordForEmail(email.trim(), redirectTo: redirectTo);
  }

  static Future<Map<String, dynamic>> _profileFor(User user) async {
    final Map<String, dynamic>? row = await _db
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (row != null) {
      return userFromRow(row);
    }

    // المستخدم أكد إيميله بعد التسجيل، فالبيانات محفوظة في الـmetadata.
    final Map<String, dynamic> meta =
        user.userMetadata ?? <String, dynamic>{};
    final String name = (meta['name'] ?? '').toString();
    final String phone = (meta['phone'] ?? '').toString();
    final String userType = (meta['user_type'] ?? 'carOwner').toString();

    if (name.isEmpty || phone.isEmpty) {
      throw const BackendError('بيانات الحساب ناقصة، سجل حساب جديد');
    }

    await _db.from('profiles').upsert(<String, dynamic>{
      'id': user.id,
      'name': name,
      'email': user.email ?? '',
      'phone': phone,
      'user_type': userType,
    });

    return <String, dynamic>{
      'name': name,
      'email': user.email ?? '',
      'phone': phone,
      'userType': userType,
    };
  }

  // ---------- البيانات ----------

  static Future<void> refreshAll() async {
    if (!_ready) return;

    // الكاش بيتمسح الأول عشان أي صف قديم ما يظهرش لحساب تاني.
    _clearData();

    final profiles = await _db.from('profiles').select();
    final cars = await _db.from('cars').select();
    final workshops = await _db.from('workshops').select();
    final requests = await _db.from('requests').select();
    final records = await _db.from('maintenance_records').select();

    MockData.mockUsers = profiles.map(userFromRow).toList();
    MockData.mockCars = cars.map(carFromRow).toList();
    MockData.mockMechanics = workshops.map(workshopFromRow).toList();
    MockData.mockRequests = requests.map(requestFromRow).toList();
    MockData.mockMaintenanceRecords = records.map(recordFromRow).toList();
  }

  /// بيمسح صفوف الحساب من الذاكرة قبل تحميل حساب جديد.
  static void _clearData() {
    MockData.mockUsers = <Map<String, dynamic>>[];
    MockData.mockCars = <Map<String, dynamic>>[];
    MockData.mockMechanics = <Map<String, dynamic>>[];
    MockData.mockRequests = <Map<String, dynamic>>[];
    MockData.mockMaintenanceRecords = <Map<String, dynamic>>[];
  }

  static void _clearLocalAccount() {
    MockData.currentUser = null;
    _clearData();
  }

  static Future<void> saveCar(Map<String, dynamic> car) async {
    if (!_ready) return;
    await _db.from('cars').upsert(carToRow(car));
  }

  static Future<void> deleteCar(Object? id) async {
    if (!_ready || id == null) return;
    await _db.from('cars').delete().eq('id', id);
  }

  static Future<void> saveWorkshop(Map<String, dynamic> workshop) async {
    if (!_ready) return;
    await _db.from('workshops').upsert(workshopToRow(workshop));
  }

  static Future<void> saveRequest(Map<String, dynamic> request) async {
    if (!_ready) return;
    await _db.from('requests').upsert(requestToRow(request));
  }

  static Future<void> saveRecord(Map<String, dynamic> record) async {
    if (!_ready) return;
    await _db.from('maintenance_records').upsert(
      recordToRow(record),
      onConflict: 'request_id',
    );
  }

  /// بعد تغيير حالة طلب، بنحفظ الطلب والسجل المرتبط بيه لو اكتمل.
  static Future<void> syncRequest(Map<String, dynamic> request) async {
    if (!_ready) return;

    await saveRequest(request);
    if (request['status'] != 'completed') return;

    for (final Map<String, dynamic> record
        in MockData.mockMaintenanceRecords) {
      if (record['requestId'].toString() == request['id'].toString()) {
        await saveRecord(record);
        return;
      }
    }
  }
}

// ---------- التحويل بين صفوف السحابة والخرايط المحلية ----------

Map<String, dynamic> userFromRow(Map<String, dynamic> row) {
  return <String, dynamic>{
    'name': row['name'],
    'email': row['email'],
    'phone': row['phone'],
    'userType': row['user_type'],
    'password': '',
  };
}

Map<String, dynamic> carFromRow(Map<String, dynamic> row) {
  return <String, dynamic>{
    'id': row['id'],
    'ownerPhone': row['owner_phone'],
    'brand': row['brand'],
    'year': row['year'],
    'plate': row['plate'],
    'km': row['km'],
    'imageData': row['image_data'],
  };
}

Map<String, dynamic> carToRow(Map<String, dynamic> car) {
  return <String, dynamic>{
    'id': car['id'],
    'owner_phone': car['ownerPhone'],
    'brand': car['brand'],
    'year': car['year'],
    'plate': car['plate'],
    'km': car['km'],
    'image_data': car['imageData'],
  };
}

Map<String, dynamic> workshopFromRow(Map<String, dynamic> row) {
  return <String, dynamic>{
    'phone': row['phone'],
    'workshopName': row['workshop_name'],
    'specialty': row['specialty'],
    'address': row['address'],
  };
}

Map<String, dynamic> workshopToRow(Map<String, dynamic> workshop) {
  return <String, dynamic>{
    'phone': workshop['phone'],
    'workshop_name': workshop['workshopName'],
    'specialty': workshop['specialty'],
    'address': workshop['address'],
  };
}

Map<String, dynamic> requestFromRow(Map<String, dynamic> row) {
  return <String, dynamic>{
    'id': row['id'],
    'ownerPhone': row['owner_phone'],
    'carId': row['car_id'],
    'mechanicPhone': row['mechanic_phone'],
    'serviceType': row['service_type'],
    'notes': row['notes'],
    'status': row['status'],
    'createdAt': row['created_at'],
  };
}

Map<String, dynamic> requestToRow(Map<String, dynamic> request) {
  return <String, dynamic>{
    'id': request['id'],
    'owner_phone': request['ownerPhone'],
    'car_id': request['carId'],
    'mechanic_phone': request['mechanicPhone'],
    'service_type': request['serviceType'],
    'notes': request['notes'],
    'status': request['status'],
    'created_at': request['createdAt'],
  };
}

Map<String, dynamic> recordFromRow(Map<String, dynamic> row) {
  return <String, dynamic>{
    'id': row['id'],
    'carId': row['car_id'],
    'requestId': row['request_id'],
    'title': row['title'],
    'date': row['date'],
  };
}

Map<String, dynamic> recordToRow(Map<String, dynamic> record) {
  return <String, dynamic>{
    'id': record['id'],
    'car_id': record['carId'],
    'request_id': record['requestId'],
    'title': record['title'],
    'date': record['date'],
  };
}

String backendErrorMessage(Object error) {
  if (error is BackendError) return error.message;

  if (error is AuthException) {
    final String message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'الإيميل أو كلمة المرور غير صحيحة';
    }
    if (message.contains('email not confirmed')) {
      return 'أكد الإيميل الأول من الرسالة اللي وصلتك';
    }
    if (message.contains('user already registered')) {
      return 'الإيميل مستخدم بالفعل';
    }
    return 'تعذر إتمام العملية، حاول تاني';
  }

  if (error is PostgrestException) {
    if (error.code == '23505') {
      return 'البيانات مكررة، راجع رقم الهاتف';
    }
    return 'تعذر حفظ البيانات، حاول تاني';
  }

  // دالة السيرفر بترجع رسالة عربية جوه تفاصيل الخطأ.
  if (error is FunctionException) {
    if (error.status == 0) {
      return 'مفيش اتصال بالسحابة، راجع الإنترنت وحاول تاني';
    }
    final dynamic details = error.details;
    final String? message = details is Map ? details['error']?.toString() : null;
    return message ?? 'تعذر إتمام العملية، حاول تاني';
  }

  return 'مفيش اتصال بالسحابة، راجع الإنترنت وحاول تاني';
}
