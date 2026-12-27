import { spawn } from 'node:child_process';

const container = 'supabase_db_crm-breicorp-local';
const company = 'a0000000-0000-4000-8000-000000000001';
const account = 'b2000000-0000-4000-8000-000000000001';
const operationKey = 'b3000000-0000-4000-8000-000000000001';
const firstObligation = 'b4000000-0000-4000-8000-000000000001';
const secondObligation = 'b4000000-0000-4000-8000-000000000002';

function runPsql(sql) {
  return new Promise((resolve, reject) => {
    const child = spawn('docker', [
      'exec', '-i', container, 'psql', '-v', 'ON_ERROR_STOP=1', '-U', 'postgres', '-d', 'postgres',
    ]);
    let stdout = '';
    let stderr = '';
    child.stdout.setEncoding('utf8').on('data', (chunk) => { stdout += chunk; });
    child.stderr.setEncoding('utf8').on('data', (chunk) => { stderr += chunk; });
    child.on('error', reject);
    child.on('close', (code) => resolve({ code, stdout, stderr }));
    child.stdin.end(sql);
  });
}

const cleanup = `
delete from public.obligation_allocations where obligation_id in ('${firstObligation}','${secondObligation}');
delete from public.financial_movements where operation_id=(select id from public.finance_operations where idempotency_key='${operationKey}');
delete from public.finance_operations where idempotency_key='${operationKey}';
delete from public.finance_obligations where id in ('${firstObligation}','${secondObligation}');
delete from public.finance_accounts where id='${account}';
`;

try {
  const setup = await runPsql(`
insert into public.finance_accounts(id,company_id,name,account_type,currency_code,opening_balance,current_balance,opening_status,fund_kind)
values('${account}','${company}','Concurrency fixture','bank','PEN',100,100,'legacy','own');
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='superadmin@breicorp.local'),false);
set role authenticated;
select public.record_finance_operation('${operationKey}','${company}','${account}','income',100,
 (select id from public.finance_categories where company_id='${company}' and flow_type in ('income','both') limit 1),null,'Concurrency fixture',now());
select public.create_finance_obligation('${company}','receivable','Concurrency A','Fixture A',100,null,'${firstObligation}');
select public.create_finance_obligation('${company}','receivable','Concurrency B','Fixture B',100,null,'${secondObligation}');
`);
  if (setup.code !== 0) throw new Error(`Fixture setup failed: ${setup.stderr}`);

  const allocation = (obligationId) => runPsql(`
begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='superadmin@breicorp.local'),true);
set local role authenticated;
select pg_sleep(0.4);
select public.allocate_obligation('${obligationId}',(select id from public.finance_operations where idempotency_key='${operationKey}'),80);
commit;
`);
  const results = await Promise.all([allocation(firstObligation), allocation(secondObligation)]);
  const passed = results.filter((result) => result.code === 0).length;
  const rejected = results.filter((result) => result.stderr.includes('allocation exceeds available amount')).length;
  if (passed !== 1 || rejected !== 1) throw new Error('Expected one allocation to commit and one to be rejected for insufficient remaining operation amount.');
  console.log('Concurrency check passed: one $80 allocation committed and the competing allocation was rejected.');
} finally {
  const result = await runPsql(cleanup);
  if (result.code !== 0) throw new Error(`Fixture cleanup failed: ${result.stderr}`);
}
