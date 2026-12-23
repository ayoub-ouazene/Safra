import { api } from '../../../lib/api';
import { Activity, BadgeCheck, Compass, UsersRound } from 'lucide-react';

export default async function Reports() {
  const data=await api('/overview');
  const ratios=[['Agencies verified',data.verified_agencies,data.agencies,BadgeCheck],['Agencies on Pro',data.pro_agencies,data.agencies,Activity],['Published trips',data.published_trips,data.trips,Compass]];
  return <><div className="page-heading"><div><span className="eyebrow">PLATFORM INTELLIGENCE</span><h1>Reports</h1><p>Signals that show how Safra is growing.</p></div></div><div className="report-grid">{ratios.map(([label,value,total,Icon])=><section className="panel report-card" key={label}><div className="report-icon"><Icon size={22}/></div><span className="eyebrow">PLATFORM HEALTH</span><h3>{label}</h3><div className="report-number">{total ? Math.round(value/total*100) : 0}<span>%</span></div><div className="chart-track"><div style={{width:`${total?value/total*100:0}%`}}/></div><p>{value} of {total} total</p></section>)}</div><section className="panel report-bottom"><div><span className="eyebrow">MONTHLY PULSE</span><h3>Growth in the last 30 days</h3><p>New accounts and trips created in the last month.</p></div><div className="pulse-stats"><div><UsersRound size={20}/><strong>{data.new_travelers_30d}</strong><span>Travelers</span></div><div><BadgeCheck size={20}/><strong>{data.new_agencies_30d}</strong><span>Agencies</span></div><div><Compass size={20}/><strong>{data.new_trips_30d}</strong><span>Trips</span></div></div></section></>;
}
