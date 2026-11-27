import { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Flag } from 'lucide-react';
import { api, type Report } from '../lib/api';
import { fmtDate, fmtDateTime, useApi } from '../lib/hooks';
import { Badge, Drawer, Empty, ErrorBox, PageHeader, ScoreBar } from '../components/ui';
import { categoryName, cityName, useLang, valueLabel } from '../lib/i18n';

const STATUSES = ['pending', 'approved', 'matched', 'returned', 'rejected', 'closed'];

interface ReportDetail extends Report {
  rejection_reason: string | null;
  ai_error: string | null;
  flags: { id: string; reason: string; status: string; created_at: string }[];
  matches: { id: string; lost_report_id: string; found_report_id: string; score: number; ai_score: number | null; reasons: string; status: string }[];
}

export default function ReportsPage() {
  const [params, setParams] = useSearchParams();
  const status = params.get('status') ?? 'pending';
  const type = params.get('type') ?? '';
  const [q, setQ] = useState(params.get('q') ?? '');
  const [selected, setSelected] = useState<string | null>(null);
  const { t } = useLang();

  const qs = new URLSearchParams({ limit: '100', ...(status !== 'all' && { status }), ...(type && { type }), ...(params.get('q') && { q: params.get('q')! }) });
  const { data, error, loading, reload } = useApi<{ items: (Report & { open_flags: number })[]; total: number }>(`/admin/reports?${qs}`);

  const setParam = (k: string, v: string) => {
    const next = new URLSearchParams(params);
    if (v) next.set(k, v);
    else next.delete(k);
    setParams(next);
  };

  return (
    <>
      <PageHeader title={t('Reports')} subtitle={data ? t('{n} report(s)', { n: data.total }) : undefined} />

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <div className="flex flex-wrap gap-1 rounded-lg bg-slate-200/60 p-1">
          {['pending', ...STATUSES.slice(1), 'all'].map((s) => (
            <button
              key={s}
              onClick={() => setParam('status', s)}
              className={`rounded-md px-3 py-1 text-sm capitalize ${status === s ? 'bg-white font-medium shadow-sm' : 'text-slate-600'}`}
            >
              {valueLabel(s)}
            </button>
          ))}
        </div>
        <select className="input w-auto" value={type} onChange={(e) => setParam('type', e.target.value)}>
          <option value="">{t('Lost & found')}</option>
          <option value="lost">{t('Lost only')}</option>
          <option value="found">{t('Found only')}</option>
        </select>
        <form
          className="flex gap-2"
          onSubmit={(e) => {
            e.preventDefault();
            setParam('q', q);
          }}
        >
          <input className="input w-56" placeholder={t('Search title / description')} value={q} onChange={(e) => setQ(e.target.value)} />
          <button className="btn-ghost">{t('Search')}</button>
        </form>
      </div>

      <ErrorBox error={error} />
      <div className="card overflow-x-auto">
        <table className="w-full">
          <thead className="border-b bg-slate-50">
            <tr>
              <th className="th">{t('Item')}</th>
              <th className="th">{t('Type')}</th>
              <th className="th">{t('Category')}</th>
              <th className="th">{t('City')}</th>
              <th className="th">{t('Date')}</th>
              <th className="th">{t('AI')}</th>
              <th className="th">{t('Status')}</th>
              <th className="th">{t('Submitted')}</th>
            </tr>
          </thead>
          <tbody className="divide-y">
            {data?.items.map((r) => (
              <tr key={r.id} className="cursor-pointer hover:bg-slate-50" onClick={() => setSelected(r.id)}>
                <td className="td">
                  <div className="flex items-center gap-3">
                    {r.photo_urls[0] ? (
                      <img src={r.photo_urls[0]} alt="" className="h-10 w-10 rounded object-cover" />
                    ) : (
                      <div className="grid h-10 w-10 place-items-center rounded bg-slate-100 text-slate-400">—</div>
                    )}
                    <div>
                      <div className="font-medium">{r.title}</div>
                      <div className="text-xs text-slate-500">{t('by {name}', { name: r.owner.display_name ?? t('User') })}</div>
                    </div>
                    {r.open_flags > 0 && <Badge value="open"><Flag size={12} className="inline" aria-hidden /> {r.open_flags}</Badge>}
                  </div>
                </td>
                <td className="td">
                  <Badge value={r.type} />
                </td>
                <td className="td">{categoryName(r.category)}</td>
                <td className="td">{cityName(r.city) || '—'}</td>
                <td className="td whitespace-nowrap">{fmtDate(r.event_date)}</td>
                <td className="td">
                  <Badge value={r.ai_status} />
                </td>
                <td className="td">
                  <Badge value={r.status} />
                </td>
                <td className="td whitespace-nowrap text-slate-500">{fmtDateTime(r.created_at)}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {!loading && data?.items.length === 0 && <Empty>{t('No reports here.')}</Empty>}
        {loading && <Empty>{t('Loading…')}</Empty>}
      </div>

      <ReportDrawer id={selected} onClose={() => setSelected(null)} onChanged={reload} />
    </>
  );
}

function ReportDrawer({ id, onClose, onChanged }: { id: string | null; onClose: () => void; onChanged: () => void }) {
  const { data: r, error, reload } = useApi<ReportDetail>(id ? `/admin/reports/${id}` : null);
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);
  const { t } = useLang();

  async function act(fn: () => Promise<unknown>) {
    setBusy(true);
    setActionError(null);
    try {
      await fn();
      await reload();
      onChanged();
    } catch (e) {
      setActionError(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(false);
    }
  }

  return (
    <Drawer open={Boolean(id)} onClose={onClose} title={r?.title ?? t('Report')}>
      <ErrorBox error={error ?? actionError} />
      {r && r.id === id && (
        <div className="space-y-5">
          <div className="flex flex-wrap gap-2">
            <Badge value={r.type} />
            <Badge value={r.status} />
            <span className="text-sm text-slate-500">
              {categoryName(r.category)} · {fmtDate(r.event_date)} · {cityName(r.city) || t('no city')} {r.address_text ? `· ${r.address_text}` : ''}
            </span>
          </div>

          {r.photo_urls.length > 0 && (
            <div className="grid grid-cols-3 gap-2">
              {r.photo_urls.map((u) => (
                <a key={u} href={u} target="_blank" rel="noreferrer">
                  <img src={u} alt="" className="aspect-square w-full rounded-lg object-cover" />
                </a>
              ))}
            </div>
          )}

          <div>
            <h3 className="mb-1 text-sm font-semibold text-slate-500">{t('Description')}</h3>
            <p className="whitespace-pre-wrap text-sm">{r.description || '—'}</p>
            <p className="mt-2 text-sm text-slate-600">
              {t('Colour: {color} · Brand: {brand} · Reported by {name}', { color: r.color ?? '—', brand: r.brand ?? '—', name: r.owner.display_name ?? t('User') })}
            </p>
          </div>

          <div className="rounded-lg border border-violet-200 bg-violet-50/60 p-3">
            <h3 className="mb-2 text-sm font-semibold text-violet-900">
              {t('AI analysis (Claude Haiku)')} <Badge value={r.ai_status} />
            </h3>
            {r.ai_attributes ? (
              <div className="space-y-1 text-sm">
                <p dir="ltr" className="text-left">{r.ai_attributes.summary_en}</p>
                <p dir="rtl" className="text-right">
                  {r.ai_attributes.summary_ar}
                </p>
                <p className="text-slate-600">
                  {t('Item: {item} · Colours: {colors} · Brand: {brand} · Model: {model}', {
                    item: r.ai_attributes.item_type,
                    colors: r.ai_attributes.colors.join(', ') || '—',
                    brand: r.ai_attributes.brand ?? '—',
                    model: r.ai_attributes.model ?? '—',
                  })}
                </p>
                {r.ai_attributes.distinguishing_marks?.length ? <p className="text-slate-600">{t('Marks: {marks}', { marks: r.ai_attributes.distinguishing_marks.join('; ') })}</p> : null}
                <p className="text-slate-600">{t('Keywords: {keywords}', { keywords: [...(r.ai_attributes.keywords_en ?? []), ...(r.ai_attributes.keywords_ar ?? [])].join(', ') })}</p>
                {r.ai_attributes.contains_sensitive_document && (
                  <p className="font-medium text-red-700">{t('⚠ The photo may show a sensitive document — consider rejecting or asking the user to re-upload.')}</p>
                )}
              </div>
            ) : (
              <p className="text-sm text-slate-600">{r.ai_error ?? t('Not analysed yet.')}</p>
            )}
            <button className="btn-ghost mt-3" disabled={busy} onClick={() => act(() => api(`/admin/reports/${r.id}/rematch`, { method: 'POST' }))}>
              {t('Re-run analysis & matching')}
            </button>
          </div>

          {r.matches.length > 0 && (
            <div>
              <h3 className="mb-2 text-sm font-semibold text-slate-500">{t('Proposed matches')}</h3>
              <ul className="space-y-2">
                {r.matches.map((m) => (
                  <li key={m.id} className="rounded-md border p-2 text-sm">
                    <div className="flex items-center justify-between">
                      <ScoreBar score={Number(m.score)} />
                      <Badge value={m.status} />
                    </div>
                    <p className="mt-1 text-slate-600">{m.reasons}</p>
                  </li>
                ))}
              </ul>
            </div>
          )}

          {r.flags.length > 0 && (
            <div>
              <h3 className="mb-2 text-sm font-semibold text-slate-500">{t('User flags')}</h3>
              <ul className="space-y-1 text-sm">
                {r.flags.map((f) => (
                  <li key={f.id}>
                    <Badge value={f.status} /> {f.reason} <span className="text-slate-400">· {fmtDateTime(f.created_at)}</span>
                  </li>
                ))}
              </ul>
            </div>
          )}

          {r.rejection_reason && <p className="text-sm text-red-700">{t('Rejection reason: {reason}', { reason: r.rejection_reason })}</p>}

          <div className="space-y-2 border-t pt-4">
            <h3 className="text-sm font-semibold">{t('Moderation')}</h3>
            <div className="flex flex-wrap gap-2">
              {r.status !== 'approved' && r.status !== 'matched' && (
                <button className="btn-success" disabled={busy} onClick={() => act(() => api(`/admin/reports/${r.id}/review`, { method: 'POST', body: { decision: 'approve' } }))}>
                  {t('Approve & publish')}
                </button>
              )}
              {r.status !== 'rejected' && (
                <>
                  <input className="input max-w-xs" placeholder={t('Reason for rejection')} value={reason} onChange={(e) => setReason(e.target.value)} />
                  <button
                    className="btn-danger"
                    disabled={busy || reason.trim().length < 3}
                    onClick={() => act(() => api(`/admin/reports/${r.id}/review`, { method: 'POST', body: { decision: 'reject', reason } }))}
                  >
                    {t('Reject')}
                  </button>
                </>
              )}
              <button
                className="btn-ghost text-red-700"
                disabled={busy}
                onClick={() => {
                  if (confirm(t('Delete this report permanently? This cannot be undone.'))) {
                    void act(() => api(`/reports/${r.id}`, { method: 'DELETE' })).then(onClose);
                  }
                }}
              >
                {t('Delete')}
              </button>
            </div>
          </div>
        </div>
      )}
    </Drawer>
  );
}
