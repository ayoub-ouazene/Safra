'use client';
export default function ErrorPage({ error, reset }) { return <div className="error-state"><span className="eyebrow">TEMPORARILY UNAVAILABLE</span><h1>We could not load this view.</h1><p>{error?.message || 'Please check the dashboard configuration and try again.'}</p><button className="primary-button" onClick={reset}>Try again</button></div>; }
