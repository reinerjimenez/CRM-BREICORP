import { createClient } from '@/lib/supabase/server';

type BookRow = { date?: string; entry_id?: string; memo?: string; account?: string; name?: string; description?: string; debit?: string; credit?: string };
const csvCell = (value: unknown) => {
  let text = value == null ? '' : String(value);
  if (/^[\s]*[=+@\-]/.test(text)) text = `'${text}`;
  return `"${text.replaceAll('"', '""')}"`;
};

export async function GET(_request: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!/^[0-9a-f-]{36}$/i.test(id)) return new Response('Not found', { status: 404 });
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return new Response('Unauthorized', { status: 401 });
  const { data, error } = await supabase.from('accounting_tax_book_exports').select('rows,format_id').eq('id', id).maybeSingle();
  if (error || !data || !Array.isArray(data.rows)) return new Response('Not found', { status: 404 });
  const { data: format } = await supabase.from('accounting_tax_book_formats').select('book_code,version,format_definition').eq('id', data.format_id).eq('approved', true).maybeSingle();
  if (!format) return new Response('Not found', { status: 404 });
  const allowed = new Set(['date', 'entry_id', 'memo', 'account', 'name', 'description', 'debit', 'credit']);
  const requested = (format.format_definition as { columns?: unknown })?.columns;
  if (!Array.isArray(requested) || requested.length === 0 || requested.some((key) => typeof key !== 'string' || !allowed.has(key))) return new Response('Invalid format', { status: 422 });
  const headers = requested as (keyof BookRow)[];
  const lines = [headers.map(csvCell).join(','), ...(data.rows as BookRow[]).map((row) => headers.map((key) => csvCell(row[key as keyof BookRow])).join(','))];
  return new Response(`\uFEFF${lines.join('\r\n')}`, { headers: {
    'Content-Type': 'text/csv; charset=utf-8',
    'Content-Disposition': `attachment; filename="${format.book_code}-${format.version}.csv"`,
    'Cache-Control': 'private, no-store',
  } });
}
