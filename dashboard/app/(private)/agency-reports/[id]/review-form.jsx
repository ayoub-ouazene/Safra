'use client';

import { useActionState } from 'react';
import { Save } from 'lucide-react';
import { reviewTravelerReport } from '../../../actions';
import { reportStatuses } from '../../../../lib/agency-reports';

export default function ReviewForm({ report }) {
  const [state, action, pending] = useActionState(reviewTravelerReport, null);
  return <form action={action} className="panel report-review">
    <span className="eyebrow">INTERNAL ONLY</span><h3>Review this report</h3><p className="muted">Notes stay with the Safra team. Saving a review does not change the agency’s account.</p>
    <input type="hidden" name="report_id" value={report.id}/><input type="hidden" name="version" value={report.version}/>
    <label className="field-label">Review status<select name="status" defaultValue={report.status} disabled={pending}>{Object.entries(reportStatuses).map(([key, label]) => <option value={key} key={key}>{label}</option>)}</select></label>
    <label className="field-label">Internal notes<textarea name="note" rows={5} maxLength={3000} defaultValue={report.internal_note} disabled={pending} placeholder="Record findings and any follow-up needed."/></label>
    <small className="muted">Up to 3,000 characters.</small>
    {state?.error && <p className="form-error" role="alert">{state.error}</p>}
    <div className="decision-buttons"><button type="submit" className="primary-button" disabled={pending}><Save size={16}/>{pending ? 'Saving…' : 'Save review'}</button></div>
  </form>;
}
