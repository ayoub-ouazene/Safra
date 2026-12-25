'use client';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { LayoutDashboard, BadgeCheck, UsersRound, Map, ChartNoAxesCombined, ArrowUpRight, Flag, Sparkles } from 'lucide-react';

const links = [
  ['/', 'Overview', LayoutDashboard], ['/agencies', 'Agencies', BadgeCheck],
  ['/accounts', 'Accounts', UsersRound], ['/trips', 'Trips', Map], ['/reports', 'Reports', ChartNoAxesCombined],
  ['/agency-reports', 'Traveler reports', Flag],
  ['/reminders', 'Reminders', Sparkles],
];

export function NavLinks({ mobile = false }) {
  const path = usePathname();
  return links.map(([href, label, Icon]) => <Link key={href} href={href} className={path === href || (href !== '/' && path.startsWith(`${href}/`)) ? 'active' : ''} aria-current={path === href ? 'page' : undefined}><Icon size={19} strokeWidth={1.8}/>{mobile ? <span>{label}</span> : label}{!mobile && <ArrowUpRight className="nav-arrow" size={15}/>}</Link>);
}
