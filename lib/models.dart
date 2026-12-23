enum AccountType { assets, liabilities, equity, revenue, expense }

AccountType accountTypeFromString(String value) => AccountType.values
    .firstWhere((type) => type.name == value, orElse: () => AccountType.assets);

class Account {
  const Account({
    required this.code,
    required this.name,
    required this.type,
    this.openingBalanceCents = 0,
  });

  final String code;
  final String name;
  final AccountType type;
  final int openingBalanceCents;

  factory Account.fromMap(Map<String, Object?> map) => Account(
    code: map['code']! as String,
    name: map['name']! as String,
    type: accountTypeFromString(map['type']! as String),
    openingBalanceCents: map['opening_balance_cents']! as int,
  );
}

class JournalLine {
  const JournalLine({
    required this.accountCode,
    required this.debitCents,
    required this.creditCents,
  });

  final String accountCode;
  final int debitCents;
  final int creditCents;
}

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.date,
    required this.description,
    required this.lines,
  });

  final String id;
  final DateTime date;
  final String description;
  final List<JournalLine> lines;

  int get totalDebitCents =>
      lines.fold(0, (total, line) => total + line.debitCents);

  int get totalCreditCents =>
      lines.fold(0, (total, line) => total + line.creditCents);

  bool get isBalanced =>
      isValidLines(lines) &&
      totalDebitCents > 0 &&
      totalDebitCents == totalCreditCents;

  static bool isValidLines(List<JournalLine> lines) =>
      lines.length >= 2 &&
      lines.every(
        (line) =>
            line.accountCode.isNotEmpty &&
            line.debitCents >= 0 &&
            line.creditCents >= 0 &&
            !(line.debitCents > 0 && line.creditCents > 0),
      );
}

class BusinessDocument {
  const BusinessDocument({
    required this.id,
    required this.date,
    required this.dueDate,
    required this.party,
    required this.amountCents,
  });

  final String id;
  final DateTime date;
  final DateTime dueDate;
  final String party;
  final int amountCents;

  factory BusinessDocument.fromMap(Map<String, Object?> map) =>
      BusinessDocument(
        id: map['id']! as String,
        date: DateTime.parse(map['date']! as String),
        dueDate: DateTime.parse(map['due_date']! as String),
        party: map['party']! as String,
        amountCents: map['amount_cents']! as int,
      );
}

class InventoryItem {
  const InventoryItem({
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unitCostCents,
  });

  final String sku;
  final String name;
  final String category;
  final int quantity;
  final int unitCostCents;

  factory InventoryItem.fromMap(Map<String, Object?> map) => InventoryItem(
    sku: map['sku']! as String,
    name: map['name']! as String,
    category: map['category']! as String,
    quantity: map['quantity']! as int,
    unitCostCents: map['unit_cost_cents']! as int,
  );
}

class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.monthlySalaryCents,
  });

  final int? id;
  final String name;
  final String role;
  final String department;
  final int monthlySalaryCents;

  factory Employee.fromMap(Map<String, Object?> map) => Employee(
    id: map['id']! as int,
    name: map['name']! as String,
    role: map['role']! as String,
    department: map['department']! as String,
    monthlySalaryCents: map['monthly_salary_cents']! as int,
  );
}

class GlossaryTerm {
  const GlossaryTerm(
    this.arabic,
    this.english,
    this.definitionArabic,
    this.definitionEnglish,
  );

  final String arabic;
  final String english;
  final String definitionArabic;
  final String definitionEnglish;

