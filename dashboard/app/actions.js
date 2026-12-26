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

export async function updateReminderCampaign(_state, formData) {
  const session = await getSession();
  if (!session) redirect('/login');
  const id = String(formData.get('campaign_id') || '');
  if (!/^[a-z_]{1,40}$/.test(id)) return { error: 'Invalid reminder.' };
  const body = { enabled: formData.get('enabled') === 'on', push_enabled: formData.get('push_enabled') === 'on', actor: session.email };
  for (const field of ['priority', 'cooldown_days', 'max_impressions', 'threshold_days', 'threshold_count', 'expected_version']) body[field] = Number(formData.get(field));
  try {
    await api(`/reminders/${id}`, { method: 'PATCH', body: JSON.stringify(body) });
  } catch (error) {
    return { error: error.status === 409 ? 'Another admin changed this reminder. Refresh the page before saving.' : error.status === 422 ? error.message : 'Could not save the rule. Please try again.' };
  }
  revalidatePath('/reminders');
  redirect(`/reminders?saved=${id}`);
}

export async function previewReminder(_state, formData) {
  const session = await getSession();
  if (!session) redirect('/login');
  const email = String(formData.get('email') || '').trim();
  const campaign_id = String(formData.get('campaign_id') || '');
  if (email.length < 3 || email.length > 254 || !/^[a-z_]{1,40}$/.test(campaign_id)) return { error: 'Enter an account email and choose a reminder.' };
  try {
    await api('/reminders/preview', { method: 'POST', body: JSON.stringify({ email, campaign_id, actor: session.email }) });
  } catch (error) {
    return { error: [404, 422].includes(error.status) ? error.message : 'Could not queue the preview. Please try again.' };
  }
  revalidatePath('/reminders');
  return { success: 'Preview queued for 10 minutes. Open or resume the app on its main screen. Further previews arrive within about 5 seconds during this 30-minute preview session.' };
}

export async function endReminderPreview(_state, formData) {
  const session = await getSession();
  if (!session) redirect('/login');
  const email = String(formData.get('email') || '').trim();
  if (email.length < 3 || email.length > 254) return { error: 'Enter the test account email.' };
  try {
    await api('/reminders/end-preview', { method: 'POST', body: JSON.stringify({ email, actor: session.email }) });
  } catch { return { error: 'Could not end the preview session. Check the account email and try again.' }; }
  revalidatePath('/reminders');
  return { success: 'Preview session ended. Queued previews were cancelled; normal reminder rules apply again.' };
}

export async function reviewTravelerReport(_previousState, formData) {
  const session = await getSession();
  if (!session) redirect('/login');
  const id = String(formData.get('report_id') || '');
  const status = String(formData.get('status') || '');
  const note = String(formData.get('note') || '').trim();
  const expectedVersion = Number(formData.get('version'));
  if (!/^[0-9a-f-]{36}$/i.test(id) || !['open', 'reviewing', 'resolved', 'dismissed'].includes(status)
      || !Number.isInteger(expectedVersion) || expectedVersion < 1 || note.length > 3000) {
    return { error: 'Check the review fields and try again.' };
  }
  try {
    await api(`/agency-reports/${id}`, { method: 'PATCH', body: JSON.stringify({
      status, note, expected_version: expectedVersion, reviewer: session.email,
    }) });
  } catch (error) {
    return { error: error.status === 409
      ? 'Another reviewer updated this report. Refresh this page before saving again.'
      : 'Could not save this review. Your changes are still here; try again.' };
  }
  revalidatePath('/agency-reports');
  revalidatePath(`/agency-reports/${id}`);
  redirect(`/agency-reports/${id}?saved=1`);
}

export async function reviewAgency(formData) {
  if (!await getSession()) redirect('/login');
  const id = String(formData.get('agency_id') || '');
  const decision = String(formData.get('decision') || '');
  const note = String(formData.get('note') || '').trim();
  if (!/^[0-9a-f-]{36}$/i.test(id) || !['verify', 'reject'].includes(decision)) throw new Error('Invalid review request.');
  if (decision === 'reject' && !note) redirect(`/agencies/${id}?error=note`);
  await api(`/agencies/${id}/review`, { method: 'POST', body: JSON.stringify({ decision, note, submission_id: formData.get('submission_id') }) });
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
