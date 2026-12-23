create index if not exists companies_created_by_idx
  on public.companies (created_by);
create index if not exists employees_company_id_idx
  on public.employees (company_id);
create index if not exists journal_entries_created_by_idx
  on public.journal_entries (created_by);
create index if not exists journal_lines_account_company_idx
  on public.journal_lines (account_id, company_id);
create index if not exists journal_lines_entry_company_idx
  on public.journal_lines (entry_id, company_id);
drop index if exists public.journal_lines_entry_idx;
create index if not exists sales_invoices_journal_entry_company_idx
  on public.sales_invoices (journal_entry_id, company_id);
create index if not exists purchase_bills_journal_entry_company_idx
  on public.purchase_bills (journal_entry_id, company_id);

create or replace function public.create_business_document(
  target_company uuid,
  document_number text,
  document_date date,
  document_due_date date,
  counterparty text,
  document_amount numeric,
  is_sales boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  receivable_or_payable uuid;
  revenue_or_expense uuid;
  journal_id uuid;
begin
  if not private.has_company_role(
    target_company,
    array['owner', 'admin', 'accountant']
  ) then
    raise exception 'You do not have permission to post documents for this company.';
  end if;
  if document_amount is null or document_amount <= 0 then
    raise exception 'Document amount must be greater than zero.';
  end if;
  if document_amount <> round(document_amount, 2) then
    raise exception 'Document amount cannot have more than two decimal places.';
  end if;
  if document_date is null
    or document_due_date is null
    or document_due_date < document_date
  then
    raise exception 'Document due date cannot be before its issue date.';
  end if;
  if document_number is null
    or counterparty is null
    or length(trim(document_number)) = 0
    or length(trim(counterparty)) = 0
  then
    raise exception 'Document number and customer or supplier are required.';
  end if;
  if is_sales is null then
    raise exception 'Document type is required.';
  end if;

  if is_sales then
    select id into receivable_or_payable
    from public.accounts
    where company_id = target_company and code = '1100';
    select id into revenue_or_expense
    from public.accounts
    where company_id = target_company and code = '4000';
  else
    select id into receivable_or_payable
    from public.accounts
    where company_id = target_company and code = '2000';
    select id into revenue_or_expense
    from public.accounts
    where company_id = target_company and code = '6200';
  end if;

  if receivable_or_payable is null or revenue_or_expense is null then
    raise exception 'Required control accounts are missing from the chart of accounts.';
  end if;

  if is_sales then
    journal_id := public.create_journal_entry(
      target_company,
      trim(document_number),
      document_date,
      'Sales invoice — ' || trim(counterparty),
      jsonb_build_array(
        jsonb_build_object('account_id', receivable_or_payable, 'debit', document_amount, 'credit', 0),
        jsonb_build_object('account_id', revenue_or_expense, 'debit', 0, 'credit', document_amount)
      )
    );
    insert into public.sales_invoices (
      company_id, invoice_number, invoice_date, due_date, customer, amount, journal_entry_id
    )
    values (
      target_company, trim(document_number), document_date, document_due_date,
      trim(counterparty), document_amount, journal_id
    );
  else
    journal_id := public.create_journal_entry(
      target_company,
      trim(document_number),
      document_date,
      'Purchase bill — ' || trim(counterparty),
      jsonb_build_array(
        jsonb_build_object('account_id', revenue_or_expense, 'debit', document_amount, 'credit', 0),
        jsonb_build_object('account_id', receivable_or_payable, 'debit', 0, 'credit', document_amount)
      )
    );
    insert into public.purchase_bills (
      company_id, bill_number, bill_date, due_date, supplier, amount, journal_entry_id
    )
    values (
      target_company, trim(document_number), document_date, document_due_date,
      trim(counterparty), document_amount, journal_id
    );
  end if;

  return journal_id;
end;
$$;

drop policy "members can read memberships in their companies"
  on public.company_members;
create policy "members can read memberships in their companies"
  on public.company_members for select to authenticated
  using (
    user_id = (select auth.uid())
    or private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer'])
  );

drop policy "accountants can manage inventory items" on public.inventory_items;
create policy "accountants can create inventory items"
  on public.inventory_items for insert to authenticated
  with check (private.has_company_role(company_id, array['owner', 'admin', 'accountant']));
create policy "accountants can update inventory items"
  on public.inventory_items for update to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant']))
  with check (private.has_company_role(company_id, array['owner', 'admin', 'accountant']));
create policy "accountants can delete inventory items"
  on public.inventory_items for delete to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant']));

drop policy "admins can manage employee records" on public.employees;
create policy "admins can create employee records"
  on public.employees for insert to authenticated
  with check (private.has_company_role(company_id, array['owner', 'admin']));
create policy "admins can update employee records"
  on public.employees for update to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin']))
  with check (private.has_company_role(company_id, array['owner', 'admin']));
create policy "admins can delete employee records"
  on public.employees for delete to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin']));
