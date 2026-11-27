import { useState } from 'react';
import { api, type Report } from '../lib/api';
import { fmtDateTime, useApi } from '../lib/hooks';
import { Badge, Empty, ErrorBox, PageHeader } from '../components/ui';
import { useLang } from '../lib/i18n';

interface Flag {
  id: string;
  report_id: string;
  reason: string;
  status: string;
  created_at: string;
  report: Report | null;
}

export default function FlagsPage() {
  const [status, setStatus] = useState('open');
  const { data, error, loading, reload } = useApi<Flag[]>(`/admin/flags?status=${status}`);
  const [actionError, setActionError] = useState<string | null>(null);
  const { t } = useLang();

  async function act(id: string, action: 'dismiss' | 'remove_report') {
    setActionError(null);
    try {
      await api(`/admin/flags/${id}`, { method: 'POST', body: { action } });
      await reload();
    } catch (e) {
      setActionError(e instanceof Error ? e.message : String(e));
    }
  }

  return (
    <>
      <PageHeader
        title={t('Flagged content')}
        subtitle={t('Reports that users marked as suspicious, fake or abusive')}
        actions={
          <select className="input w-auto" value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="open">{t('Open')}</option>
            <option value="resolved">{t('Resolved')}</option>
            <option value="dismissed">{t('Dismissed')}</option>
          </select>
        }
      />
      <ErrorBox error={error ?? actionError} />
      <div className="space-y-3">
        {data?.map((f) => (
          <div key={f.id} className="card flex flex-wrap items-start gap-4 p-4">
            {f.report?.photo_urls[0] && <img src={f.report.photo_urls[0]} alt="" className="h-20 w-20 rounded-lg object-cover" />}
            <div className="min-w-0 flex-1">
              <div className="flex flex-wrap items-center gap-2">
                <span className="font-semibold">{f.report?.title ?? t('(deleted report)')}</span>
                {f.report && <Badge value={f.report.type} />}
                {f.report && <Badge value={f.report.status} />}
              </div>
              <p className="mt-1 text-sm text-slate-600">{f.report?.description}</p>
              <p className="mt-2 text-sm">
                <span className="font-medium text-red-700">{t('Flag reason:')}</span> {f.reason}
              </p>
              <p className="text-xs text-slate-400">{fmtDateTime(f.created_at)}</p>
            </div>
            {f.status === 'open' && (
              <div className="flex gap-2">
                <button className="btn-ghost" onClick={() => act(f.id, 'dismiss')}>
                  {t('Dismiss')}
                </button>
                <button className="btn-danger" onClick={() => confirm(t('Remove this report from the platform?')) && act(f.id, 'remove_report')}>
                  {t('Remove report')}
                </button>
              </div>
            )}
          </div>
        ))}
        {!loading && data?.length === 0 && (
          <div className="card">
            <Empty>{t('Nothing to review.')}</Empty>
          </div>
        )}
      </div>
    </>
  );
}
