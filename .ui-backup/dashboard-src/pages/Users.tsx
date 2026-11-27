import { useState } from 'react';
import { api } from '../lib/api';
import { fmtDate, useApi } from '../lib/hooks';
import { Badge, Empty, ErrorBox, PageHeader } from '../components/ui';
import { cityName, useLang } from '../lib/i18n';

interface User {
  id: string;
  display_name: string | null;
  phone: string | null;
  city: string | null;
  role: 'user' | 'admin';
  is_blocked: boolean;
  created_at: string;
  report_count: number;
}

export default function UsersPage() {
  const [q, setQ] = useState('');
  const [query, setQuery] = useState('');
  const [blocked, setBlocked] = useState('');
  const qs = new URLSearchParams({ ...(query && { q: query }), ...(blocked && { blocked }) });
  const { data, error, loading, reload } = useApi<User[]>(`/admin/users?${qs}`);
  const [actionError, setActionError] = useState<string | null>(null);
  const { t } = useLang();

  async function update(id: string, body: Partial<Pick<User, 'is_blocked' | 'role'>>) {
    setActionError(null);
    try {
      await api(`/admin/users/${id}`, { method: 'PATCH', body });
      await reload();
    } catch (e) {
      setActionError(e instanceof Error ? e.message : String(e));
    }
  }

  return (
    <>
      <PageHeader title={t('Users')} subtitle={data ? t('{n} user(s)', { n: data.length }) : undefined} />
      <div className="mb-4 flex flex-wrap gap-2">
        <form
          className="flex gap-2"
          onSubmit={(e) => {
            e.preventDefault();
            setQuery(q);
          }}
        >
          <input className="input w-64" placeholder={t('Name, phone or city')} value={q} onChange={(e) => setQ(e.target.value)} />
          <button className="btn-ghost">{t('Search')}</button>
        </form>
        <select className="input w-auto" value={blocked} onChange={(e) => setBlocked(e.target.value)}>
          <option value="">{t('All users')}</option>
          <option value="true">{t('Blocked')}</option>
          <option value="false">{t('Active')}</option>
        </select>
      </div>
      <ErrorBox error={error ?? actionError} />
      <div className="card overflow-x-auto">
        <table className="w-full">
          <thead className="border-b bg-slate-50">
            <tr>
              <th className="th">{t('Name')}</th>
              <th className="th">{t('Phone')}</th>
              <th className="th">{t('City')}</th>
              <th className="th text-end">{t('Reports')}</th>
              <th className="th">{t('Role')}</th>
              <th className="th">{t('Joined')}</th>
              <th className="th" />
            </tr>
          </thead>
          <tbody className="divide-y">
            {data?.map((u) => (
              <tr key={u.id}>
                <td className="td font-medium">
                  {u.display_name ?? <span className="text-slate-400">{t('(no name)')}</span>} {u.is_blocked && <Badge value="blocked" />}
                </td>
                <td className="td tabular-nums" dir="ltr">{u.phone ?? '—'}</td>
                <td className="td">{cityName(u.city) || '—'}</td>
                <td className="td text-end tabular-nums">{u.report_count}</td>
                <td className="td">
                  <Badge value={u.role} />
                </td>
                <td className="td whitespace-nowrap text-slate-500">{fmtDate(u.created_at)}</td>
                <td className="td whitespace-nowrap text-end">
                  {u.is_blocked ? (
                    <button className="btn-ghost" onClick={() => update(u.id, { is_blocked: false })}>
                      {t('Unblock')}
                    </button>
                  ) : (
                    <button
                      className="btn-danger"
                      onClick={() => confirm(t('Block {name}? Their published reports will be hidden.', { name: u.display_name ?? t('this user') })) && update(u.id, { is_blocked: true })}
                    >
                      {t('Block')}
                    </button>
                  )}{' '}
                  <button
                    className="btn-ghost"
                    onClick={() =>
                      confirm(t(u.role === 'admin' ? 'Remove administrator rights?' : 'Grant administrator rights?')) &&
                      update(u.id, { role: u.role === 'admin' ? 'user' : 'admin' })
                    }
                  >
                    {t(u.role === 'admin' ? 'Make user' : 'Make admin')}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!loading && data?.length === 0 && <Empty>{t('No users found.')}</Empty>}
      </div>
    </>
  );
}
