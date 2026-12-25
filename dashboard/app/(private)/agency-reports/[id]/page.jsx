import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ArrowLeft, Building2, Clock3, UserRound, History } from 'lucide-react';
import { api } from '../../../../lib/api';
import { reportCategories, reportStatuses, reportDate } from '../../../../lib/agency-reports';
import ReviewForm from './review-form';
import '../reports.css';

export default async function ReportDetail({ params, searchParams }) {
  const { id } = await params;
  if (!/^[0-9a-f-]{36}$/i.test(id)) notFound();
  let report;
  try { report = await api(`/agency-reports/${id}`); } catch (error) { if (error.status === 404 || error.status === 422) notFound(); throw error; }
  const { saved } = await searchParams;
  return <>
    <Link className="back-link" href="/agency-reports"><ArrowLeft size={16}/>All traveler reports</Link>
    <header className="page-heading"><div><span className="eyebrow">TRAVELER REPORT</span><h1>{reportCategories[report.category]}</h1><p>Concerning <strong dir="auto">{report.agency_name}</strong></p></div><span className={`status status-${report.status}`}>{reportStatuses[report.status]}</span></header>
    {saved === '1' && <div className="success-message" role="status">Review saved.</div>}
    <div className="detail-grid"><div className="detail-main">
      <section className="panel"><div className="panel-header"><h3>What the traveler reported</h3></div><p className="report-body" dir="auto">{report.description}</p></section>
      <section className="panel"><div className="panel-header"><h3>Review history</h3><History size={19}/></div>{report.reviews.length ? <ol className="report-history">{report.reviews.map((review, index) => <li key={index}><div><span className={`status status-${review.status}`}>{reportStatuses[review.status]}</span><small>Previously {reportStatuses[review.previous_status].toLowerCase()}</small></div><p className="report-body" dir="auto">{review.note || 'No note added.'}</p><small>{review.reviewer} · {reportDate(review.created_at)} (Algeria)</small></li>)}</ol> : <p className="muted">This report has not been reviewed yet.</p>}</section>
    </div><aside className="detail-side">
      <section className="panel report-context"><h3>People & context</h3><div><Building2 size={18}/><span><small>Agency</small><Link href={`/agencies/${report.agency_id}`} dir="auto">{report.agency_name}</Link></span></div><div><UserRound size={18}/><span><small>Traveler</small><Link href={`/accounts?q=${encodeURIComponent(report.reporter_email)}`} dir="auto">{report.reporter_name}</Link><small>{report.reporter_email}</small></span></div><div><Clock3 size={18}/><span><small>Received · Algeria time</small>{reportDate(report.created_at)}</span></div></section>
      <ReviewForm key={report.version} report={{id: report.id, status: report.status, internal_note: report.internal_note, version: report.version}}/>
    </aside></div>
  </>;
}
