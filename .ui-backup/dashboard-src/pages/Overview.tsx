import { Bar, BarChart, CartesianGrid, Legend, Line, LineChart, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { Link } from 'react-router-dom';
import { CheckCircle2, Clock, FileText, Flag, GitCompareArrows, ShieldCheck, Users, type LucideIcon } from 'lucide-react';
import type { Stats } from '../lib/api';
import { useApi } from '../lib/hooks';
import { categoryName, cityName, useLang } from '../lib/i18n';
import { ErrorBox, PageHeader } from '../components/ui';

// Same lost / found colours as the mobile app (orange-700 / teal-700, both >= 4.5:1 on white).
const FOUND = '#0f766e';
const LOST = '#c2410c';
const GRID = '#e2e8f0';
const AXIS = { fontSize: 12, fill: '#475569' };

const TONES = {
  brand: 'bg-brand-50 text-brand-600',
  amber: 'bg-amber-50 text-amber-700',
  violet: 'bg-violet-50 text-violet-700',
  green: 'bg-emerald-50 text-emerald-700',
  red: 'bg-red-50 text-red-700',
  slate: 'bg-slate-100 text-slate-700',
};

function Tile({ label, value, hint, to, icon: Icon, tone = 'brand' }: { label: string; value: number | string; hint?: string; to?: string; icon: LucideIcon; tone?: keyof typeof TONES }) {
  const body = (
    <div className={`card h-full p-4 ${to ? 'transition-shadow duration-150 hover:shadow-md' : ''}`}>
      <div className="flex items-start justify-between gap-2">
        <div className="text-sm font-medium text-slate-500">{label}</div>
        <div className={`grid h-9 w-9 shrink-0 place-items-center rounded-lg ${TONES[tone]}`}>
          <Icon size={18} aria-hidden />
        </div>
      </div>
      <div className="mt-1 text-3xl font-bold tabular-nums text-ink">{value}</div>
      {hint && <div className="mt-1 text-xs text-slate-500">{hint}</div>}
    </div>
  );
  return to ? (
    <Link to={to} className="block rounded-2xl">
      {body}
    </Link>
  ) : (
    body
  );
}

export default function OverviewPage() {
  const { data: s, error } = useApi<Stats>('/admin/stats');
  const { t } = useLang();

  const recoveryRate = s && s.totals.lost ? Math.round((s.totals.returned / Math.max(1, s.totals.lost)) * 100) : 0;
  const days = (s?.by_day ?? []).map((d) => ({ ...d, label: d.day.slice(5) }));

  return (
    <>
      <PageHeader title={t('Overview')} subtitle={t('Platform activity across Libya')} />
      <ErrorBox error={error} />
      {s && (
        <>
          <div className="mb-6 grid grid-cols-2 gap-4 lg:grid-cols-4">
            <Tile label={t('Pending review')} value={s.totals.pending} hint={t('Reports waiting for approval')} to="/reports?status=pending" icon={Clock} tone="amber" />
            <Tile label={t('Total reports')} value={s.totals.reports} hint={t('{lost} lost · {found} found', { lost: s.totals.lost, found: s.totals.found })} icon={FileText} tone="slate" />
            <Tile label={t('AI matches')} value={s.matches} hint={t('{n} reports matched', { n: s.totals.matched })} to="/matches" icon={GitCompareArrows} tone="violet" />
            <Tile label={t('Items returned')} value={s.totals.returned} hint={t('{n}% of lost reports', { n: recoveryRate })} icon={CheckCircle2} tone="green" />
            <Tile label={t('Users')} value={s.users} hint={t('{n} blocked', { n: s.blocked })} to="/users" icon={Users} />
            <Tile label={t('Open flags')} value={s.open_flags} hint={t('Suspicious content reports')} to="/flags" icon={Flag} tone="red" />
            <Tile label={t('Pending claims')} value={s.pending_claims} hint={t('Ownership verifications')} to="/claims" icon={ShieldCheck} />
          </div>

          <div className="grid gap-6 lg:grid-cols-2">
            <section className="card p-4 lg:col-span-2">
              <h2 className="mb-3 font-semibold">{t('New reports — last 30 days')}</h2>
              <div className="h-64" dir="ltr">
                <ResponsiveContainer>
                  <LineChart data={days} margin={{ top: 8, right: 16, left: -16, bottom: 0 }}>
                    <CartesianGrid stroke={GRID} vertical={false} />
                    <XAxis dataKey="label" tick={AXIS} tickLine={false} axisLine={{ stroke: GRID }} interval={4} />
                    <YAxis tick={AXIS} tickLine={false} axisLine={false} allowDecimals={false} />
                    <Tooltip />
                    <Legend />
                    <Line type="monotone" dataKey="lost" name={t('Lost')} stroke={LOST} strokeWidth={2} dot={false} activeDot={{ r: 4 }} />
                    <Line type="monotone" dataKey="found" name={t('Found')} stroke={FOUND} strokeWidth={2} dot={false} activeDot={{ r: 4 }} />
                  </LineChart>
                </ResponsiveContainer>
              </div>
            </section>

            <section className="card p-4">
              <h2 className="mb-3 font-semibold">{t('Most frequently lost items')}</h2>
              <div className="h-72" dir="ltr">
                <ResponsiveContainer>
                  <BarChart data={s.by_category.map((c) => ({ ...c, category: categoryName(c.category) }))} layout="vertical" margin={{ top: 0, right: 16, left: 16, bottom: 0 }} barCategoryGap={4}>
                    <CartesianGrid stroke={GRID} horizontal={false} />
                    <XAxis type="number" tick={AXIS} tickLine={false} axisLine={false} allowDecimals={false} />
                    <YAxis type="category" dataKey="category" tick={AXIS} tickLine={false} axisLine={false} width={110} />
                    <Tooltip cursor={{ fill: '#f1f5f9' }} />
                    <Bar dataKey="lost" name={t('Lost reports')} fill={LOST} radius={[0, 4, 4, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              </div>
            </section>

            <section className="card p-4">
              <h2 className="mb-3 font-semibold">{t('Reports by city')}</h2>
              <div className="h-72" dir="ltr">
                <ResponsiveContainer>
                  <BarChart data={s.by_city.slice(0, 8).map((c) => ({ ...c, city: cityName(c.city) }))} margin={{ top: 0, right: 8, left: -16, bottom: 0 }} barGap={2}>
                    <CartesianGrid stroke={GRID} vertical={false} />
                    <XAxis dataKey="city" tick={AXIS} tickLine={false} axisLine={{ stroke: GRID }} />
                    <YAxis tick={AXIS} tickLine={false} axisLine={false} allowDecimals={false} />
                    <Tooltip cursor={{ fill: '#f1f5f9' }} />
                    <Legend />
                    <Bar dataKey="lost" name={t('Lost')} fill={LOST} radius={[4, 4, 0, 0]} />
                    <Bar dataKey="found" name={t('Found')} fill={FOUND} radius={[4, 4, 0, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              </div>
            </section>

            <section className="card overflow-x-auto lg:col-span-2">
              <table className="w-full">
                <thead className="border-b bg-slate-50">
                  <tr>
                    <th className="th">{t('City')}</th>
                    <th className="th text-end">{t('Lost')}</th>
                    <th className="th text-end">{t('Found')}</th>
                    <th className="th text-end">{t('Total')}</th>
                  </tr>
                </thead>
                <tbody className="divide-y">
                  {s.by_city.map((c) => (
                    <tr key={c.city}>
                      <td className="td">{cityName(c.city)}</td>
                      <td className="td text-end tabular-nums">{c.lost}</td>
                      <td className="td text-end tabular-nums">{c.found}</td>
                      <td className="td text-end font-medium tabular-nums">{c.count}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </section>
          </div>
        </>
      )}
    </>
  );
}
