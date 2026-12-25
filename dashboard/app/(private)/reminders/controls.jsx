'use client';

import { useActionState, useState } from 'react';
import { Save, Send, FlaskConical } from 'lucide-react';
import { previewReminder, updateReminderCampaign, endReminderPreview } from '../../actions';

export function RuleControl({ campaign, saved }) {
  const [locale, setLocale] = useState('en');
  const [state, action, pending] = useActionState(updateReminderCampaign, null);
  const copy = campaign.copy[locale];
  return <article className={`panel reminder-rule ${saved ? 'just-saved' : ''}`}>
    <div className="reminder-rule-heading"><span className="eyebrow">{campaign.role === 'agency_owner' ? 'AGENCY' : campaign.role.toUpperCase()} · {campaign.group.toUpperCase()}</span><span className={`status ${campaign.enabled ? 'status-active' : ''}`}>{campaign.enabled ? 'Enabled' : 'Paused'}</span></div>
    <div className="reminder-copy-tabs" aria-label="Preview language">{['en','fr','ar'].map(code => <button key={code} type="button" aria-pressed={locale === code} onClick={() => setLocale(code)}>{code.toUpperCase()}</button>)}</div>
    <div className="reminder-copy" lang={locale} dir={locale === 'ar' ? 'rtl' : 'ltr'}><h3>{copy.title}</h3><p>{copy.body}</p><span>{copy.action_label} ↗</span></div>
    <div className="reminder-metrics">{[['shown','Shown'],['clicked','Opened'],['snoozed','Later'],['never_again','Opted out'],['push_queued','Push queued'],['push_opened','Push opened']].map(([key,label]) => <div key={key}><strong>{campaign.counts[key] || 0}</strong><small>{label}</small></div>)}</div>
    <details className="reminder-config"><summary>Timing & controls</summary><form action={action}>
      <input type="hidden" name="campaign_id" value={campaign.id}/><input type="hidden" name="expected_version" value={campaign.version}/>
      <label className="reminder-check"><input type="checkbox" name="enabled" defaultChecked={campaign.enabled} disabled={pending}/>Enable this reminder</label>
      {['traveler_discover','agency_checkin','agency_memories','traveler_ticket'].includes(campaign.id) ? <label className="reminder-check"><input type="checkbox" name="push_enabled" defaultChecked={campaign.push_enabled} disabled={pending}/>{campaign.id === 'traveler_discover' ? 'Allow discovery push for opted-in travelers' : 'Allow trip reminder push notifications'}</label> : <input type="hidden" name="push_enabled" value="off"/>}
      <div className="reminder-fields"><label>Priority<input type="number" name="priority" min="0" max="100" required defaultValue={campaign.priority} disabled={pending}/></label><label>Days between repeats<input type="number" name="cooldown_days" min={campaign.id === 'agency_pro' ? 14 : 2} max="365" required defaultValue={campaign.cooldown_days} disabled={pending}/></label><label>Maximum displays per scope<input type="number" name="max_impressions" min="1" max="5" required defaultValue={campaign.max_impressions} disabled={pending}/></label>{['agency_checkin','agency_memories','traveler_companions','traveler_discover','agency_pro'].includes(campaign.id) ? <label>{campaign.id === 'agency_checkin' ? 'Days before departure' : campaign.id === 'agency_memories' ? 'Days after trip ends' : 'Account age in days'}<input type="number" name="threshold_days" min={campaign.id === 'traveler_discover' ? 50 : 0} max="365" required defaultValue={campaign.threshold_days} disabled={pending}/></label> : <input type="hidden" name="threshold_days" value={campaign.threshold_days}/>} {['guest_signup','traveler_companions'].includes(campaign.id) ? <label>{campaign.id === 'guest_signup' ? 'Different trips viewed' : 'Completed trips (or account age)'}<input type="number" name="threshold_count" min={campaign.id === 'guest_signup' ? 3 : 1} max={campaign.id === 'guest_signup' ? 50 : 100} required defaultValue={campaign.threshold_count} disabled={pending}/></label> : <input type="hidden" name="threshold_count" value={campaign.threshold_count}/>}</div>
      <p className="muted">{['agency_checkin','agency_memories'].includes(campaign.id) ? 'Limits apply separately to each eligible trip.' : campaign.id === 'guest_signup' ? 'History stays on the guest’s device. The count above applies to different viewed trips.' : 'Display limits apply to the account. First-time feature tips remain dismissed after use.'} The app also enforces a 48-hour gap and one automatic prompt per session.</p>
      {state?.error && <p className="form-error" role="alert">{state.error}</p>}
      <div className="decision-buttons"><button className="primary-button" disabled={pending}><Save size={15}/>{pending ? 'Saving…' : 'Save rule'}</button></div>
    </form></details>
    {saved && <p className="reminder-saved" role="status">Rule saved.</p>}
  </article>;
}

export function PreviewControl({ campaigns }) {
  const [state, action, pending] = useActionState(previewReminder, null);
  const [stopState, stopAction, stopping] = useActionState(endReminderPreview, null);
  return <section className="panel reminder-preview"><div><span className="eyebrow"><FlaskConical size={14}/>SAFE TEST MODE</span><h2>See it on your phone.</h2><p>Send one marked preview to a specific account. Dates, limits and opt-outs are bypassed for this preview; real history and access permissions stay intact. No push notification is sent.</p><ol><li>Run the updated app against this dashboard’s backend.</li><li>Enter the signed-in account’s email and choose a matching reminder.</li><li>Queue the preview, then open or resume the main screen. Send further previews while it stays open.</li></ol><small>Guest visual previews are available in the debug app’s Reminder previews screen. Preview mode pauses automatic suggestions for 30 minutes; you can end it early below. Prompts wait while a form, payment or scanner is open.</small></div>
    <form action={action}><label className="field-label">Account email<input name="email" type="email" maxLength={254} autoComplete="off" required placeholder="Your test account email" disabled={pending}/></label><label className="field-label">Reminder<select name="campaign_id" required disabled={pending}>{campaigns.filter(c => c.role !== 'guest').map(c => <option key={c.id} value={c.id}>{c.role === 'agency_owner' ? 'Agency' : 'Traveler'} — {c.copy.en.title}</option>)}</select></label>{state?.error && <p className="form-error" role="alert">{state.error}</p>}{state?.success && <p className="success-message" role="status">{state.success}</p>}{stopState?.error && <p className="form-error" role="alert">{stopState.error}</p>}{stopState?.success && <p className="success-message" role="status">{stopState.success}</p>}<button className="primary-button" disabled={pending || stopping}><Send size={15}/>{pending ? 'Queuing...' : 'Send in-app preview'}</button><button className="outline-button" formAction={stopAction} disabled={pending || stopping}>{stopping ? 'Ending...' : 'End preview session'}</button></form>
  </section>;
}
