import Image from 'next/image';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { LogOut } from 'lucide-react';
import { getSession } from '../../lib/auth';
import { logout } from '../actions';
import { NavLinks } from '../nav-links';

export default async function PrivateLayout({ children }) {
  const session = await getSession();
  if (!session) redirect('/login');
  return <div className="app-shell"><aside className="sidebar"><Link href="/" className="brand"><Image src="/safra-mark.png" alt="" width={39} height={39}/><span>Safra<span className="brand-dot">.</span></span></Link><div className="sidebar-label">WORKSPACE</div><nav className="sidebar-nav"><NavLinks/></nav><div className="sidebar-bottom"><div className="admin-identity"><span className="admin-avatar">S</span><span><strong>Safra team</strong><small>{session.email}</small></span></div><form action={logout}><button className="logout-button"><LogOut size={17}/> Sign out</button></form></div></aside><div className="main-region"><header className="topbar"><div className="mobile-brand"><Image src="/safra-mark.png" alt="" width={28} height={28}/><strong>Safra Control</strong></div><span className="topbar-label">OPERATIONS / <strong>WORKSPACE</strong></span><span className="live-pill"><span/>Live data</span></header><main className="content">{children}</main><footer className="app-footer">Safra Control <span>Private operations workspace</span></footer></div><nav className="mobile-nav"><NavLinks mobile/></nav></div>;
}
