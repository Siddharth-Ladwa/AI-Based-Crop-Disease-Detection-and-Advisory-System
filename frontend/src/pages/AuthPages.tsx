import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Leaf, Loader2 } from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { api } from '../services/api';

const loginSchema = z.object({
  email: z.string().email('Enter a valid email'),
  password: z.string().min(6, 'Password must be at least 6 characters'),
});

const registerSchema = z.object({
  full_name: z.string().min(2, 'Full name is required'),
  email: z.string().email('Enter a valid email'),
  password: z.string().min(6, 'Minimum 6 characters'),
  phone: z.string().optional(),
  district: z.string().default('bengaluru'),
});

const AuthShell: React.FC<{ title: string; subtitle: string; children: React.ReactNode }> = ({ title, subtitle, children }) => (
  <div className="min-h-screen bg-agrobg flex items-center justify-center p-4">
    <div className="w-full max-w-md agro-card p-7 sm:p-8 shadow-soft">
      <Link to="/" className="flex items-center gap-2 mb-6">
        <div className="w-9 h-9 rounded-xl bg-forest text-white flex items-center justify-center">
          <Leaf className="w-5 h-5" />
        </div>
        <span className="font-extrabold text-forest text-lg">KrishiRaksha</span>
      </Link>
      <h1 className="text-2xl font-bold text-ink">{title}</h1>
      <p className="text-sm text-muted mt-1 mb-6">{subtitle}</p>
      {children}
    </div>
  </div>
);

export const LoginPage: React.FC = () => {
  const { login } = useAuth();
  const { t } = useLang();
  const navigate = useNavigate();
  const [serverErr, setServerErr] = useState<string | null>(null);
  const { register, handleSubmit, formState: { errors, isSubmitting } } = useForm<z.infer<typeof loginSchema>>({
    resolver: zodResolver(loginSchema),
  });

  const onSubmit = async (vals: z.infer<typeof loginSchema>) => {
    setServerErr(null);
    try {
      await login(vals.email, vals.password);
      navigate('/dashboard');
    } catch (e: unknown) {
      const msg = (e as { response?: { data?: { message?: string } } })?.response?.data?.message || 'Login failed.';
      setServerErr(msg);
    }
  };

  return (
    <AuthShell title={t('login')} subtitle="Sign in to manage farms, crop health timelines, and scan history.">
      <form onSubmit={handleSubmit(onSubmit)} className="space-y-4">
        {serverErr && <div className="p-3 rounded-xl bg-red-50 border border-red-200 text-xs text-red-700">{serverErr}</div>}
        <div>
          <label className="block text-xs font-semibold text-ink mb-1">Email</label>
          <input className="agro-input" type="email" {...register('email')} placeholder="farmer@example.com" />
          {errors.email && <p className="text-xs text-red-600 mt-1">{errors.email.message}</p>}
        </div>
        <div>
          <label className="block text-xs font-semibold text-ink mb-1">Password</label>
          <input className="agro-input" type="password" {...register('password')} placeholder="••••••" />
          {errors.password && <p className="text-xs text-red-600 mt-1">{errors.password.message}</p>}
        </div>
        <button type="submit" disabled={isSubmitting} className="agro-btn-primary w-full py-3">
          {isSubmitting && <Loader2 className="w-4 h-4 animate-spin" />}
          {t('login')}
        </button>
      </form>
      <div className="flex items-center justify-between text-xs mt-5 text-muted">
        <Link to="/forgot-password" className="hover:text-forest">Forgot password?</Link>
        <Link to="/register" className="font-semibold text-forest hover:underline">{t('register')}</Link>
      </div>
    </AuthShell>
  );
};

