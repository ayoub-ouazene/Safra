'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { checkCredentials, endSession, getSession, startSession } from '../lib/auth';
import { api } from '../lib/api';

export async function login(formData) {
  const email = String(formData.get('email') || '');
  const password = String(formData.get('password') || '');
  if (!await checkCredentials(email, password)) redirect('/login?error=credentials');
  await startSession(email.trim().toLowerCase());
  redirect('/');
}

export async function logout() { await endSession(); redirect('/login'); }

export async function reviewAgency(formData) {
  if (!await getSession()) redirect('/login');
  const id = String(formData.get('agency_id') || '');
  const decision = String(formData.get('decision') || '');
  const note = String(formData.get('note') || '').trim();
  if (!/^[0-9a-f-]{36}$/i.test(id) || !['verify', 'reject'].includes(decision)) throw new Error('Invalid review request.');
  if (decision === 'reject' && !note) redirect(`/agencies/${id}?error=note`);
  await api(`/agencies/${id}/review`, { method: 'POST', body: JSON.stringify({ decision, note }) });
  revalidatePath('/agencies');
  revalidatePath(`/agencies/${id}`);
  revalidatePath('/');
  redirect(`/agencies/${id}?reviewed=1`);
}

export async function moderateEntity(formData) {
  if (!await getSession()) redirect('/login');
  const kind = String(formData.get('kind') || '');
  const id = String(formData.get('id') || '');
  const operation = String(formData.get('operation') || '');
  const confirmation = String(formData.get('confirmation') || '');
  if (!/^[0-9a-f-]{36}$/i.test(id)) throw new Error('Invalid record.');
  if (operation === 'remove' && confirmation !== 'REMOVE') throw new Error('Type REMOVE to confirm.');
  let path;
  let destination;
  if (kind === 'account' && ['suspend', 'activate', 'remove'].includes(operation)) {
    path = `/accounts/${id}/moderate`;
    destination = '/accounts';
    await api(path, { method: 'POST', body: JSON.stringify({ action: operation }) });
  } else if (kind === 'trip' && operation === 'remove') {
    path = `/trips/${id}/remove`;
    destination = '/trips';
    await api(path, { method: 'POST' });
  } else if (kind === 'agency' && operation === 'remove') {
    path = `/agencies/${id}/remove`;
    destination = '/agencies';
    await api(path, { method: 'POST' });
  } else {
    throw new Error('Invalid moderation action.');
  }
  revalidatePath('/');
  revalidatePath('/accounts');
  revalidatePath('/trips');
  revalidatePath('/agencies');
  if (kind === 'agency') revalidatePath(`/agencies/${id}`);
  redirect(`${destination}?updated=${operation}`);
}
