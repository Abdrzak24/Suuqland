import Link from 'next/link';

export default function HomePage() {
  return (
    <main className="max-w-5xl mx-auto px-6 py-16 space-y-6">
      <span className="inline-block px-3 py-1 rounded-full bg-emerald-100 text-emerald-800 text-xs font-bold">
        SuuqLand • Next.js + Supabase Ready
      </span>
      <h1 className="text-4xl font-extrabold text-slate-900">
        Somaliland Multi-Vendor Online Marketplace
      </h1>
      <p className="text-slate-600 max-w-2xl">
        Configure your Supabase credentials in <code>.env.local</code>, apply{' '}
        <code>supabase/migrations/001_initial_schema.sql</code>, and deploy. To preview the
        complete interactive frontend immediately, open <code>index.html</code> or deploy this
        repository to GitHub Pages.
      </p>
      <div className="flex gap-3">
        <Link
          href="/index.html"
          className="px-5 py-3 rounded-xl bg-emerald-700 text-white font-bold text-sm hover:bg-emerald-800"
        >
          Open Interactive Marketplace
        </Link>
      </div>
    </main>
  );
}
