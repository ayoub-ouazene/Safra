import { api } from '../../../lib/api';
import { Map, Search } from 'lucide-react';
import ModerationControls from '../moderation-controls';

const statuses = ['all', 'draft', 'published', 'cancelled', 'completed', 'archived', 'removed'];

export default async function Trips({ searchParams }) {
  const params = await searchParams;
  const status = statuses.includes(params?.status) ? params.status : 'all';
  const q = typeof params?.q === 'string' ? params.q.slice(0, 80) : '';
  const rows = await api(`/trips?status=${encodeURIComponent(status)}&q=${encodeURIComponent(q)}`);
  return <>
    <div className="page-heading"><div><span className="eyebrow">EXPEDITIONS</span><h1>Trips</h1><p>The journeys created by your agency network.</p></div><span className="heading-count">Latest {rows.length}</span></div>
    {params?.updated === 'remove' && <div className="success-message" role="status">Trip removed from Safra. Its records remain available for audit.</div>}
    <form className="toolbar"><div className="select-wrap"><select name="status" defaultValue={status}>{statuses.map(item => <option key={item} value={item}>{item[0].toUpperCase() + item.slice(1)}</option>)}</select></div><div className="search-form"><Search size={18}/><input name="q" defaultValue={q} placeholder="Search trip titles"/></div><button className="outline-button">Filter</button></form>
    <section className="panel table-panel"><div className="table-wrap"><table><thead><tr><th>Trip</th><th>Agency</th><th>Departure</th><th>Capacity</th><th>Price</th><th>Status</th><th>Actions</th></tr></thead><tbody>{rows.map(row => <tr key={row.id}><td><strong>{row.title}</strong><small>{row.id.slice(0, 8)}</small></td><td>{row.agency}</td><td>{new Date(row.starts_at).toLocaleDateString('en', { dateStyle: 'medium' })}</td><td>{row.capacity}</td><td>{Number(row.price).toLocaleString('en')} DZD</td><td><span className={`status status-${row.status}`}>{row.status}</span></td><td><ModerationControls kind="trip" id={row.id} name={row.title} status={row.status}/></td></tr>)}</tbody></table>{!rows.length && <div className="empty"><Map size={28}/><h3>No trips found</h3></div>}</div></section>
  </>;
}
