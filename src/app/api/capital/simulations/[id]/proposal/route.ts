import { PDFDocument, StandardFonts, rgb } from 'pdf-lib';
import { createClient } from '@/lib/supabase/server';

type Perspective='borrower'|'investor'|'internal';
const money=(value:unknown,currency:string)=>new Intl.NumberFormat('es-PE',{style:'currency',currency,minimumFractionDigits:2}).format(Number(value??0));

export async function GET(request:Request,{params}:{params:Promise<{id:string}>}){
  const {id}=await params;
  if(!/^[0-9a-f-]{36}$/i.test(id)) return new Response('Not found',{status:404});
  const perspective=new URL(request.url).searchParams.get('perspective') as Perspective|null;
  if(!perspective||!['borrower','investor','internal'].includes(perspective)) return new Response('Invalid perspective',{status:422});
  const supabase=await createClient();
  const {data:{user}}=await supabase.auth.getUser(); if(!user) return new Response('Unauthorized',{status:401});
  const [{data:canRead},{data:canManage},assurance]=await Promise.all([
    supabase.rpc('has_permission',{required_permission:'capital.read'}),
    supabase.rpc('has_permission',{required_permission:'capital.manage'}),
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
  ]);
  if(assurance.data?.currentLevel!=='aal2') return new Response('Forbidden',{status:403});
  if(perspective==='internal'?!canManage:(!canRead&&!canManage)) return new Response('Forbidden',{status:403});
  const {data:simulation,error}=await supabase.from('capital_simulations').select('principal,currency,advisor_present,results,created_at').eq('id',id).maybeSingle();
  if(error||!simulation) return new Response('Not found',{status:404});
  const r=simulation.results as Record<string,unknown>; const doc=await PDFDocument.create();
  const page=doc.addPage([595.28,841.89]); const font=await doc.embedFont(StandardFonts.Helvetica); const bold=await doc.embedFont(StandardFonts.HelveticaBold);
  const draw=(text:string,y:number,strong=false,size=12)=>page.drawText(text,{x:56,y,size,font:strong?bold:font,color:rgb(0.08,0.11,0.16)});
  page.drawRectangle({x:0,y:760,width:595.28,height:81.89,color:rgb(0.07,0.09,0.13)});
  page.drawText('BREICORP',{x:56,y:800,size:18,font:bold,color:rgb(1,1,1)});
  page.drawText('Propuesta de simulación',{x:56,y:778,size:11,font,color:rgb(.86,.88,.92)});
  draw(perspective==='borrower'?'Resumen para prestatario':perspective==='investor'?'Resumen para inversionista':'Desglose interno de la operación',716,true,17);
  draw(`Principal: ${money(simulation.principal,simulation.currency)}`,676,true,14);
  draw(`Interés mensual del préstamo: ${money(r.monthly_interest,simulation.currency)}`,643);
  if(perspective==='borrower'){
    draw(`Gasto de colocación: ${money(r.placement_fee,simulation.currency)}`,610);
    draw(`Gasto notarial estimado: ${money(r.notary_fee,simulation.currency)}`,577);
  } else if(perspective==='investor'){
    draw(`Interés mensual estimado al inversionista: ${money(r.investor_interest,simulation.currency)}`,610);
  } else {
    draw(`Interés mensual de inversionista: ${money(r.investor_interest,simulation.currency)}`,610);
    draw(`Margen mensual de Breicorp: ${money(r.company_interest,simulation.currency)}`,577);
    draw(`Comisión de colocación: ${money(r.placement_fee,simulation.currency)}`,544);
    draw(`Comisión asesor: ${money(r.advisor_commission,simulation.currency)}`,511);
    draw(`Comisión retenida por Breicorp: ${money(r.company_commission,simulation.currency)}`,478);
    draw(`Gasto notarial estimado: ${money(r.notary_fee,simulation.currency)}`,445);
  }
  draw(`Tarifa vigente desde ${String(r.tariff_valid_from)}${r.tariff_valid_until?` hasta ${String(r.tariff_valid_until)}`:''}`,390);
  draw(`Generado ${new Date(simulation.created_at).toLocaleString('es-PE')}`,365);
  page.drawText('Estimación no contractual; la operación depende de evaluación y aprobación.',{x:56,y:80,size:9,font,color:rgb(.35,.38,.42)});
  const bytes=await doc.save();
  return new Response(new Uint8Array(bytes),{headers:{'Content-Type':'application/pdf','Content-Disposition':`attachment; filename="propuesta-${perspective}.pdf"`,'Cache-Control':'private, no-store'}});
}
