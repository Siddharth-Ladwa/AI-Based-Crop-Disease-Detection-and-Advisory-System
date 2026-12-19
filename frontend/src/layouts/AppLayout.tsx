import React, { useState } from 'react';
import { Link, NavLink, Outlet, useNavigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import {
  LayoutDashboard,
  ScanLine,
  Tractor,
  Activity,
  BookOpen,
  Bot,
  CloudSun,
  Calculator,
  CalendarDays,
  History,
  TrendingUp,
  Users,
  ShieldCheck,
  Stethoscope,
  Bell,
  Settings,
  LogOut,
  Menu,
  X,
  Globe,
  Leaf,
  Wifi,
  WifiOff,
  Search,
} from 'lucide-react';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';

export const AppLayout: React.FC = () => {
  const { user, logout, hasRole } = useAuth();
  const { lang, toggleLang, t } = useLang();
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [searchQ, setSearchQ] = useState('');
  const navigate = useNavigate();

  const healthQuery = useQuery({
    queryKey: ['backend-health'],
    queryFn: async () => (await api.get('/health')).data,
    refetchInterval: 30000,
    retry: 1,
  });

  const isOnline = healthQuery.data?.status === 'healthy' && healthQuery.data?.model_loaded;

  const navItems = [
    { to: '/dashboard', label: t('nav_overview'), icon: LayoutDashboard },
    { to: '/scanner', label: t('nav_scanner'), icon: ScanLine },
    { to: '/farms', label: t('nav_farms'), icon: Tractor },
    { to: '/health', label: t('nav_health'), icon: Activity },
    { to: '/library', label: t('nav_library'), icon: BookOpen },
    { to: '/assistant', label: t('nav_assistant'), icon: Bot },
    { to: '/weather', label: t('nav_weather'), icon: CloudSun },
    { to: '/calculator', label: t('nav_calculator'), icon: Calculator },
    { to: '/calendar', label: t('nav_calendar'), icon: CalendarDays },
    { to: '/history', label: t('nav_history'), icon: History },
    { to: '/market', label: t('nav_market'), icon: TrendingUp },
    { to: '/community', label: t('nav_community'), icon: Users },
    { to: '/notifications', label: t('nav_notifications'), icon: Bell },
    { to: '/settings', label: t('nav_settings'), icon: Settings },
  ];

  if (hasRole('expert', 'admin')) {
    navItems.push({ to: '/expert', label: t('nav_expert'), icon: Stethoscope });
  }
  if (hasRole('admin')) {
    navItems.push({ to: '/admin', label: t('nav_admin'), icon: ShieldCheck });
  }

  const handleSearch = (e: React.FormEvent) => {
    e.preventDefault();
    if (searchQ.trim()) navigate(`/library?q=${encodeURIComponent(searchQ.trim())}`);
  };

  return (
    <div className="min-h-screen bg-agrobg flex">
      {/* Desktop Sidebar */}
      <aside className="hidden lg:flex lg:flex-col lg:w-64 bg-white border-r border-[#E4EBE5] sticky top-0 h-screen">
        <Link to="/dashboard" className="flex items-center gap-2.5 px-5 py-5 border-b border-[#EDF2EE]">
          <div className="w-9 h-9 rounded-xl bg-forest text-white flex items-center justify-center shadow-sm">
            <Leaf className="w-5 h-5" />
          </div>
          <div>
            <p className="font-extrabold text-forest leading-none tracking-tight">{t('brand')}</p>
            <p className="text-[11px] text-muted mt-0.5">{lang === 'kn' ? 'ಕೃಷಿ AI ವೇದಿಕೆ' : 'Agri Intelligence'}</p>
          </div>
        </Link>

        <nav className="flex-1 overflow-y-auto px-3 py-4 space-y-1">
          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  `flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition ${
                    isActive
                      ? 'bg-forest text-white shadow-sm'
                      : 'text-[#394A40] hover:bg-forest-50 hover:text-forest'
                  }`
                }
              >
                <Icon className="w-4 h-4 shrink-0" />
                <span className="truncate">{item.label}</span>
              </NavLink>
            );
          })}
        </nav>

        <div className="p-3 border-t border-[#EDF2EE]">
          {user ? (
            <button
              onClick={async () => {
                await logout();
                navigate('/');
              }}
              className="w-full flex items-center gap-2.5 px-3 py-2 rounded-xl text-sm font-medium text-red-700 hover:bg-red-50 transition"
            >
              <LogOut className="w-4 h-4" />
              {t('logout')}
            </button>
          ) : (
            <Link to="/login" className="agro-btn-primary w-full text-sm">
              {t('login')}
            </Link>
          )}
        </div>
      </aside>

      {/* Mobile Drawer */}
      {sidebarOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          <div className="fixed inset-0 bg-black/40" onClick={() => setSidebarOpen(false)} />
          <aside className="relative w-72 max-w-[82vw] bg-white h-full flex flex-col shadow-xl z-10">
            <div className="flex items-center justify-between px-4 py-4 border-b">
              <div className="flex items-center gap-2">
                <div className="w-8 h-8 rounded-lg bg-forest text-white flex items-center justify-center">
                  <Leaf className="w-4 h-4" />
                </div>
                <span className="font-bold text-forest">{t('brand')}</span>
              </div>
              <button onClick={() => setSidebarOpen(false)} className="p-1.5 rounded-lg hover:bg-slate-100">
                <X className="w-5 h-5" />
              </button>
            </div>
            <nav className="flex-1 overflow-y-auto p-3 space-y-1">
              {navItems.map((item) => {
                const Icon = item.icon;
                return (
                  <NavLink
                    key={item.to}
                    to={item.to}
                    onClick={() => setSidebarOpen(false)}
                    className={({ isActive }) =>
                      `flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium ${
                        isActive ? 'bg-forest text-white' : 'text-[#394A40] hover:bg-forest-50'
                      }`
                    }
                  >
                    <Icon className="w-4 h-4" />
                    {item.label}
                  </NavLink>
                );
              })}
            </nav>
          </aside>
        </div>
      )}

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0">
        <header className="sticky top-0 z-30 bg-white/90 backdrop-blur border-b border-[#E5ECE6] px-4 sm:px-6 h-16 flex items-center justify-between gap-3">
          <div className="flex items-center gap-3 min-w-0 flex-1">
            <button onClick={() => setSidebarOpen(true)} className="lg:hidden p-2 rounded-xl hover:bg-forest-50 text-forest">
              <Menu className="w-5 h-5" />
            </button>
            <form onSubmit={handleSearch} className="hidden sm:flex items-center gap-2 bg-agrobg border border-[#DCE5DD] rounded-xl px-3 py-1.5 w-full max-w-md">
              <Search className="w-4 h-4 text-muted shrink-0" />
              <input
                value={searchQ}
                onChange={(e) => setSearchQ(e.target.value)}
                placeholder={t('search_placeholder')}
                className="bg-transparent text-sm w-full focus:outline-none"
              />
            </form>
          </div>

          <div className="flex items-center gap-2 sm:gap-3 shrink-0">
            <span
              className={`hidden md:inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold border ${
                isOnline ? 'bg-emerald-50 text-emerald-800 border-emerald-200' : 'bg-amber-50 text-amber-800 border-amber-200'
              }`}
            >
              {isOnline ? <Wifi className="w-3.5 h-3.5" /> : <WifiOff className="w-3.5 h-3.5" />}
              {isOnline ? t('ai_online') : t('ai_offline')}
            </span>

            <button
              onClick={toggleLang}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-forest-50 text-forest text-xs font-semibold border border-forest-100 hover:bg-forest-100 transition"
            >
              <Globe className="w-3.5 h-3.5" />
              {lang === 'en' ? 'ಕನ್ನಡ' : 'English'}
            </button>

            <Link to="/scanner" className="hidden sm:inline-flex agro-btn-primary py-1.5 px-3.5 text-xs">
              <ScanLine className="w-3.5 h-3.5" />
              {t('quick_scan')}
            </Link>

            <Link
              to="/settings"
              className="w-9 h-9 rounded-full bg-forest text-white flex items-center justify-center text-xs font-bold"
              title={user?.full_name || 'Guest'}
            >
              {user ? user.full_name.slice(0, 1).toUpperCase() : 'G'}
            </Link>
          </div>
        </header>

        <main className="flex-1 p-4 sm:p-6 lg:p-8 pb-24 lg:pb-10 max-w-[1380px] w-full mx-auto">
          <Outlet />
        </main>

        {/* Mobile Bottom Nav */}
        <nav className="lg:hidden fixed bottom-0 inset-x-0 z-30 bg-white border-t border-[#E4EBE5] flex items-center justify-around h-16 px-2">
          {[
            { to: '/dashboard', label: lang === 'kn' ? 'ಹೋಮ್' : 'Home', icon: LayoutDashboard },
            { to: '/scanner', label: lang === 'kn' ? 'ಸ್ಕ್ಯಾನ್' : 'Scan', icon: ScanLine },
            { to: '/farms', label: lang === 'kn' ? 'ಜಮೀನು' : 'Farms', icon: Tractor },
            { to: '/assistant', label: lang === 'kn' ? 'ಸಲಹೆ' : 'Advice', icon: Bot },
          ].map((item) => {
            const Icon = item.icon;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  `flex flex-col items-center justify-center gap-0.5 text-[11px] font-medium px-3 py-1 rounded-xl ${
                    isActive ? 'text-forest bg-forest-50' : 'text-muted'
                  }`
                }
              >
                <Icon className="w-5 h-5" />
                {item.label}
              </NavLink>
            );
          })}
        </nav>
      </div>
    </div>
  );
};