  static const all = <GlossaryTerm>[
    GlossaryTerm(
      'الأصول',
      'Assets',
      'موارد تملكها المنشأة أو تسيطر عليها ويتوقع أن تحقق منافع اقتصادية مستقبلية.',
      'Resources controlled by a business that are expected to provide future economic benefit.',
    ),
    GlossaryTerm(
      'الالتزامات',
      'Liabilities',
      'ديون وتعهدات على المنشأة تجاه أطراف أخرى، مثل الموردين والقروض.',
      'Obligations owed by a business to other parties, such as suppliers or lenders.',
    ),
    GlossaryTerm(
      'حقوق الملكية',
      'Equity',
      'صافي حصة المالكين في المنشأة بعد خصم الالتزامات من الأصول.',
      'The owners’ residual interest after liabilities are deducted from assets.',
    ),
    GlossaryTerm(
      'الإيرادات',
      'Revenue',
      'المبالغ الناتجة عن النشاط خلال فترة مالية قبل خصم المصروفات.',
      'Amounts earned from business activities during a financial period, before expenses.',
    ),
    GlossaryTerm(
      'المصروفات',
      'Expenses',
      'تكاليف استهلاك الموارد اللازمة لتشغيل النشاط وتحقيق الإيرادات.',
      'Costs incurred to operate the business and generate revenue.',
    ),
    GlossaryTerm(
      'القيد المزدوج',
      'Double-entry',
      'كل معاملة تسجل في طرف مدين وطرف دائن متساويين للمحافظة على توازن الدفاتر.',
      'Each transaction records equal debits and credits to keep the books in balance.',
    ),
    GlossaryTerm(
      'المدين',
      'Debit',
      'الطرف الأيسر من القيد؛ يزيد الأصول والمصروفات ويخفض الالتزامات وحقوق الملكية والإيرادات.',
      'The left side of an entry; generally increases assets and expenses and reduces liabilities, equity and revenue.',
    ),
    GlossaryTerm(
      'الدائن',
      'Credit',
      'الطرف الأيمن من القيد؛ يزيد الالتزامات وحقوق الملكية والإيرادات ويخفض الأصول والمصروفات.',
      'The right side of an entry; generally increases liabilities, equity and revenue and reduces assets and expenses.',
    ),
    GlossaryTerm(
      'دفتر الأستاذ',
      'General ledger',
      'السجل الذي يجمع الحركات المرحلة لكل حساب في دليل الحسابات.',
      'The record that collects posted transactions for each account in the chart of accounts.',
    ),
    GlossaryTerm(
      'ميزان المراجعة',
      'Trial balance',
      'قائمة بأرصدة الحسابات المدينة والدائنة للتحقق من تساوي مجموع الطرفين.',
      'A listing of account balances used to verify that total debits equal total credits.',
    ),
    GlossaryTerm(
      'الذمم المدينة',
      'Accounts receivable',
      'مبالغ مستحقة للمنشأة من العملاء مقابل مبيعات آجلة.',
      'Amounts due to the business from customers for credit sales.',
    ),
    GlossaryTerm(
      'الذمم الدائنة',
      'Accounts payable',
      'مبالغ مستحقة على المنشأة للموردين مقابل مشتريات أو خدمات آجلة.',
      'Amounts the business owes suppliers for goods or services received on credit.',
    ),
    GlossaryTerm(
      'أساس الاستحقاق',
      'Accrual basis',
      'إثبات الإيراد والمصروف عند تحقق الاستحقاق، وليس فقط عند قبض النقد أو دفعه.',
      'Recognizing income and expenses when earned or incurred, rather than only when cash moves.',
    ),
    GlossaryTerm(
      'الأساس النقدي',
      'Cash basis',
      'إثبات الإيراد والمصروف عند استلام النقد أو دفعه فعليًا.',
      'Recognizing income and expenses when cash is received or paid.',
    ),
    GlossaryTerm(
      'الفترة المالية',
      'Fiscal period',
      'المدة الزمنية التي تعد عنها التقارير والقوائم المالية.',
      'A period for which financial statements and reports are prepared.',
    ),
    GlossaryTerm(
      'القيد الافتتاحي',
      'Opening entry',
      'قيد لإثبات الأرصدة المرحلة عند بدء استخدام النظام أو بداية فترة مالية.',
      'An entry recording brought-forward balances at system setup or the start of a period.',
    ),
    GlossaryTerm(
      'الإهلاك',
      'Depreciation',
      'توزيع تكلفة الأصل الملموس على عمره الإنتاجي المتوقع.',
      'Allocating the cost of a tangible asset over its expected useful life.',
    ),
    GlossaryTerm(
      'المخصص',
      'Provision',
      'مبلغ يثبت لمواجهة التزام أو خسارة محتملة يمكن تقديرها بشكل موثوق.',
      'An amount recognized for a probable obligation or loss that can be reasonably estimated.',
    ),
    GlossaryTerm(
      'التسوية البنكية',
      'Bank reconciliation',
      'مطابقة رصيد كشف البنك مع رصيد الحساب البنكي في دفاتر المنشأة.',
      'Matching a bank statement balance with the bank account balance in the books.',
    ),
    GlossaryTerm(
      'قائمة الدخل',
      'Income statement',
      'قائمة تلخص الإيرادات والمصروفات وصافي الربح أو الخسارة لفترة.',
      'A report summarizing revenue, expenses and net profit or loss for a period.',
    ),
    GlossaryTerm(
      'الميزانية العمومية',
      'Balance sheet',
      'قائمة توضح الأصول والالتزامات وحقوق الملكية في تاريخ محدد.',
      'A statement of assets, liabilities and equity at a specific date.',
    ),
    GlossaryTerm(
      'التدفق النقدي',
      'Cash flow',
      'حركة النقد الداخل والخارج مصنفة إلى أنشطة تشغيلية واستثمارية وتمويلية.',
      'Cash inflows and outflows classified as operating, investing and financing activities.',
    ),
    GlossaryTerm(
      'تكلفة البضاعة المباعة',
      'Cost of goods sold',
      'التكلفة المباشرة للبضائع أو المنتجات التي تم بيعها خلال الفترة.',
      'Direct costs of goods or products sold during a period.',
    ),
    GlossaryTerm(
      'ضريبة القيمة المضافة',
      'VAT',
      'ضريبة استهلاك غير مباشرة؛ تختلف نسبتها ومتطلبات الإقرار باختلاف الدولة.',
      'An indirect consumption tax whose rates and filing requirements vary by jurisdiction.',
    ),
    GlossaryTerm(
      'مركز التكلفة',
      'Cost center',
      'وحدة تنظيمية تجمع التكاليف لقياس الإنفاق والمسؤولية داخل المنشأة.',
      'An organizational unit used to track costs and accountability.',
    ),
    GlossaryTerm(
      'سنة مالية',
      'Fiscal year',
      'دورة سنوية تحددها المنشأة لإعداد الحسابات والتقارير المالية.',
      'A 12-month accounting period chosen by an organization for reporting.',
    ),
  ];
}
