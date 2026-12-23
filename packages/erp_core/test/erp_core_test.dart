import 'package:erp_core/erp_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('company mapping keeps the currency and membership role', () {
    final company = ErpCompany.fromMap({
      'id': 'company-1',
      'name': 'Example Ltd',
      'currency': 'USD',
    }, 'accountant');

    expect(company.name, 'Example Ltd');
    expect(company.currency, 'USD');
    expect(company.role, 'accountant');
  });

  test('company mapping defaults legacy rows to EGP', () {
    final company = ErpCompany.fromMap({
      'id': 'company-1',
      'name': 'Example Ltd',
    }, 'viewer');

    expect(company.currency, 'EGP');
  });

  test(
    'journal rejects entries that do not balance before calling Supabase',
    () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'public-key',
      );
      final repository = ErpCloudRepository(client, 'company-1');

      await expectLater(
        repository.createJournalEntry(
          number: 'J-1',
          date: DateTime(2026, 1, 1),
          description: 'Unbalanced',
          lines: const [
            ErpJournalLine(
              accountId: 'account-1',
              accountCode: '1000',
              accountName: 'Cash',
              debit: 10,
              credit: 0,
            ),
            ErpJournalLine(
              accountId: 'account-2',
              accountCode: '4000',
              accountName: 'Revenue',
              debit: 0,
              credit: 9.99,
            ),
          ],
        ),
        throwsArgumentError,
      );
    },
  );
}
