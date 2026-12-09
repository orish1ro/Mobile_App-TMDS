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

    test('moneyAmount allows empty only when allowEmpty is true', () {
      expect(AppValidators.moneyAmount('', allowEmpty: false), isNotNull);
      expect(AppValidators.moneyAmount('   ', allowEmpty: false), isNotNull);
      expect(
        AppValidators.moneyAmount('', allowZero: true, allowEmpty: true),
        isNull,
      );
      expect(
        AppValidators.moneyAmount('   ', allowZero: true, allowEmpty: true),
        isNull,
      );
      expect(
        AppValidators.moneyAmount(
          '500',
          allowZero: true,
          allowEmpty: true,
          maxAllowed: 400,
        ),
        isNotNull,
      );
    });
  });

  group('AppValidators.requiredSelection', () {
    test('rejects null, empty, and whitespace-only values', () {
      expect(AppValidators.requiredSelection(null), isNotNull);
      expect(AppValidators.requiredSelection(''), isNotNull);
      expect(AppValidators.requiredSelection('   '), isNotNull);
      expect(AppValidators.requiredSelection('Toyota'), isNull);
    });
  });

  group('AppValidators.newPasswordDifferentFromCurrent', () {
    test('rejects when new password matches current password', () {
      expect(
        AppValidators.newPasswordDifferentFromCurrent(
          'Tmds@2026!',
          'Tmds@2026!',
          email: 'admin@tmds.com',
        ),
        isNotNull,
      );
      expect(
        AppValidators.newPasswordDifferentFromCurrent(
          'Tmds@2027!',
          'Tmds@2026!',
          email: 'admin@tmds.com',
        ),
        isNull,
      );
    });
  });

  group('AppValidators.dateRange', () {
    test('accepts start <= end and rejects start > end', () {
      final d1 = DateTime(2026, 1, 1);
      final d2 = DateTime(2026, 1, 10);
      expect(AppValidators.dateRange(null, d2), isNull);
      expect(AppValidators.dateRange(d1, null), isNull);
      expect(AppValidators.dateRange(d1, d1), isNull);
      expect(AppValidators.dateRange(d1, d2), isNull);
      expect(AppValidators.dateRange(d2, d1), isNotNull);
    });
  });

  group('AppValidators.receiptPhotoFile', () {
    test('accepts valid image extensions up to 5 MB and rejects others', () {
      expect(AppValidators.receiptPhotoFile('receipt.jpg', 1024), isNull);
      expect(AppValidators.receiptPhotoFile('receipt.JPEG', 1024), isNull);
      expect(AppValidators.receiptPhotoFile('receipt.png', 1024), isNull);
      expect(AppValidators.receiptPhotoFile('receipt.webp', 1024), isNull);
      expect(AppValidators.receiptPhotoFile('receipt.heic', 1024), isNull);
      expect(
        AppValidators.receiptPhotoFile(
          'receipt.jpg',
          AppValidators.maxReceiptPhotoBytes,
        ),
        isNull,
      );
      expect(AppValidators.receiptPhotoFile('receipt.pdf', 1024), isNotNull);
      expect(AppValidators.receiptPhotoFile('receipt.txt', 1024), isNotNull);
      expect(
        AppValidators.receiptPhotoFile(
          'receipt.png',
          AppValidators.maxReceiptPhotoBytes + 1,
        ),
        isNotNull,
      );
    });
  });

  group('AppValidators uniqueness & cross-field rules', () {
    test('uniqueEmployeeName rejects duplicates ignoring case and spaces', () {
      const existing = [
        (id: 'juan_dela_cruz', name: 'Juan Dela Cruz'),
        (id: 'maria_santos', name: 'Maria Santos'),
      ];
      expect(
        AppValidators.uniqueEmployeeName('  juan   dela cruz ', existing),
        isNotNull,
      );
      expect(
        AppValidators.uniqueEmployeeName(
          'Juan Dela Cruz',
          existing,
          excludeId: 'juan_dela_cruz',
        ),
        isNull,
      );
      expect(AppValidators.uniqueEmployeeName('Pedro Reyes', existing), isNull);
    });

    test('uniqueMasterServiceName rejects duplicates within same category', () {
      const existing = [
        (id: 'ms_1', name: 'Ceramic Coating', category: 'Car Detailer'),
      ];
      expect(
        AppValidators.uniqueMasterServiceName(
          '  ceramic   coating ',
          'Car Detailer',
          existing,
        ),
        isNotNull,
      );
      expect(
        AppValidators.uniqueMasterServiceName(
          'Ceramic Coating',
          'Master Detailer',
          existing,
        ),
        isNull,
      );
      expect(
        AppValidators.uniqueMasterServiceName(
          'Ceramic Coating',
          'Car Detailer',
          existing,
          excludeId: 'ms_1',
        ),
        isNull,
      );
    });

    test('uniqueProductName rejects duplicates in the same record', () {
      final names = ['Microfiber Towel', 'Car Shampoo', '  microfiber towel '];
      expect(AppValidators.uniqueProductName(names[0], 0, names), isNotNull);
      expect(AppValidators.uniqueProductName(names[1], 1, names), isNull);
    });

    test('payoutAmount requires >0 when no jobs selected, allows 0 with jobs', () {
      expect(AppValidators.payoutAmount('0', selectedJobsCount: 0), isNotNull);
      expect(AppValidators.payoutAmount('0', selectedJobsCount: 1), isNull);
      expect(AppValidators.payoutAmount('500', selectedJobsCount: 0), isNull);
    });
  });
}
