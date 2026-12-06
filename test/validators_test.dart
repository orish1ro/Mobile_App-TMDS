import 'package:flutter_test/flutter_test.dart';
import 'package:tmds_app/core/utils/validators.dart';

void main() {
  group('AppValidators.personName', () {
    test('accepts valid names including accents, periods, hyphens, apostrophes', () {
      expect(AppValidators.personName('Jia'), isNull);
      expect(AppValidators.personName('Dodong'), isNull);
      expect(AppValidators.personName('Roel'), isNull);
      expect(AppValidators.personName('Ma. Luisa'), isNull);
      expect(AppValidators.personName('John-Paul'), isNull);
      expect(AppValidators.personName("O'Neil"), isNull);
      expect(AppValidators.personName('Peñaflor'), isNull);
    });

    test('rejects digits, symbols, 4+ repeated chars, single-letter names, single-char words', () {
      expect(AppValidators.personName(''), isNotNull);
      expect(AppValidators.personName('1234'), isNotNull);
      expect(AppValidators.personName('asd123'), isNotNull);
      expect(AppValidators.personName('aaaaa'), isNotNull);
      expect(AppValidators.personName('Aaa'), isNotNull);
      expect(AppValidators.personName('Joooohn'), isNotNull);
      expect(AppValidators.personName('bb bb'), isNotNull);
      expect(AppValidators.personName('!!'), isNotNull);
      expect(AppValidators.personName('A'), isNotNull);
    });

    test('normalizes all-lower or all-upper to Title Case', () {
      expect(AppValidators.normalizePersonName('  juan   dela cruz '), 'Juan Dela Cruz');
      expect(AppValidators.normalizePersonName('MA. LUISA'), 'Ma. Luisa');
      expect(AppValidators.normalizePersonName('McDonald'), 'McDonald');
    });
  });

  group('AppValidators.phMobile', () {
    test('accepts valid PH mobile numbers in 09, +639, 639 formats', () {
      expect(AppValidators.phMobile('09123456780'), isNull);
      expect(AppValidators.phMobile('0912 345 6780'), isNull);
      expect(AppValidators.phMobile('+63 912-345-6780'), isNull);
      expect(AppValidators.phMobile('639178880000'), isNull);
      expect(AppValidators.normalizePhMobile('+63 912-345-6780'), '09123456780');
    });

    test('rejects junk lengths, sequences, repeated digits, short patterns, and letters', () {
      expect(AppValidators.phMobile('20134129394732'), isNotNull);
      expect(AppValidators.phMobile('09'), isNotNull);
      expect(AppValidators.phMobile('0912'), isNotNull);
      expect(AppValidators.phMobile('0950'), isNotNull);
      expect(AppValidators.phMobile('09000000000'), isNotNull);
      expect(AppValidators.phMobile('09999999999'), isNotNull);
      expect(AppValidators.phMobile('09123456789'), isNotNull);
      expect(AppValidators.phMobile('09987654321'), isNotNull);
      expect(AppValidators.phMobile('09121212121'), isNotNull);
      expect(AppValidators.phMobile('09123123123'), isNotNull);
      expect(AppValidators.phMobile('09090909090'), isNotNull);
      expect(AppValidators.phMobile('09123412341'), isNotNull);
      expect(AppValidators.phMobile('0912abc6780'), isNotNull);
    });

    test('allows empty when optional, validates when filled', () {
      expect(AppValidators.phMobile('', required: false), isNull);
      expect(AppValidators.phMobile('0950', required: false), isNotNull);
    });
  });

  group('AppValidators.email', () {
    test('accepts standard emails and rejects spaces/invalid formats', () {
      expect(AppValidators.email('admin@tmds.com'), isNull);
      expect(AppValidators.email('a@b'), isNotNull);
      expect(AppValidators.email('bad email@tmds.com'), isNotNull);
    });
  });

  group('AppValidators.strongPassword & loginPassword', () {
    test('loginPassword only checks non-empty', () {
      expect(AppValidators.loginPassword('abc'), isNull);
      expect(AppValidators.loginPassword(''), isNotNull);
    });

    test('strongPassword enforces complexity, no email name, and blocklist', () {
      expect(
        AppValidators.strongPassword('Tmds@2026!', email: 'admin@tmds.com'),
        isNull,
      );
      expect(AppValidators.strongPassword('short1!A'), isNull);
      expect(AppValidators.strongPassword('password'), isNotNull);
      expect(AppValidators.strongPassword('Tmds1234'), isNotNull);
      expect(
        AppValidators.strongPassword('Admin@2026!', email: 'admin@tmds.com'),
        isNotNull,
      );
    });
  });

  group('AppValidators.phPlate', () {
    test('accepts optional empty and valid PH car and motorcycle plates', () {
      expect(AppValidators.phPlate(''), isNull);
      expect(AppValidators.phPlate('ABC 123'), isNull);
      expect(AppValidators.phPlate('ABC 1234'), isNull);
      expect(AppValidators.phPlate('abc-1234'), isNull);
      expect(AppValidators.phPlate('123 ABC'), isNull);
      expect(AppValidators.phPlate('1234 AB'), isNull);
      expect(AppValidators.normalizePlate('abc-1234'), 'ABC1234');
    });

    test('rejects non-PH plate patterns and invalid lengths', () {
      expect(AppValidators.phPlate('AB'), isNotNull);
      expect(AppValidators.phPlate('AB 1234'), isNotNull);
      expect(AppValidators.phPlate('12345 AB'), isNotNull);
      expect(AppValidators.phPlate('A1B2C3'), isNotNull);
      expect(AppValidators.phPlate('ABCDEF'), isNotNull);
      expect(AppValidators.phPlate('123456'), isNotNull);
    });
  });

  group('AppValidators.moneyAmount & quantity', () {
    test('validates money amounts up to 9,999,999.99 and 2 decimals', () {
      expect(AppValidators.moneyAmount('1500'), isNull);
      expect(AppValidators.moneyAmount('1,500.50'), isNull);
      expect(AppValidators.moneyAmount('0'), isNotNull);
      expect(AppValidators.moneyAmount('0', allowZero: true), isNull);
      expect(AppValidators.moneyAmount('1e5'), isNotNull);
      expect(AppValidators.moneyAmount('10.123'), isNotNull);
      expect(AppValidators.moneyAmount('10000000'), isNotNull);
    });

    test('validates whole quantities 1..99999', () {
      expect(AppValidators.quantity('1'), isNull);
      expect(AppValidators.quantity('99999'), isNull);
      expect(AppValidators.quantity('0'), isNotNull);
      expect(AppValidators.quantity('100000'), isNotNull);
      expect(AppValidators.quantity('1.5'), isNotNull);
    });
  });
}
