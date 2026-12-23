import { api } from '../../../lib/api';
import { Search, UsersRound } from 'lucide-react';
import ModerationControls from '../moderation-controls';

export default async function Accounts({ searchParams }) {
  const params = await searchParams;
  const kind = ['all', 'traveler', 'agency_owner'].includes(params?.kind) ? params.kind : 'all';
  const q = typeof params?.q === 'string' ? params.q.slice(0, 80) : '';
  const rows = await api(`/accounts?kind=${encodeURIComponent(kind)}&q=${encodeURIComponent(q)}`);
  const notice = { suspend: 'Account suspended.', activate: 'Account reactivated.', remove: 'Account removed from Safra.' }[params?.updated];
  return <>
    <div className="page-heading"><div><span className="eyebrow">COMMUNITY</span><h1>Accounts</h1><p>Review access for travelers and agency owners.</p></div><span className="heading-count">Latest {rows.length}</span></div>
    {notice && <div className="success-message" role="status">{notice}</div>}
    <form className="toolbar"><div className="select-wrap"><select name="kind" defaultValue={kind}><option value="all">All accounts</option><option value="traveler">Travelers</option><option value="agency_owner">Agencies</option></select></div><div className="search-form"><Search size={18}/><input name="q" defaultValue={q} placeholder="Search by email"/></div><button className="outline-button">Filter</button></form>
    <section className="panel table-panel"><div className="table-wrap"><table><thead><tr><th>Account</th><th>Type</th><th>Status</th><th>Joined</th><th>Last seen</th><th>Actions</th></tr></thead><tbody>{rows.map(row => <tr key={row.id}><td><strong>{row.name || row.email || 'Unknown account'}</strong><small>{row.email || '—'}</small></td><td>{row.type.replace('_', ' ')}</td><td><span className={`status status-${row.status}`}>{row.status}</span></td><td>{new Date(row.created_at).toLocaleDateString('en')}</td><td>{row.last_login_at ? new Date(row.last_login_at).toLocaleDateString('en') : '—'}</td><td><ModerationControls kind="account" id={row.id} name={row.name || row.email || 'this account'} status={row.status}/></td></tr>)}</tbody></table>{!rows.length && <div className="empty"><UsersRound size={28}/><h3>No accounts found</h3></div>}</div></section>
  </>;
}
