import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty input', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });

    test('rejects malformed addresses', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('missing@domain'), isNotNull);
    });

    test('accepts a well-formed address', () {
      expect(Validators.email('ava.admin@nimbusdigital.test'), isNull);
    });
  });

  group('Validators.password', () {
    test('rejects empty input', () {
      expect(Validators.password(''), isNotNull);
    });

    test('rejects passwords under 8 characters', () {
      expect(Validators.password('short1'), isNotNull);
    });

    test('accepts an 8+ character password', () {
      expect(Validators.password('Password123!'), isNull);
    });
  });

  group('Validators.requiredField', () {
    test('rejects blank/whitespace-only input', () {
      expect(Validators.requiredField('   '), isNotNull);
    });

    test('accepts non-empty input', () {
      expect(Validators.requiredField('Website Relaunch'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects a mismatch', () {
      expect(Validators.confirmPassword('abc', 'xyz'), isNotNull);
    });

    test('accepts a match', () {
      expect(Validators.confirmPassword('abc', 'abc'), isNull);
    });
  });
}
