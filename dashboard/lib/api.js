
import { redirect } from 'next/navigation';
import { getSession } from './auth';

export async function api(path, options = {}) {
  if (!await getSession()) redirect('/login');
  const base = process.env.SAFRA_API_URL?.replace(/\/$/, '');
  const key = process.env.ADMIN_DASHBOARD_API_KEY;
  if (!base || !key) throw new Error('Set SAFRA_API_URL and ADMIN_DASHBOARD_API_KEY in the dashboard environment.');
  const response = await fetch(`${base}/admin${path}`, {
    ...options,
    cache: 'no-store',
    headers: { 'X-Safra-Admin-Key': key, ...(options.body ? { 'Content-Type': 'application/json' } : {}), ...options.headers },
  });
  const data = await response.json().catch(() => null);
  if (!response.ok) {
    const error = new Error(data?.error?.message || data?.message || data?.detail || `Admin API returned ${response.status}`);
    error.status = response.status;
    throw error;
  }
  return data;
}
