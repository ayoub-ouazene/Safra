'use client';

import { useState } from 'react';
import { useFormStatus } from 'react-dom';
import { Ban, Check, ShieldAlert, Trash2, X } from 'lucide-react';
import { moderateEntity } from '../actions';

function SubmitButton({ operation }) {
  const { pending } = useFormStatus();
  return <button className={operation === 'remove' ? 'danger-button' : 'primary-button'} type="submit" disabled={pending}>
    {pending ? 'Saving…' : operation === 'activate' ? 'Reactivate account' : operation === 'suspend' ? 'Suspend account' : 'Remove record'}
  </button>;
}

export default function ModerationControls({ kind, id, name, status }) {
  const [operation, setOperation] = useState(null);
  const removed = status === 'removed';
  const choices = kind === 'account'
    ? [...(status === 'active' ? [{ action: 'suspend', label: 'Suspend', icon: Ban }] : status === 'suspended' ? [{ action: 'activate', label: 'Reactivate', icon: Check }] : []),
       ...(!removed ? [{ action: 'remove', label: 'Remove', icon: Trash2 }] : [])]
    : !removed ? [{ action: 'remove', label: 'Remove', icon: Trash2 }] : [];
  if (!choices.length) return <span className="moderation-finished">Removed</span>;
  const description = operation === 'suspend'
    ? 'This account will be signed out and blocked from signing in. You can reactivate it later. Trips from an agency owner will stop appearing in Explore.'
    : operation === 'activate'
      ? 'This account can sign in again. Previously revoked sessions will stay revoked.'
      : kind === 'trip'
        ? 'The trip will disappear from Explore and agency trip lists. Its tickets will stop working, and travelers with active bookings will be notified. Booking history stays in the database.'
        : kind === 'agency'
          ? 'The agency owner will lose access, all its trips will be removed from the app, and travelers with active bookings will be notified. Records stay in the database.'
          : 'This account will lose access. If it owns an agency, that agency and all its trips will also be removed from the app. Records stay in the database.';
  return <div className="moderation-controls">
    {choices.map(({ action, label, icon: Icon }) => <button key={action} type="button" className={action === 'remove' ? 'quiet-danger' : 'quiet-action'} onClick={() => setOperation(action)}><Icon size={15}/>{label}</button>)}
    {operation && <div className="moderation-backdrop" onMouseDown={event => { if (event.target === event.currentTarget) setOperation(null); }}>
      <section className="moderation-dialog" role="dialog" aria-modal="true" aria-labelledby="moderation-title">
        <button className="dialog-close" type="button" aria-label="Close" onClick={() => setOperation(null)}><X size={19}/></button>
        <div className={`dialog-icon ${operation === 'remove' ? 'dialog-icon-danger' : ''}`}><ShieldAlert size={23}/></div>
        <span className="eyebrow">ADMIN ACTION</span>
        <h2 id="moderation-title">{operation === 'activate' ? 'Reactivate' : operation === 'suspend' ? 'Suspend' : 'Remove'} {kind}</h2>
        <p className="dialog-target">{name}</p><p className="muted">{description}</p>
        <form action={moderateEntity} className="moderation-form">
          <input type="hidden" name="kind" value={kind}/><input type="hidden" name="id" value={id}/><input type="hidden" name="operation" value={operation}/>
          {operation === 'remove' && <label>Type <strong>REMOVE</strong> to confirm<input name="confirmation" required pattern="REMOVE" autoComplete="off" placeholder="REMOVE"/></label>}
          <div className="dialog-actions"><button className="outline-button" type="button" onClick={() => setOperation(null)}>Cancel</button><SubmitButton operation={operation}/></div>
        </form>
      </section>
    </div>}
  </div>;
}
