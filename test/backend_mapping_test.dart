import 'package:flutter_test/flutter_test.dart';
import 'package:syanti_app/data/backend.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('car row maps to the local contract and back', () {
    final Map<String, dynamic> car = <String, dynamic>{
      'id': 10,
      'ownerPhone': '01000000001',
      'brand': 'BMW',
      'year': 2022,
      'plate': 'ABC 1234',
      'km': 25000,
      'imageData': 'aGVsbG8=',
    };

    expect(carFromRow(carToRow(car)), car);
  });

  test('request row maps to the local contract and back', () {
    final Map<String, dynamic> request = <String, dynamic>{
      'id': 7,
      'ownerPhone': '01000000001',
      'carId': 10,
      'mechanicPhone': '01000000002',
      'serviceType': 'تغيير زيت',
      'notes': '',
      'status': 'pending',
      'createdAt': '2026-12-04',
    };

    expect(requestFromRow(requestToRow(request)), request);
  });

  test('workshop and maintenance rows keep the same field names', () {
    final Map<String, dynamic> workshop = <String, dynamic>{
      'phone': '01000000002',
      'workshopName': 'Auto Care',
      'specialty': 'Engine',
      'address': 'Cairo',
    };
    final Map<String, dynamic> record = <String, dynamic>{
      'id': 20,
      'carId': 10,
      'requestId': 7,
      'title': 'تغيير زيت',
      'date': '2026-12-04',
    };

    expect(workshopFromRow(workshopToRow(workshop)), workshop);
    expect(recordFromRow(recordToRow(record)), record);
  });

  test('backend errors keep the Arabic message', () {
    expect(
      backendErrorMessage(const BackendError('رقم الهاتف مستخدم بالفعل')),
      'رقم الهاتف مستخدم بالفعل',
    );
  });

  test('server errors keep the Arabic message', () {
    expect(
      backendErrorMessage(
        const FunctionException(
          status: 429,
          details: <String, dynamic>{
            'ok': false,
            'error': 'محاولات تسجيل كتير، حاول تاني بعد شوية',
          },
        ),
      ),
      'محاولات تسجيل كتير، حاول تاني بعد شوية',
    );
  });
}
