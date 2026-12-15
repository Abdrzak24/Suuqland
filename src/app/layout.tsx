import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'SuuqLand — Somaliland Online Marketplace',
  description: 'Multi-vendor marketplace connecting verified Somaliland retailers with customers across Hargeisa, Borama, Berbera, Burao, and beyond.',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="min-h-screen antialiased">{children}</body>
    </html>
  );
}
