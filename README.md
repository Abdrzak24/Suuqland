# SuuqLand — Somaliland Online Marketplace

A modern, mobile-first multi-vendor e-commerce marketplace designed for Somaliland, starting with **Construction Materials** and **Clothing & Fashion**, with full **English / Somali (`EN`/`SO`)** localization, **USD** pricing, **ZAAD / eDahab / WAAFI** modular payment architecture, **7-stage logistics tracking**, and strict **Customer / Seller / Admin** role-based access control.

## Repository Structure

```text
suuqland-marketplace-github/
├── index.html                           # Mobile-locked, GitHub Pages-ready interactive marketplace app
├── public/images/                       # Optimized product & hero photography
├── supabase/migrations/
│   └── 001_initial_schema.sql           # Complete PostgreSQL schema (20+ tables + triggers + RLS)
├── src/
│   ├── app/                             # Next.js App Router starter
│   ├── lib/i18n/                        # English (en.json) & Somali (so.json) localization files
│   ├── lib/payments/                    # Modular ZAAD, eDahab, WAAFI adapters + MVP manual fallback
│   └── middleware.ts                    # RBAC route protection (/admin, /seller)
├── .github/workflows/ci.yml             # GitHub Actions TypeScript CI workflow
├── .env.example                         # Environment variable template
├── ARCHITECTURE.md                      # System architecture & Phase 1-3 roadmap
└── package.json
```

## Quick Start: Push to GitHub & Publish Live

```bash
git init
git add .
git commit -m "Initial commit: SuuqLand Somaliland Marketplace"
git branch -M main
git remote add origin https://github.com/<your-username>/suuqland-marketplace.git
git push -u origin main
```

### Option 1: Instant Live Preview on GitHub Pages
1. Open your GitHub repository **Settings → Pages**.
2. Under **Build and deployment**, select **Deploy from a branch** → `main` → `/ (root)` and click **Save**.
3. Your mobile- and laptop-ready marketplace (`index.html`) will go live automatically at `https://<your-username>.github.io/suuqland-marketplace/`.

### Option 2: Run Full-Stack Next.js + Supabase Locally
```bash
cp .env.example .env.local
npm install
npm run dev
```
Apply `supabase/migrations/001_initial_schema.sql` inside your Supabase SQL Editor to create all tables, the verified-seller database trigger, and Row-Level Security policies.

## Payment Safety Notice
The ZAAD, eDahab, and WAAFI adapters in `src/lib/payments/` never simulate successful payments in production. Until official merchant API credentials are configured in `.env.local`, checkout uses `manualFallback.ts` (`pending_verification` until verified by an Administrator).
