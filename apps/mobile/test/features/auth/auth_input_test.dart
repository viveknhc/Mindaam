import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';
import 'package:mindaam/features/onboarding/presentation/profile_setup_screen.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';

void main() {
  test('Indian mobile numbers: 10 digits starting 6-9', () {
    expect(isValidLocalPhone('9876543210'), isTrue);
    expect(isValidLocalPhone('98765 43210'), isTrue);
    expect(isValidLocalPhone('5876543210'), isFalse);
    expect(isValidLocalPhone('987654321'), isFalse);
    expect(isValidLocalPhone(''), isFalse);
  });

  test('normalizes to what the API expects', () {
    expect(
      normalizeDestination(LoginMethod.phone, ' 98765-43210 '),
      '+919876543210',
    );
    expect(
      normalizeDestination(LoginMethod.email, ' Asha@Example.COM '),
      'asha@example.com',
    );
  });

  test('email validation', () {
    expect(isValidEmail('a@b.co'), isTrue);
    expect(isValidEmail('a@b'), isFalse);
    expect(isValidEmail('a b@c.com'), isFalse);
  });

  test('date of birth helpers', () {
    expect(formatDate(DateTime(2001, 3, 9)), '2001-03-09');
    expect(latestAdultDob(DateTime(2026, 12, 4)), DateTime(2008, 12, 4));
  });
}
