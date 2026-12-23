import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sq;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'models.dart';

class ErpRepository extends ChangeNotifier {
  ErpRepository({String? databasePath}) : _testDatabasePath = databasePath;

  final String? _testDatabasePath;
  late final sq.Database _database;
  bool _initialized = false;

  List<Account> accounts = [];
  List<JournalEntry> entries = [];
  List<BusinessDocument> invoices = [];
  List<BusinessDocument> bills = [];
  List<InventoryItem> items = [];
  List<Employee> employees = [];
  String companyName = 'شركة النور';
  String currency = 'EGP';
  bool isEnglish = false;

  Future<void> initialize() async {
    if (_testDatabasePath != null ||
        Platform.isWindows ||
        Platform.isLinux ||
        Platform.isMacOS) {
      sqfliteFfiInit();
      sq.databaseFactory = databaseFactoryFfi;
    }

    final directory = _testDatabasePath == null
        ? await getApplicationSupportDirectory()
        : null;
    _database = await sq.openDatabase(
      _testDatabasePath ?? path.join(directory!.path, 'daftar_erp.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE accounts (
            code TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            opening_balance_cents INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE journal_entries (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            description TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE journal_lines (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            entry_id TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
            account_code TEXT NOT NULL REFERENCES accounts(code),
            debit_cents INTEGER NOT NULL DEFAULT 0,
            credit_cents INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE invoices (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            due_date TEXT NOT NULL,
            party TEXT NOT NULL,
            amount_cents INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE bills (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            due_date TEXT NOT NULL,
            party TEXT NOT NULL,
            amount_cents INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE inventory_items (
            sku TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            unit_cost_cents INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE employees (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            role TEXT NOT NULL,
            department TEXT NOT NULL,
            monthly_salary_cents INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );

    await _seedIfEmpty();
    await _reload();
    _initialized = true;
    notifyListeners();
  }

  Future<void> close() async {
    if (_initialized) await _database.close();
  }

  Future<void> _seedIfEmpty() async {
    final count =
        sq.Sqflite.firstIntValue(
          await _database.rawQuery('SELECT COUNT(*) FROM accounts'),
        ) ??
        0;
    if (count > 0) return;

    await _database.transaction((txn) async {
      final seedAccounts = <Account>[
        const Account(
          code: '1000',
          name: 'النقدية بالصندوق',
          type: AccountType.assets,
          openingBalanceCents: 12500000,
        ),
        const Account(
          code: '1010',
          name: 'الحساب البنكي',
          type: AccountType.assets,
          openingBalanceCents: 38500000,
        ),
        const Account(
          code: '1100',
          name: 'العملاء',
          type: AccountType.assets,
          openingBalanceCents: 7800000,
        ),
        const Account(
          code: '1200',
          name: 'المخزون',
          type: AccountType.assets,
          openingBalanceCents: 14500000,
        ),
        const Account(
          code: '2000',
          name: 'الموردون',
          type: AccountType.liabilities,
          openingBalanceCents: -6400000,
        ),
        const Account(
          code: '2100',
          name: 'ضريبة مستحقة',
          type: AccountType.liabilities,
          openingBalanceCents: -1800000,
        ),
        const Account(
          code: '3000',
          name: 'رأس المال',
          type: AccountType.equity,
          openingBalanceCents: -47000000,
        ),
        const Account(
          code: '4000',
          name: 'إيرادات المبيعات',
          type: AccountType.revenue,
          openingBalanceCents: -52000000,
        ),
        const Account(
          code: '5000',
          name: 'تكلفة المبيعات',
          type: AccountType.expense,
          openingBalanceCents: 21000000,
        ),
        const Account(
          code: '6100',
          name: 'مصروفات إدارية',
          type: AccountType.expense,
          openingBalanceCents: 8500000,
        ),
        const Account(
          code: '6200',
          name: 'مصروفات تشغيلية',
          type: AccountType.expense,
          openingBalanceCents: 4400000,
        ),
      ];
      for (final account in seedAccounts) {
        await txn.insert('accounts', {
          'code': account.code,
          'name': account.name,
          'type': account.type.name,
          'opening_balance_cents': account.openingBalanceCents,
        });
      }

      final seedEntries = <JournalEntry>[
        JournalEntry(
          id: 'J-2026-001',
          date: DateTime(2026, 6, 5),
          description: 'تحصيل فاتورة من شركة الأفق',
          lines: const [
            JournalLine(
              accountCode: '1010',
              debitCents: 1850000,
              creditCents: 0,
            ),
            JournalLine(
              accountCode: '1100',
              debitCents: 0,
              creditCents: 1850000,
            ),
          ],
        ),
        JournalEntry(
          id: 'J-2026-002',
          date: DateTime(2026, 6, 12),
          description: 'إيجار المكتب — يونيو',
          lines: const [
            JournalLine(
              accountCode: '6100',
              debitCents: 1200000,
              creditCents: 0,
            ),
            JournalLine(
              accountCode: '1010',
              debitCents: 0,
              creditCents: 1200000,
            ),
          ],
        ),
        JournalEntry(
          id: 'J-2026-003',
          date: DateTime(2026, 6, 18),
          description: 'شراء مستلزمات تشغيل',
          lines: const [
            JournalLine(
              accountCode: '6200',
              debitCents: 540000,
              creditCents: 0,
            ),
            JournalLine(
              accountCode: '2000',
              debitCents: 0,
              creditCents: 540000,
            ),
          ],
        ),
        JournalEntry(
          id: 'J-2026-004',
          date: DateTime(2026, 6, 22),
          description: 'مبيعات نقدية',
          lines: const [
            JournalLine(
              accountCode: '1000',
              debitCents: 2260000,
              creditCents: 0,
            ),
            JournalLine(
              accountCode: '4000',
              debitCents: 0,
              creditCents: 2260000,
            ),
          ],
        ),
      ];
      for (final entry in seedEntries) {
        await _insertEntry(txn, entry);
      }

      final seedInvoices = [
        ['INV-1048', '2026-06-22', '2026-07-22', 'شركة الأفق للتجارة', 2260000],
        ['INV-1047', '2026-06-18', '2026-07-18', 'مؤسسة مدار', 1540000],
      ];
      for (final invoice in seedInvoices) {
        await txn.insert('invoices', {
          'id': invoice[0],
          'date': invoice[1],
          'due_date': invoice[2],
          'party': invoice[3],
          'amount_cents': invoice[4],
        });
      }
      final seedBills = [
        ['BILL-208', '2026-06-18', '2026-07-18', 'مورد النخبة', 540000],
        ['BILL-207', '2026-06-10', '2026-07-10', 'حلول مكتبية', 320000],
      ];
      for (final bill in seedBills) {
        await txn.insert('bills', {
          'id': bill[0],
          'date': bill[1],
          'due_date': bill[2],
          'party': bill[3],
          'amount_cents': bill[4],
        });
      }

      await txn.insert('inventory_items', {
        'sku': 'ITM-001',
        'name': 'مستلزمات مكتبية',
        'category': 'general',
        'quantity': 42,
        'unit_cost_cents': 8500,
      });
      await txn.insert('inventory_items', {
        'sku': 'ITM-002',
        'name': 'خدمات دعم فني',
        'category': 'service',
        'quantity': 1,
        'unit_cost_cents': 120000,
      });
      await txn.insert('employees', {
        'name': 'سارة أحمد',
        'role': 'محاسبة',
        'department': 'المالية',
        'monthly_salary_cents': 1450000,
      });
      await txn.insert('employees', {
        'name': 'عمر حسن',
        'role': 'مسؤول عمليات',
        'department': 'التشغيل',
        'monthly_salary_cents': 1200000,
      });
      await txn.insert('settings', {
        'key': 'company_name',
        'value': 'شركة النور',
      });
      await txn.insert('settings', {'key': 'currency', 'value': 'EGP'});
      await txn.insert('settings', {'key': 'language', 'value': 'ar'});
    });
  }

  Future<void> _insertEntry(sq.DatabaseExecutor db, JournalEntry entry) async {
    await db.insert('journal_entries', {
      'id': entry.id,
      'date': _date(entry.date),
      'description': entry.description,
    });
    for (final line in entry.lines) {
      await db.insert('journal_lines', {
        'entry_id': entry.id,
        'account_code': line.accountCode,
        'debit_cents': line.debitCents,
        'credit_cents': line.creditCents,
      });
    }
  }

  Future<void> _reload() async {
    accounts = (await _database.query(
      'accounts',
      orderBy: 'code',
    )).map(Account.fromMap).toList();
    final entryRows = await _database.query(
      'journal_entries',
      orderBy: 'date DESC, id DESC',
    );
    final loadedEntries = <JournalEntry>[];
    for (final row in entryRows) {
      final id = row['id']! as String;
      final lineRows = await _database.query(
        'journal_lines',
        where: 'entry_id = ?',
        whereArgs: [id],
        orderBy: 'id',
      );
      loadedEntries.add(
        JournalEntry(
          id: id,
          date: DateTime.parse(row['date']! as String),
          description: row['description']! as String,
          lines: lineRows
              .map(
                (line) => JournalLine(
                  accountCode: line['account_code']! as String,
                  debitCents: line['debit_cents']! as int,
                  creditCents: line['credit_cents']! as int,
                ),
              )
              .toList(),
        ),
      );
    }
    entries = loadedEntries;
    invoices = (await _database.query(
      'invoices',
      orderBy: 'date DESC',
    )).map(BusinessDocument.fromMap).toList();
    bills = (await _database.query(
      'bills',
      orderBy: 'date DESC',
    )).map(BusinessDocument.fromMap).toList();
    items = (await _database.query(
      'inventory_items',
      orderBy: 'name',
    )).map(InventoryItem.fromMap).toList();
    employees = (await _database.query(
      'employees',
      orderBy: 'name',
    )).map(Employee.fromMap).toList();

    final settings = await _database.query('settings');
    final values = {for (final row in settings) row['key']: row['value']};
    companyName = values['company_name'] as String? ?? 'شركة النور';
    currency = values['currency'] as String? ?? 'EGP';
    isEnglish = values['language'] == 'en';
    if (_initialized) notifyListeners();
  }

  Future<void> reload() async {
    await _reload();
  }

  Future<void> createAccount(Account account) async {
    await _database.insert('accounts', {
      'code': account.code.trim(),
      'name': account.name.trim(),
      'type': account.type.name,
      'opening_balance_cents': account.openingBalanceCents,
    });
    await _reload();
  }

  Future<void> createJournalEntry(JournalEntry entry) async {
    _validateReference(entry.id);
    _validateEntry(entry.lines);
    await _database.transaction((txn) => _insertEntry(txn, entry));
    await _reload();
  }

  Future<void> createDocument({
    required bool isSales,
    required BusinessDocument document,
  }) async {
    _validateReference(document.id);
    if (document.amountCents <= 0) {
      throw ArgumentError('Document amount must be greater than zero.');
    }
    final partyAccount = _findAccount(
      isSales ? AccountType.assets : AccountType.liabilities,
      isSales
          ? RegExp(r'receivable|customer|عميل|مدين', caseSensitive: false)
          : RegExp(r'payable|supplier|مورد|دائن', caseSensitive: false),
      isSales ? '1100' : '2000',
    );
    final offsetAccount = _findAccount(
      isSales ? AccountType.revenue : AccountType.expense,
      isSales ? null : RegExp(r'purchase|مشتريات|تكلفة', caseSensitive: false),
      isSales ? null : '6200',
    );
    if (partyAccount == null || offsetAccount == null) {
      throw StateError(
        isSales
            ? 'Add accounts receivable and sales revenue accounts first.'
            : 'Add accounts payable and purchase expense accounts first.',
      );
    }

    final entry = JournalEntry(
      id: document.id,
      date: document.date,
      description:
          '${isSales ? 'فاتورة مبيعات' : 'فاتورة مشتريات'} — ${document.party}',
      lines: isSales
          ? [
              JournalLine(
                accountCode: partyAccount.code,
                debitCents: document.amountCents,
                creditCents: 0,
              ),
              JournalLine(
                accountCode: offsetAccount.code,
                debitCents: 0,
                creditCents: document.amountCents,
              ),
            ]
          : [
              JournalLine(
                accountCode: offsetAccount.code,
                debitCents: document.amountCents,
                creditCents: 0,
              ),
              JournalLine(
                accountCode: partyAccount.code,
                debitCents: 0,
                creditCents: document.amountCents,
              ),
            ],
    );

    await _database.transaction((txn) async {
      await _insertEntry(txn, entry);
      await txn.insert(isSales ? 'invoices' : 'bills', {
        'id': document.id,
        'date': _date(document.date),
        'due_date': _date(document.dueDate),
        'party': document.party.trim(),
        'amount_cents': document.amountCents,
      });
    });
    await _reload();
  }

  Future<void> createExpense({
    required DateTime date,
    required String description,
    required int amountCents,
  }) async {
    if (amountCents <= 0) {
      throw ArgumentError('Expense amount must be greater than zero.');
    }
    final expense = _findAccount(AccountType.expense, null, null);
    final cash = accounts.where((account) {
      final isCash = RegExp(
        r'cash|bank|نقد|بنك',
        caseSensitive: false,
      ).hasMatch('${account.name} ${account.code}');
      return account.type == AccountType.assets && isCash;
    }).firstOrNull;
    if (expense == null || cash == null) {
      throw StateError(
        'Add an expense account and a cash or bank account first.',
      );
    }
    final entry = JournalEntry(
      id: _nextEntryReference(),
      date: date,
      description: description.trim(),
      lines: [
        JournalLine(
          accountCode: expense.code,
          debitCents: amountCents,
          creditCents: 0,
        ),
        JournalLine(
          accountCode: cash.code,
          debitCents: 0,
          creditCents: amountCents,
        ),
      ],
    );
    await createJournalEntry(entry);
  }

  Future<void> createItem(InventoryItem item) async {
    await _database.insert('inventory_items', {
      'sku': item.sku.trim(),
      'name': item.name.trim(),
      'category': item.category,
      'quantity': item.quantity,
      'unit_cost_cents': item.unitCostCents,
    });
    await _reload();
  }

  Future<void> createEmployee(Employee employee) async {
    await _database.insert('employees', {
      'name': employee.name.trim(),
      'role': employee.role.trim(),
      'department': employee.department.trim(),
      'monthly_salary_cents': employee.monthlySalaryCents,
    });
    await _reload();
  }

  Future<void> updateSettings({
    required String company,
    required String currencyCode,
    required bool english,
  }) async {
    await _database.transaction((txn) async {
      for (final setting in {
        'company_name': company.trim(),
        'currency': currencyCode,
        'language': english ? 'en' : 'ar',
      }.entries) {
        await txn.insert('settings', {
          'key': setting.key,
          'value': setting.value,
        }, conflictAlgorithm: sq.ConflictAlgorithm.replace);
      }
    });
    await _reload();
  }

  int balanceCents(Account account) {
    var balance = account.openingBalanceCents;
    for (final entry in entries) {
      for (final line in entry.lines) {
        if (line.accountCode == account.code) {
          balance += line.debitCents - line.creditCents;
        }
      }
    }
    return balance;
  }

  void _validateEntry(List<JournalLine> lines) {
    if (!JournalEntry.isValidLines(lines)) {
      throw ArgumentError(
        'A journal entry needs valid debit and credit lines.',
      );
    }
    final debit = lines.fold<int>(0, (sum, line) => sum + line.debitCents);
    final credit = lines.fold<int>(0, (sum, line) => sum + line.creditCents);
    if (debit <= 0 || debit != credit) {
      throw ArgumentError(
        'Debits and credits must be equal and greater than zero.',
      );
    }
  }

  void _validateReference(String reference) {
    final id = reference.trim();
    if (id.isEmpty) throw ArgumentError('A reference number is required.');
    final existing = <String>{
      ...entries.map((entry) => entry.id.toLowerCase()),
      ...invoices.map((document) => document.id.toLowerCase()),
      ...bills.map((document) => document.id.toLowerCase()),
    };
    if (existing.contains(id.toLowerCase())) {
      throw StateError('That reference number is already in use.');
    }
  }

  Account? _findAccount(AccountType type, RegExp? name, String? fallbackCode) {
    for (final account in accounts) {
      if (account.type == type && name?.hasMatch(account.name) == true) {
        return account;
      }
    }
    if (fallbackCode != null) {
      for (final account in accounts) {
        if (account.type == type && account.code == fallbackCode) {
          return account;
        }
      }
    }
    return name == null
        ? accounts.where((account) => account.type == type).firstOrNull
        : null;
  }

  String _nextEntryReference() {
    var sequence = entries.length + 1;
    var id = 'J-${DateTime.now().year}-${sequence.toString().padLeft(3, '0')}';
    final existing = <String>{
      ...entries.map((entry) => entry.id.toLowerCase()),
      ...invoices.map((document) => document.id.toLowerCase()),
      ...bills.map((document) => document.id.toLowerCase()),
    };
    while (existing.contains(id.toLowerCase())) {
      sequence++;
      id = 'J-${DateTime.now().year}-${sequence.toString().padLeft(3, '0')}';
    }
    return id;
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

extension<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
