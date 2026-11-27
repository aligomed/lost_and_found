import { useState, type FormEvent } from 'react';
import { ScanSearch } from 'lucide-react';
import { supabase } from '../lib/api';
import { LanguageToggle, useLang } from '../lib/i18n';

/** Administrators sign in with e-mail + password (accounts created by the project owner). */
export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const { t } = useLang();

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) setError(error.message);
    setBusy(false);
  }

  return (
    <div className="grid min-h-screen place-items-center bg-gradient-to-br from-brand-50 to-slate-100 p-4">
      <form onSubmit={submit} className="card w-full max-w-sm space-y-5 p-7 shadow-lg">
        <div className="flex justify-end">
          <LanguageToggle />
        </div>
        <div className="text-center">
          <div className="mx-auto mb-3 grid h-14 w-14 place-items-center rounded-2xl bg-brand-500 text-white">
            <ScanSearch size={28} aria-hidden />
          </div>
          <h1 className="text-xl font-bold text-ink">{t('Lost & Found')}</h1>
          <p className="text-sm text-slate-500">{t('Administrator sign in')}</p>
        </div>
        {error && (
          <div role="alert" className="rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-700">
            {error}
          </div>
        )}
        <label className="block text-sm">
          <span className="mb-1.5 block font-medium text-slate-700">{t('E-mail')}</span>
          <input className="input" dir="ltr" type="email" required value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="username" />
        </label>
        <label className="block text-sm">
          <span className="mb-1.5 block font-medium text-slate-700">{t('Password')}</span>
          <input
            className="input"
            type="password"
            required
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            autoComplete="current-password"
          />
        </label>
        <button className="btn-primary min-h-10 w-full" disabled={busy}>
          {t(busy ? 'Signing in…' : 'Sign in')}
        </button>
      </form>
    </div>
  );
}
