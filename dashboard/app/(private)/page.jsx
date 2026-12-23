import Link from 'next/link';
import { ArrowRight, BadgeCheck, CalendarDays, Compass, TicketCheck, TrendingUp, UsersRound } from 'lucide-react';
import { api } from '../../lib/api';

const fmt = new Intl.NumberFormat('en');

export default async function Overview() {
  const data = await api('/overview');
  const cards = [
    ['Travelers', data.travelers, UsersRound, 'People exploring with Safra'],
    ['Agencies', data.agencies, BadgeCheck, 'Travel partners on the platform'],
    ['Trips', data.trips, Compass, `${data.published_trips} currently published`],
    ['Reservations', data.reservations, TicketCheck, 'Requests across all trips'],
  ];
  const statusEntries = Object.entries(data.trip_statuses || {});
  const max = Math.max(1, ...statusEntries.map(([, count]) => count));
  return <><div className="page-heading"><div><span className="eyebrow">TUESDAY OR ANY DAY · ALWAYS IN MOTION</span><h1>Good morning, Safra.</h1><p>Your entire platform, in one thoughtful view.</p></div><span className="heading-date"><CalendarDays size={17}/>{new Intl.DateTimeFormat('en', {dateStyle:'long'}).format(new Date())}</span></div>
    <section className="hero-summary"><div className="hero-pattern"/><div><span className="eyebrow light">YOUR PLATFORM AT A GLANCE</span><h2>Where better journeys<br/><em>take shape.</em></h2><p>Review what needs attention and keep the community moving forward.</p></div><Link className="hero-action" href="/agencies?status=under_review"><span className="hero-action-number">{fmt.format(data.pending_agencies)}</span><span>agency {data.pending_agencies === 1 ? 'review' : 'reviews'} waiting <ArrowRight size={17}/></span></Link></section>
    <div className="stats-grid">{cards.map(([label,value,Icon,hint], index) => <article className="stat-card" key={label} style={{animationDelay:`${index * 70}ms`}}><div className="stat-top"><span>{label}</span><span className="stat-icon"><Icon size={20}/></span></div><strong>{fmt.format(value)}</strong><small>{hint}</small></article>)}</div>
    <div className="dashboard-grid"><section className="panel"><div className="panel-header"><div><span className="eyebrow">ACTIVITY</span><h3>Trip pipeline</h3></div><Link href="/trips" className="text-link">All trips <ArrowRight size={16}/></Link></div><div className="chart-list">{statusEntries.length ? statusEntries.map(([name,count]) => <div className="chart-row" key={name}><span>{name.replace('_',' ')}</span><div className="chart-track"><div style={{width:`${Math.max(4,count/max*100)}%`}}/></div><strong>{count}</strong></div>) : <p className="muted">No trips yet.</p>}</div></section><section className="panel growth-panel"><div className="panel-header"><div><span className="eyebrow">LAST 30 DAYS</span><h3>New momentum</h3></div><TrendingUp size={22}/></div><div className="growth-line"><span>New travelers</span><strong>+{fmt.format(data.new_travelers_30d)}</strong></div><div className="growth-line"><span>New agencies</span><strong>+{fmt.format(data.new_agencies_30d)}</strong></div><div className="growth-line"><span>New trips</span><strong>+{fmt.format(data.new_trips_30d)}</strong></div><Link href="/reports" className="report-link">Explore reports <ArrowRight size={18}/></Link></section></div>
  </>;
}
