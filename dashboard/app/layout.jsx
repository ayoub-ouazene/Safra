import './globals.css';
import './extra.css';
import './moderation.css';

export const metadata = { title: 'Safra Control', description: 'Private Safra operations dashboard', robots: { index: false, follow: false } };
export default function RootLayout({ children }) { return <html lang="en"><body>{children}</body></html>; }
