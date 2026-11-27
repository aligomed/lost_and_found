import { NavLink, Navigate, Route, Routes } from 'react-router-dom';
import { Flag, FileText, GitCompareArrows, LayoutDashboard, LogOut, Map as MapIcon, ScanSearch, ShieldCheck, Users, type LucideIcon } from 'lucide-react';
import { useAuth } from './lib/auth';
import { LanguageToggle, useLang } from './lib/i18n';
import LoginPage from './pages/Login';
import OverviewPage from './pages/Overview';
import ReportsPage from './pages/Reports';
import MapPage from './pages/MapPage';
import UsersPage from './pages/Users';
import FlagsPage from './pages/Flags';
import MatchesPage from './pages/Matches';
import ClaimsPage from './pages/Claims';

const NAV: { to: string; label: string; icon: LucideIcon }[] = [
  { to: '/', label: 'Overview', icon: LayoutDashboard },
  { to: '/reports', label: 'Reports', icon: FileText },
  { to: '/map', label: 'Map', icon: MapIcon },
  { to: '/matches', label: 'AI matches', icon: GitCompareArrows },
  { to: '/claims', label: 'Claims', icon: ShieldCheck },
  { to: '/flags', label: 'Flagged content', icon: Flag },
  { to: '/users', label: 'Users', icon: Users },
];

function Brand() {
  const { t } = useLang();
  return (
    <div className="flex items-center gap-3">
      <div className="grid h-10 w-10 place-items-center rounded-xl bg-brand-500 text-white">
        <ScanSearch size={22} aria-hidden />
      </div>
      <div>
        <div className="font-bold leading-tight text-ink">{t('Lost & Found')}</div>
        <div className="text-xs text-slate-500">{t('Administration')}</div>
      </div>
    </div>
  );
}

export default function App() {
  const { session, me, loading, signOut } = useAuth();
  const { t } = useLang();

  if (loading) return <div className="grid h-screen place-items-center text-slate-500">{t('Loading…')}</div>;
  if (!session) return <LoginPage />;
  if (me?.role !== 'admin') {
    return (
      <div className="grid h-screen place-items-center p-4">
        <div className="card max-w-sm p-6 text-center">
          <div className="mx-auto mb-3 grid h-12 w-12 place-items-center rounded-full bg-red-50 text-red-700">
            <ShieldCheck size={24} aria-hidden />
          </div>
          <h1 className="mb-2 text-lg font-semibold">{t('Administrator access required')}</h1>
          <p className="mb-5 text-sm text-slate-500">{t('This account is not an administrator of the Lost & Found platform.')}</p>
          <div className="flex justify-center gap-2">
            <button className="btn-ghost" onClick={signOut}>
              <LogOut size={16} aria-hidden /> {t('Sign out')}
            </button>
            <LanguageToggle />
          </div>
        </div>
      </div>
    );
  }

  const name = me.display_name ?? session.user.email ?? session.user.phone ?? '';

  return (
    <div className="flex min-h-screen">
      <aside className="sticky top-0 hidden h-screen w-64 shrink-0 flex-col border-e border-slate-200 bg-white md:flex">
        <div className="px-5 py-5">
          <Brand />
        </div>
        <nav className="flex-1 space-y-1 px-3" aria-label={t('Administration')}>
          {NAV.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              end={to === '/'}
              className={({ isActive }) =>
                `flex min-h-10 items-center gap-3 rounded-lg px-3 text-sm transition-colors duration-150 ${
                  isActive ? 'bg-brand-50 font-semibold text-brand-700' : 'text-slate-600 hover:bg-slate-100 hover:text-ink'
                }`
              }
            >
              <Icon size={18} aria-hidden />
              {t(label)}
            </NavLink>
          ))}
        </nav>
        <div className="space-y-2 border-t border-slate-200 p-4 text-sm">
          <div className="flex items-center gap-2.5 pb-1">
            <div className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-slate-100 font-semibold text-slate-700">
              {name.slice(0, 1).toUpperCase()}
            </div>
            <div className="truncate font-medium text-slate-700">{name}</div>
          </div>
          <LanguageToggle className="btn-ghost w-full" />
          <button className="btn-ghost w-full" onClick={signOut}>
            <LogOut size={16} aria-hidden /> {t('Sign out')}
          </button>
        </div>
      </aside>

      <div className="min-w-0 flex-1">
        {/* Mobile top navigation */}
        <div className="border-b border-slate-200 bg-white md:hidden">
          <div className="flex items-center justify-between px-4 py-3">
            <Brand />
            <LanguageToggle />
          </div>
          <nav className="flex gap-1 overflow-x-auto px-2 pb-2" aria-label={t('Administration')}>
            {NAV.map(({ to, label, icon: Icon }) => (
              <NavLink
                key={to}
                to={to}
                end={to === '/'}
                className={({ isActive }) =>
                  `flex min-h-9 items-center gap-1.5 whitespace-nowrap rounded-lg px-3 text-sm ${isActive ? 'bg-brand-50 font-semibold text-brand-700' : 'text-slate-600'}`
                }
              >
                <Icon size={16} aria-hidden />
                {t(label)}
              </NavLink>
            ))}
          </nav>
        </div>
        <main className="mx-auto max-w-7xl p-4 md:p-8">
          <Routes>
            <Route path="/" element={<OverviewPage />} />
            <Route path="/reports" element={<ReportsPage />} />
            <Route path="/map" element={<MapPage />} />
            <Route path="/matches" element={<MatchesPage />} />
            <Route path="/claims" element={<ClaimsPage />} />
            <Route path="/flags" element={<FlagsPage />} />
            <Route path="/users" element={<UsersPage />} />
            <Route path="*" element={<Navigate to="/" />} />
          </Routes>
        </main>
      </div>
    </div>
  );
}
