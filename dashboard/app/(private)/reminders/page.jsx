import Link from 'next/link';
import { Sparkles, Activity, ArrowUpRight } from 'lucide-react';
import { api } from '../../../lib/api';
import { reportDate } from '../../../lib/agency-reports';
import { PreviewControl, RuleControl } from './controls';
import './reminders.css';

export default async function RemindersPage({ searchParams }) {
  const params = await searchParams;
  const tests = params.tests === '1';
  const [campaigns, history, audit] = await Promise.all([
    api('/reminders'), api(`/reminders/history?tests=${tests}`), api('/reminders/audit'),
  ]);
  return <>
    <header className="page-heading"><div><span className="eyebrow">GUIDANCE & DISCOVERY</span><h1>Helpful at the right moment.</h1><p>Control timing, preview each message, and understand how people respond.</p></div><span className="heading-count"><Sparkles size={15}/>{campaigns.items.filter(c=>c.enabled).length} active rules</span></header>
    <PreviewControl campaigns={campaigns.items}/>
    <div className="reminder-section-heading"><h2>Contextual reminders</h2><span>English · Français · العربية</span></div>
    <p className="reminder-caption">Eligibility uses current account and trip state. Pro expiry, check-in, unviewed tickets and post-trip memories can use push notifications; discovery requires a traveler’s separate opt-in. Pro offers start paused. The current scheduler checks daily; short departure windows need more frequent authenticated scheduling.</p>
    <div className="reminder-grid">{campaigns.items.map(c => <RuleControl key={`${c.id}:${c.version}`} campaign={c} saved={params.saved === c.id}/>)}</div>
    <section className="panel reminder-activity"><div className="panel-header"><div><span className="eyebrow">RECENT ACTIVITY · ALGERIA TIME</span><h3>{tests ? 'Preview activity' : 'Real reminder activity'}</h3></div><Activity size={20}/></div><div className="toolbar"><nav className="filter-tabs"><Link href="/reminders#activity" className={!tests?'selected':''}>Real activity</Link><Link href="/reminders?tests=1#activity" className={tests?'selected':''}>Test previews</Link></nav><Link className="text-link" href={`/reminders?tests=${tests?'1':'0'}&refreshed=${Date.now()}#activity`}>Refresh activity <ArrowUpRight size={14}/></Link></div><div id="activity" className="table-wrap"><table><thead><tr><th>Account</th><th>Reminder</th><th>Event</th><th>Time</th></tr></thead><tbody>{history.items.map(event=><tr key={event.id}><td>{event.email || 'Removed account'}</td><td>{campaigns.items.find(c=>c.id===event.campaign_id)?.copy.en.title || event.campaign_id}</td><td><span className="status">{event.event.replaceAll('_',' ')}</span></td><td>{reportDate(event.created_at)}</td></tr>)}</tbody></table>{!history.items.length && <p className="empty compact">No {tests?'test':'real'} events yet.</p>}</div></section>
    <details className="panel reminder-audit"><summary>Control & preview audit</summary>{audit.items.map((row,index)=><div key={index}><strong>{row.campaign_id.replaceAll('_',' ')}</strong><small>{row.actor} · {reportDate(row.created_at)}</small><pre>{row.changes}</pre></div>)}{!audit.items.length && <p className="muted">Rule changes and targeted preview requests will appear here.</p>}</details>
  </>;
}
