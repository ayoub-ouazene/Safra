import Image from 'next/image';
import { ArrowRight, LockKeyhole, ShieldCheck } from 'lucide-react';
import { redirect } from 'next/navigation';
import { getSession } from '../../lib/auth';
import { login } from '../actions';

export default async function Login({ searchParams }) {
  if (await getSession()) redirect('/');
  const error = (await searchParams)?.error;
  return <main className="login-screen">
    <div className="login-orbit orbit-one" /><div className="login-orbit orbit-two" />
    <section className="login-aside">
      <div className="brand brand-light"><Image src="/safra-mark.png" alt="" width={40} height={40} /><span>Safra<span className="brand-dot">.</span></span></div>
      <div className="login-aside-copy"><span className="eyebrow light">THE OPERATIONS DESK</span><h1>Every journey begins with trust.</h1><p>One considered space to review agencies, understand growth, and keep Safra moving.</p></div>
      <span className="login-caption">PRIVATE WORKSPACE · SAFRA TEAM</span>
    </section>
    <section className="login-panel"><div className="login-card"><div className="login-icon"><ShieldCheck size={27}/></div><span className="eyebrow">SECURE ACCESS</span><h2>Welcome back.</h2><p className="muted">Sign in to your Safra operations workspace.</p>
      <form action={login} className="login-form"><label>Email address<input type="email" name="email" autoComplete="username" required placeholder="you@safra.dz" /></label><label>Password<input type="password" name="password" autoComplete="current-password" required placeholder="Enter your password" /></label>{error && <p className="form-error" role="alert">Those credentials did not match. Please try again.</p>}<button className="primary-button" type="submit"><LockKeyhole size={17}/> Sign in securely <ArrowRight size={18}/></button></form>
      <p className="login-footnote">Access is restricted to authorized Safra administrators.</p></div></section>
  </main>;
}
