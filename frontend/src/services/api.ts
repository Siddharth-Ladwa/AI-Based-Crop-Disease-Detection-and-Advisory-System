import axios from 'axios';

export const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL as string | undefined) || 'http://127.0.0.1:5000';

export const api = axios.create({
  baseURL: API_BASE_URL,
  withCredentials: true,
  timeout: 45000,
});

api.interceptors.request.use((config) => {
  const token = localStorage.getItem('krishi_token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

export function storageAssetUrl(relPath?: string | null): string {
  if (!relPath) return '';
  if (relPath.startsWith('http') || relPath.startsWith('data:')) return relPath;
  return `${API_BASE_URL}/api/storage/${relPath.replace(/^\/+/, '')}`;
}