export const RegisterPage: React.FC = () => {
  const { register: registerUser } = useAuth();
  const { lang, t } = useLang();
  const navigate = useNavigate();
  const [serverErr, setServerErr] = useState<string | null>(null);
  const { register, handleSubmit, formState: { errors, isSubmitting } } = useForm<z.infer<typeof registerSchema>>({
    resolver: zodResolver(registerSchema),
    defaultValues: { district: 'bengaluru' },
  });

  const onSubmit = async (vals: z.infer<typeof registerSchema>) => {
    setServerErr(null);
    try {
      await registerUser({ ...vals, language: lang });
      navigate('/dashboard');
    } catch (e: unknown) {
      const msg = (e as { response?: { data?: { message?: string } } })?.response?.data?.message || 'Registration failed.';
      setServerErr(msg);
    }
  };

  return (
    <AuthShell title={t('register')} subtitle="Create your farmer account backed by MySQL storage.">
      <form onSubmit={handleSubmit(onSubmit)} className="space-y-3.5">
        {serverErr && <div className="p-3 rounded-xl bg-red-50 border border-red-200 text-xs text-red-700">{serverErr}</div>}
        <div>
          <label className="block text-xs font-semibold text-ink mb-1">Full Name</label>
          <input className="agro-input" {...register('full_name')} placeholder="Ramesh Gowda" />
          {errors.full_name && <p className="text-xs text-red-600 mt-1">{errors.full_name.message}</p>}
        </div>
        <div>
          <label className="block text-xs font-semibold text-ink mb-1">Email</label>
          <input className="agro-input" type="email" {...register('email')} placeholder="ramesh@example.com" />
          {errors.email && <p className="text-xs text-red-600 mt-1">{errors.email.message}</p>}
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div>
            <label className="block text-xs font-semibold text-ink mb-1">Phone (Optional)</label>
            <input className="agro-input" {...register('phone')} placeholder="+91..." />
          </div>
          <div>
            <label className="block text-xs font-semibold text-ink mb-1">District</label>
            <select className="agro-input" {...register('district')}>
              <option value="bengaluru">Bengaluru</option>
              <option value="mysuru">Mysuru</option>
              <option value="mandya">Mandya</option>
              <option value="hassan">Hassan</option>
              <option value="shivamogga">Shivamogga</option>
              <option value="hubballi">Hubballi-Dharwad</option>
              <option value="belagavi">Belagavi</option>
              <option value="kalaburagi">Kalaburagi</option>
            </select>
          </div>
        </div>
        <div>
          <label className="block text-xs font-semibold text-ink mb-1">Password</label>
          <input className="agro-input" type="password" {...register('password')} placeholder="Minimum 6 characters" />
          {errors.password && <p className="text-xs text-red-600 mt-1">{errors.password.message}</p>}
        </div>
        <button type="submit" disabled={isSubmitting} className="agro-btn-primary w-full py-3">
          {isSubmitting && <Loader2 className="w-4 h-4 animate-spin" />}
          {t('register')}
        </button>
      </form>
      <p className="text-xs text-muted mt-5 text-center">
        Already registered? <Link to="/login" className="font-semibold text-forest hover:underline">{t('login')}</Link>
      </p>
    </AuthShell>
  );
};

export const ForgotPasswordPage: React.FC = () => {
  const [email, setEmail] = useState('');
  const [token, setToken] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [msg, setMsg] = useState<string | null>(null);

  const requestReset = async (e: React.FormEvent) => {
    e.preventDefault();
    const res = await api.post('/api/auth/forgot-password', { email });
    setMsg(res.data.message);
    if (res.data.dev_reset_token) setToken(res.data.dev_reset_token);
  };

  const applyReset = async (e: React.FormEvent) => {
    e.preventDefault();
    const res = await api.post('/api/auth/reset-password', { token, new_password: newPassword });
    setMsg(res.data.message);
  };

  return (
    <AuthShell title="Reset Password" subtitle="Request a reset token and choose a new password.">
      {msg && <div className="p-3 mb-4 rounded-xl bg-emerald-50 border border-emerald-200 text-xs text-emerald-800">{msg}</div>}
      <form onSubmit={requestReset} className="space-y-3 mb-5">
        <input className="agro-input" type="email" value={email} onChange={(e) => setEmail(e.target.value)} placeholder="Account email" required />
        <button type="submit" className="agro-btn-secondary w-full">Request Reset Token</button>
      </form>
      {token && (
        <form onSubmit={applyReset} className="space-y-3 border-t pt-4">
          <input className="agro-input text-xs" value={token} onChange={(e) => setToken(e.target.value)} placeholder="Reset token" required />
          <input className="agro-input" type="password" value={newPassword} onChange={(e) => setNewPassword(e.target.value)} placeholder="New password (min 6)" required />
          <button type="submit" className="agro-btn-primary w-full">Update Password</button>
        </form>
      )}
      <p className="text-xs text-center mt-5"><Link to="/login" className="text-forest font-semibold hover:underline">Back to Login</Link></p>
    </AuthShell>
  );
};
