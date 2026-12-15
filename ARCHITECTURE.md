# SuuqLand — Somaliland Online Marketplace Architecture

## 1. System Overview
SuuqLand is a multi-vendor e-commerce marketplace engineered for Somaliland, connecting verified local retailers and wholesalers with consumers and contractors across Hargeisa, Borama, Berbera, Burao, Gabiley, Erigavo, and Las Anod.

- **Frontend**: Next.js 15 (App Router), React 19, TypeScript, Tailwind CSS
- **Backend**: Next.js Route Handlers & Server Actions + Supabase (PostgreSQL 16 + Auth + Storage)
- **Localization**: Full i18n dictionary architecture (`en` / `so`) with USD primary currency and multi-currency formatter extensibility
- **Storage**: Supabase Storage buckets — `product-media` (public CDN, optimized WebP/AVIF) and `verification-docs` (private, signed-URL admin access only)

## 2. Role-Based Access Control (RBAC)
| Role | Capabilities | Restrictions |
|---|---|---|
| `customer` | Browse, compare, cart, checkout, quote requests, messaging, reviews, 7-stage order tracking, disputes | Cannot access `/seller` or `/admin` routes; RLS restricts reads to own orders/messages |
| `seller` (`pending` / `rejected`) | Complete business profile, upload verification documents | Cannot publish active listings (`products.is_active = true` blocked by DB trigger & RLS) |
| `seller` (`verified`) | Storefront management, product/variant/wholesale CRUD, order fulfillment, quote responses, revenue analytics | Cannot modify other sellers' records or platform commission settings |
| `admin` | Seller KYC approval/rejection, user suspension, payment reference verification, logistics dispatch assignment, commission & subscription config, dispute resolution | Full audit logging on all privileged mutations |

## 3. Modular Payment Architecture (ZAAD, eDahab, WAAFI)
- **No Production Simulation**: All live adapters (`zaad.ts`, `edahab.ts`, `waafi.ts`) require verified environment credentials and enforce server-side HMAC/callback verification before updating `payments.status = 'confirmed'`.
- **MVP Fallback (`manualFallback.ts`)**: Customers transfer funds via ZAAD/eDahab/WAAFI merchant number and submit their transaction reference. Orders remain in `pending_verification` until verified by an administrator or reconciled against provider statements.

## 4. 7-Stage Logistics State Machine
`1. order_placed` -> `2. payment_confirmed` -> `3. seller_processing` -> `4. ready_for_dispatch` -> `5. shipped` -> `6. out_for_delivery` -> `7. delivered`
- No simulated GPS tracking is claimed; every stage transition writes an immutable `delivery_events` record with actor, timestamp, location note, and optional carrier tracking reference.

## 5. Phased Implementation Roadmap
- **Phase 1 (MVP)**: Auth & RBAC, Seller KYC gate, Storefronts, Product Catalog (Clothing & Fashion, Construction Materials), Cart/Checkout with Manual Payment Confirmation, Basic Order Management, Admin Dashboard.
- **Phase 2 (Operations)**: Official ZAAD/eDahab/WAAFI API webhooks, 7-stage Logistics Carrier Portal, Reviews, Customer-Seller Messaging, Quote Requests, Commission Ledger.
- **Phase 3 (Scale)**: Seller Subscriptions, Sponsored/Promoted Placements, Analytics Warehouse, Multi-currency (USD/SLSH), Native Mobile App.
