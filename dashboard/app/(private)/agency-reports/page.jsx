import Link from 'next/link';
import { ArrowUpRight, Flag, Search, ShieldCheck } from 'lucide-react';
import { api } from '../../../lib/api';
import { reportCategories, reportStatuses, reportDate } from '../../../lib/agency-reports';
import './reports.css';

export default async function TravelerReports({ searchParams }) {
  const params = await searchParams;
  const status = Object.hasOwn(reportStatuses, params.status) ? params.status : 'all';
  const q = typeof params.q === 'string' ? params.q.trim().slice(0, 120) : '';
  const parsed = Number(params.offset || 0);
  const offset = Number.isSafeInteger(parsed) && parsed >= 0 ? parsed : 0;
  const data = await api(`/agency-reports?${new URLSearchParams({ status, q, offset: String(offset), limit: '20' })}`);
  const href = (nextStatus, nextOffset = 0) => `/agency-reports?${new URLSearchParams({ status: nextStatus, q, offset: String(nextOffset) })}`;
  return <>
    <header className="page-heading"><div><span className="eyebrow">TRUST & SAFETY</span><h1>Traveler reports</h1><p>Listen, investigate, and keep a clear record of every decision.</p></div><span className="heading-count"><Flag size={15}/>{(data.counts.open || 0) + (data.counts.reviewing || 0)} awaiting resolution</span></header>
    <div className="reports-overview">{Object.entries(reportStatuses).map(([key, label]) => <Link href={href(key)} key={key} className={`panel report-count ${status === key ? 'chosen' : ''}`}><span>{label}</span><strong>{data.counts[key] || 0}</strong></Link>)}</div>
    <div className="toolbar"><nav className="filter-tabs" aria-label="Report status">{[['all', 'All reports'], ...Object.entries(reportStatuses)].map(([key, label]) => <Link key={key} href={href(key)} className={status === key ? 'selected' : ''}>{label}</Link>)}</nav>
      <form className="search-form" action="/agency-reports"><input type="hidden" name="status" value={status}/><Search size={17}/><input name="q" defaultValue={q} maxLength={120} aria-label="Search agency, traveler or email" placeholder="Agency, traveler or email"/><button type="submit" className="reports-search">Search</button></form>
    </div>
    <section className="panel table-panel" aria-label="Traveler reports">
      {data.items.length === 0 ? <div className="empty"><ShieldCheck size={32}/><h3>{q || status !== 'all' ? 'No matching reports' : 'You’re all caught up'}</h3><p>{q || status !== 'all' ? 'Try another search or status.' : 'New traveler reports will appear here.'}</p></div> : <div className="table-wrap"><table><thead><tr><th>Agency / Concern</th><th>Reported by</th><th>Received · Algeria time</th><th>Status</th><th><span className="sr-only">Review</span></th></tr></thead><tbody>{data.items.map(report => <tr key={report.id}><td><Link className="report-subject" href={`/agency-reports/${report.id}`}>{report.agency_name}</Link><small>{reportCategories[report.category]}</small><p className="report-excerpt" dir="auto">{report.description}</p></td><td><strong dir="auto">{report.reporter_name}</strong><small>{report.reporter_email}</small></td><td>{reportDate(report.created_at)}</td><td><span className={`status status-${report.status}`}>{reportStatuses[report.status]}</span></td><td><Link className="row-link" href={`/agency-reports/${report.id}`} aria-label={`Review report about ${report.agency_name}`}><ArrowUpRight size={19}/></Link></td></tr>)}</tbody></table></div>}
    </section>
    <div className="reports-pagination"><span>{data.total} matching report{data.total === 1 ? '' : 's'}</span><div>{offset > 0 && <Link className="outline-button" href={href(status, Math.max(0, offset - 20))}>Previous</Link>}{data.has_more && <Link className="outline-button" href={href(status, offset + 20)}>Next</Link>}</div></div>
  </>;
}
