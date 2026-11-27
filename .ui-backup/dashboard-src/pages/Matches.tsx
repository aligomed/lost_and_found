import type { Report } from '../lib/api';
import { fmtDateTime, useApi } from '../lib/hooks';
import { Badge, Empty, ErrorBox, PageHeader, ScoreBar } from '../components/ui';
import { cityName, useLang } from '../lib/i18n';

interface Match {
  id: string;
  score: number;
  filter_score: number;
  ai_score: number | null;
  distance_km: number | null;
  day_gap: number | null;
  reasons: string;
  status: string;
  created_at: string;
  lost?: Report;
  found?: Report;
}

function Side({ r, label }: { r?: Report; label: string }) {
  const { t } = useLang();
  if (!r) return <div className="flex-1 text-sm text-slate-400">{t('(deleted)')}</div>;
  return (
    <div className="flex min-w-0 flex-1 gap-3">
      {r.photo_urls[0] ? (
        <img src={r.photo_urls[0]} alt="" className="h-14 w-14 shrink-0 rounded object-cover" />
      ) : (
        <div className="h-14 w-14 shrink-0 rounded bg-slate-100" />
      )}
      <div className="min-w-0">
        <div className="text-xs uppercase text-slate-400">{label}</div>
        <div className="truncate font-medium">{r.title}</div>
        <div className="truncate text-xs text-slate-500">
          {cityName(r.city) || '—'} · {r.event_date} · {r.owner.display_name ?? t('User')}
        </div>
      </div>
    </div>
  );
}

export default function MatchesPage() {
  const { data, error, loading } = useApi<Match[]>('/admin/matches');
  const { t } = useLang();
  return (
    <>
      <PageHeader title={t('AI matches')} subtitle={t('Pairs proposed by the hybrid pipeline (filters + Claude Haiku). Users decide; this view is for oversight.')} />
      <ErrorBox error={error} />
      <div className="space-y-3">
        {data?.map((m) => (
          <div key={m.id} className="card p-4">
            <div className="flex flex-wrap items-center gap-4">
              <Side r={m.lost} label={t('Lost')} />
              <span className="text-slate-300">⇄</span>
              <Side r={m.found} label={t('Found')} />
              <div className="w-44 space-y-1">
                <ScoreBar score={Number(m.score)} />
                <div className="text-xs text-slate-500">
                  {t('AI {ai} · filters {filters}', { ai: m.ai_score == null ? '—' : Math.round(Number(m.ai_score)), filters: Math.round(Number(m.filter_score)) })}
                </div>
                <div className="text-xs text-slate-500">
                  {t('{km} km', { km: m.distance_km == null ? '?' : Number(m.distance_km).toFixed(1) })} · {t('{days} day(s)', { days: m.day_gap ?? '?' })}
                </div>
              </div>
              <Badge value={m.status} />
            </div>
            <p className="mt-2 text-sm text-slate-600">{m.reasons}</p>
            <p className="text-xs text-slate-400">{fmtDateTime(m.created_at)}</p>
          </div>
        ))}
        {!loading && data?.length === 0 && (
          <div className="card">
            <Empty>{t('No matches yet.')}</Empty>
          </div>
        )}
      </div>
    </>
  );
}
