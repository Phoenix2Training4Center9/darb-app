import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'DARB Admin Panel | لوحة إدارة دَرْب',
  description: 'لوحة إدارة منصة دَرْب التعليمية',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ar" dir="rtl">
      <body>{children}</body>
    </html>
  );
}
