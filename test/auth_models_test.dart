import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';

void main() {
  test('LoginResponse parses Laravel payload including decimal strings', () {
    final json = <String, dynamic>{
      'token': '1|test_token_value',
      'token_type': 'Bearer',
      'expires_at': '2027-01-28T15:00:00.000000Z',
      'user': {
        'id': 4,
        'name': 'Dimas Pratama',
        'email': 'dimas@nusantaradigital.test',
        'roles': [
          {'slug': 'employee', 'name': 'Employee'},
        ],
        'permissions': {
          'approve_team': false,
          'manage_attendance': false,
          'manage_reimbursements': false,
          'view_compensation': false,
        },
        'employee': {
          'public_id': 'emp_01',
          'nip': 'ND-004',
          'full_name': 'Dimas Pratama',
          'work_mode': 'wfo',
          'department': 'Product Engineering',
          'job_position': 'Software Engineer',
          'branch': {
            'id': 2,
            'code': 'BDG',
            'name': 'Bandung',
            'timezone': 'Asia/Jakarta',
            'latitude': '-6.9175000',
            'longitude': '107.6191000',
            'geofence_radius_m': 150,
            'require_selfie_wfo': true,
            'require_selfie_wfa': true,
          },
        },
      },
    };

    final parsed = LoginResponse.fromJson(json);

    expect(parsed.token, '1|test_token_value');
    expect(parsed.tokenType, 'Bearer');
    expect(parsed.expiresAt, isNotNull);
    expect(parsed.user.displayName, 'Dimas Pratama');
    expect(parsed.user.primaryRoleName, 'Employee');
    expect(parsed.user.employee?.branch?.code, 'BDG');
    expect(parsed.user.employee?.branch?.latitude, closeTo(-6.9175, 0.0001));
    expect(parsed.user.employee?.branch?.longitude, closeTo(107.6191, 0.0001));
    expect(parsed.user.employee?.branch?.geofenceRadiusM, 150);
    expect(parsed.user.employee?.branch?.requireSelfieWfo, isTrue);
  });
}
