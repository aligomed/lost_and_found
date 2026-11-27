import { useState } from 'react';
import { api } from '../lib/api';
import { fmtDateTime, useApi } from '../lib/hooks';
import { Badge, Empty, ErrorBox, PageHeader } from '../components/ui';
import { useLang } from '../lib/i18n';

interface Claim {
  id: string;
  found_report_id: string;
  found_title?: string;
  claimant_id: string;
  answer: string;
  status: string;
  decision_note: string | null;
  verification_secret: string | null;
  created_at: string;
}

/** Admins can see claims next to the finder's confidential details and step in when needed. */
export default function ClaimsPage() {
  const { data, error, loading, reload } = useApi<Claim[]>('/admin/claims');
  const [actionError, setActionError] = useState<string | null>(null);
  const { t } = useLang();

  async function decide(id: string, decision: 'approve' | 'reject') {
    const note = decision === 'reject' ? prompt(t('Reason (shown to the claimant):')) ?? undefined : undefined;
    setActionError(null);
    try {
      await api(`/claims/${id}/decision`, { method: 'POST', body: { decision, note } });
      await reload();
    } catch (e) {
      setActionError(e instanceof Error ? e.message : String(e));
    }
  }

  return (
    <>
      <PageHeader title={t('Ownership claims')} subtitle={t("Claimants' answers compared with the finders' confidential verification details")} />
      <ErrorBox error={error ?? actionError} />
      <div className="card overflow-x-auto">
        <table className="w-full">
          <thead className="border-b bg-slate-50">
            <tr>
              <th className="th">{t('Item')}</th>
              <th className="th">{t("Claimant's answer")}</th>
              <th className="th">{t("Finder's secret")}</th>
              <th className="th">{t('Status')}</th>
              <th className="th">{t('Date')}</th>
              <th className="th" />
            </tr>
          </thead>
          <tbody className="divide-y">
            {data?.map((c) => (
              <tr key={c.id}>
                <td className="td font-medium">{c.found_title ?? '—'}</td>
                <td className="td max-w-xs">{c.answer}</td>
                <td className="td max-w-xs text-slate-600">{c.verification_secret ?? <span className="text-slate-400">{t('(none set)')}</span>}</td>
                <td className="td">
                  <Badge value={c.status} />
                  {c.decision_note && <div className="mt-1 text-xs text-slate-500">{c.decision_note}</div>}
                </td>
                <td className="td whitespace-nowrap text-slate-500">{fmtDateTime(c.created_at)}</td>
                <td className="td whitespace-nowrap">
                  {c.status === 'pending' && (
                    <>
                      <button className="btn-success" onClick={() => decide(c.id, 'approve')}>
                        {t('Approve')}
                      </button>{' '}
                      <button className="btn-ghost" onClick={() => decide(c.id, 'reject')}>
                        {t('Reject')}
                      </button>
                    </>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!loading && data?.length === 0 && <Empty>{t('No claims yet.')}</Empty>}
      </div>
    </>
  );
}
