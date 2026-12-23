import Link from 'next/link';
import { ArrowRight, Search, ShieldCheck } from 'lucide-react';
import { api } from '../../../lib/api';
import ModerationControls from '../moderation-controls';

const filters = ['all', 'under_review', 'verified', 'rejected', 'unverified', 'removed'];

export default async function Agencies({ searchParams }) {
  const params = await searchParams;
  const status = filters.includes(params?.status) ? params.status : 'all';
  const q = typeof params?.q === 'string' ? params.q.slice(0, 80) : '';
  const rows = await api(`/agencies?status=${encodeURIComponent(status)}&q=${encodeURIComponent(q)}`);
  return <>
    <div className="page-heading"><div><span className="eyebrow">PARTNER NETWORK</span><h1>Agency reviews</h1><p>A clear view of every partner and their verification journey.</p></div><span className="heading-count">{rows.length} partners</span></div>
    {params?.updated === 'remove' && <div className="success-message" role="status">Agency removed from Safra. Its records remain available for audit.</div>}
    <div className="toolbar"><div className="filter-tabs">{filters.map(item => <Link key={item} className={status === item ? 'selected' : ''} href={`/agencies?status=${item}`}>{item.replace('_', ' ')}</Link>)}</div><form className="search-form"><Search size={18}/><input name="q" defaultValue={q} placeholder="Search agencies"/><input type="hidden" name="status" value={status}/></form></div>
    <section className="panel table-panel"><div className="table-wrap"><table><thead><tr><th>Agency</th><th>Location</th><th>Plan</th><th>Status</th><th>Submitted</th><th>Actions</th></tr></thead><tbody>{rows.map(row => <tr key={row.id}><td><strong>{row.name}</strong><small>{row.email || row.contact_email || '—'}</small></td><td>{[row.city, row.wilaya].filter(Boolean).join(', ') || '—'}</td><td><span className="plan-tag">{row.plan}</span></td><td><span className={`status status-${row.status}`}>{row.status.replace('_', ' ')}</span></td><td>{row.submitted_at ? new Date(row.submitted_at).toLocaleDateString('en') : '—'}</td><td><div className="row-actions"><Link className="row-link" href={`/agencies/${row.id}`} aria-label={`View ${row.name}`}><ArrowRight size={18}/></Link><ModerationControls kind="agency" id={row.id} name={row.name} status={row.status}/></div></td></tr>)}</tbody></table>{!rows.length && <div className="empty"><ShieldCheck size={28}/><h3>No agencies found</h3><p>Try another status or search term.</p></div>}</div></section>
  </>;
}
