-- SuuqLand Somaliland Marketplace — PostgreSQL / Supabase Schema
-- Enables UUID generation and strict Row-Level Security (RLS)

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ENUMS
CREATE TYPE user_role AS ENUM ('customer', 'seller', 'admin');
CREATE TYPE account_status AS ENUM ('active', 'suspended', 'deactivated');
CREATE TYPE verification_status AS ENUM ('pending', 'verified', 'rejected');
CREATE TYPE payment_provider AS ENUM ('zaad', 'edahab', 'waafi', 'manual_zaad', 'manual_edahab', 'manual_waafi');
CREATE TYPE payment_status AS ENUM ('initiated', 'pending_verification', 'confirmed', 'failed', 'refunded');
CREATE TYPE order_stage AS ENUM (
  'order_placed',
  'payment_confirmed',
  'seller_processing',
  'ready_for_dispatch',
  'shipped',
  'out_for_delivery',
  'delivered',
  'cancelled'
);
CREATE TYPE quote_status AS ENUM ('open', 'quoted', 'accepted', 'declined', 'expired');
CREATE TYPE dispute_status AS ENUM ('open', 'under_review', 'resolved_refund', 'resolved_rejected');

-- 1. USERS & PROFILES
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  phone TEXT,
  full_name TEXT NOT NULL,
  role user_role NOT NULL DEFAULT 'customer',
  status account_status NOT NULL DEFAULT 'active',
  preferred_locale TEXT NOT NULL DEFAULT 'en' CHECK (preferred_locale IN ('en', 'so')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE customer_profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  default_city TEXT DEFAULT 'Hargeisa',
  default_district TEXT,
  default_address TEXT,
  saved_addresses JSONB NOT NULL DEFAULT '[]'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE seller_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  business_name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  owner_representative TEXT NOT NULL,
  phone TEXT NOT NULL,
  city TEXT NOT NULL,
  district TEXT,
  description_en TEXT,
  description_so TEXT,
  logo_url TEXT,
  cover_url TEXT,
  verification_status verification_status NOT NULL DEFAULT 'pending',
  verification_notes TEXT,
  verified_at TIMESTAMPTZ,
  verified_by UUID REFERENCES users(id),
  subscription_plan_id UUID,
  is_featured BOOLEAN NOT NULL DEFAULT false,
  rating_avg NUMERIC(3,2) NOT NULL DEFAULT 0.00,
  rating_count INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE seller_verification_documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID NOT NULL REFERENCES seller_profiles(id) ON DELETE CASCADE,
  document_type TEXT NOT NULL, -- 'business_license', 'owner_id', 'tax_clearance'
  storage_path TEXT NOT NULL,  -- private bucket path
  file_name TEXT NOT NULL,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  reviewed_by UUID REFERENCES users(id),
  review_status verification_status NOT NULL DEFAULT 'pending'
);

-- 2. CATEGORIES & PRODUCTS
CREATE TABLE product_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_id UUID REFERENCES product_categories(id),
  slug TEXT UNIQUE NOT NULL,
  name_en TEXT NOT NULL,
  name_so TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  sort_order INT NOT NULL DEFAULT 0
);

CREATE TABLE products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID NOT NULL REFERENCES seller_profiles(id) ON DELETE CASCADE,
  category_id UUID NOT NULL REFERENCES product_categories(id),
  title_en TEXT NOT NULL,
  title_so TEXT NOT NULL,
  description_en TEXT NOT NULL,
  description_so TEXT NOT NULL,
  base_price_usd NUMERIC(12,2) NOT NULL CHECK (base_price_usd >= 0),
  discount_percent NUMERIC(5,2) NOT NULL DEFAULT 0 CHECK (discount_percent BETWEEN 0 AND 95),
  min_order_qty INT NOT NULL DEFAULT 1 CHECK (min_order_qty >= 1),
  stock_qty INT NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
  specifications JSONB NOT NULL DEFAULT '{}'::jsonb,
  city TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT false,
  is_promoted BOOLEAN NOT NULL DEFAULT false,
  rating_avg NUMERIC(3,2) NOT NULL DEFAULT 0.00,
  sales_count INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enforce verified seller gate at database level
CREATE OR REPLACE FUNCTION enforce_verified_seller_for_active_product()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.is_active = true THEN
    IF NOT EXISTS (
      SELECT 1 FROM seller_profiles
      WHERE id = NEW.seller_id AND verification_status = 'verified'
    ) THEN
      RAISE EXCEPTION 'Unverified sellers cannot publish active products';
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_enforce_verified_seller
BEFORE INSERT OR UPDATE ON products
FOR EACH ROW EXECUTE FUNCTION enforce_verified_seller_for_active_product();

CREATE TABLE product_variants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  sku TEXT UNIQUE NOT NULL,
  attributes JSONB NOT NULL, -- e.g. {"size":"L","color":"Emerald"} or {"grade":"12mm"}
  price_delta_usd NUMERIC(12,2) NOT NULL DEFAULT 0,
  stock_qty INT NOT NULL DEFAULT 0 CHECK (stock_qty >= 0)
);

CREATE TABLE product_media (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  media_type TEXT NOT NULL CHECK (media_type IN ('image', 'video')),
  url TEXT NOT NULL,
  sort_order INT NOT NULL DEFAULT 0
);

CREATE TABLE wholesale_tiers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  min_qty INT NOT NULL CHECK (min_qty >= 1),
  unit_price_usd NUMERIC(12,2) NOT NULL CHECK (unit_price_usd >= 0),
  UNIQUE (product_id, min_qty)
);

-- 3. CART, ORDERS & LOGISTICS
CREATE TABLE shopping_carts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE cart_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cart_id UUID NOT NULL REFERENCES shopping_carts(id) ON DELETE CASCADE,
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  variant_id UUID REFERENCES product_variants(id),
  quantity INT NOT NULL CHECK (quantity >= 1),
  added_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number TEXT UNIQUE NOT NULL,
  customer_id UUID NOT NULL REFERENCES users(id),
  seller_id UUID NOT NULL REFERENCES seller_profiles(id),
  stage order_stage NOT NULL DEFAULT 'order_placed',
  currency TEXT NOT NULL DEFAULT 'USD',
  subtotal_usd NUMERIC(12,2) NOT NULL,
  delivery_fee_usd NUMERIC(12,2) NOT NULL DEFAULT 0,
  commission_rate_pct NUMERIC(5,2) NOT NULL DEFAULT 5.00,
  commission_usd NUMERIC(12,2) NOT NULL DEFAULT 0,
  total_usd NUMERIC(12,2) NOT NULL,
  shipping_city TEXT NOT NULL,
  shipping_district TEXT,
  shipping_address TEXT NOT NULL,
  shipping_phone TEXT NOT NULL,
  is_delayed BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id UUID NOT NULL REFERENCES products(id),
  variant_label TEXT,
  quantity INT NOT NULL CHECK (quantity >= 1),
  unit_price_usd NUMERIC(12,2) NOT NULL,
  line_total_usd NUMERIC(12,2) NOT NULL
);

CREATE TABLE payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  provider payment_provider NOT NULL,
  status payment_status NOT NULL DEFAULT 'initiated',
  amount_usd NUMERIC(12,2) NOT NULL,
  provider_reference TEXT,
  payer_phone TEXT,
  verified_by UUID REFERENCES users(id),
  verified_at TIMESTAMPTZ,
  raw_webhook_payload JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_id UUID REFERENCES payments(id),
  order_id UUID REFERENCES orders(id),
  type TEXT NOT NULL CHECK (type IN ('charge', 'commission', 'seller_payout', 'refund', 'subscription')),
  amount_usd NUMERIC(12,2) NOT NULL,
  reference TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE delivery_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID UNIQUE NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  carrier_name TEXT,
  courier_contact TEXT,
  tracking_reference TEXT,
  estimated_delivery_date DATE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE delivery_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  delivery_id UUID NOT NULL REFERENCES delivery_records(id) ON DELETE CASCADE,
  stage order_stage NOT NULL,
  note TEXT,
  actor_id UUID REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. ENGAGEMENT, QUOTES, DISPUTES & REVENUE
CREATE TABLE reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  customer_id UUID NOT NULL REFERENCES users(id),
  order_id UUID REFERENCES orders(id),
  rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_id UUID NOT NULL REFERENCES users(id),
  recipient_id UUID NOT NULL REFERENCES users(id),
  product_id UUID REFERENCES products(id),
  body TEXT NOT NULL,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE quote_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL REFERENCES users(id),
  seller_id UUID NOT NULL REFERENCES seller_profiles(id),
  product_id UUID NOT NULL REFERENCES products(id),
  requested_qty INT NOT NULL CHECK (requested_qty >= 1),
  target_price_usd NUMERIC(12,2),
  delivery_city TEXT NOT NULL,
  notes TEXT,
  seller_quoted_unit_usd NUMERIC(12,2),
  seller_response TEXT,
  status quote_status NOT NULL DEFAULT 'open',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE disputes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id),
  customer_id UUID NOT NULL REFERENCES users(id),
  reason TEXT NOT NULL,
  status dispute_status NOT NULL DEFAULT 'open',
  admin_resolution TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  monthly_fee_usd NUMERIC(10,2) NOT NULL,
  commission_discount_pct NUMERIC(5,2) NOT NULL DEFAULT 0,
  promoted_slots INT NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE promotions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID REFERENCES products(id) ON DELETE CASCADE,
  seller_id UUID REFERENCES seller_profiles(id) ON DELETE CASCADE,
  placement TEXT NOT NULL CHECK (placement IN ('hero', 'featured_product', 'featured_store')),
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  fee_usd NUMERIC(10,2) NOT NULL DEFAULT 0
);

CREATE TABLE platform_commissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID UNIQUE REFERENCES product_categories(id),
  commission_pct NUMERIC(5,2) NOT NULL CHECK (commission_pct BETWEEN 0 AND 30),
  updated_by UUID REFERENCES users(id),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5. ROW-LEVEL SECURITY (RLS) POLICIES
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE seller_verification_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Users see only themselves unless admin
CREATE POLICY users_self_select ON users FOR SELECT
  USING (auth.uid() = id OR EXISTS (SELECT 1 FROM users u WHERE u.id = auth.uid() AND u.role = 'admin'));

-- Orders visible to owning customer, owning seller, or admin
CREATE POLICY orders_access_select ON orders FOR SELECT
  USING (
    customer_id = auth.uid()
    OR EXISTS (SELECT 1 FROM seller_profiles sp WHERE sp.id = orders.seller_id AND sp.user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM users u WHERE u.id = auth.uid() AND u.role = 'admin')
  );

-- Verification docs visible only to owning seller or admin
CREATE POLICY docs_strict_select ON seller_verification_documents FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM seller_profiles sp WHERE sp.id = seller_id AND sp.user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM users u WHERE u.id = auth.uid() AND u.role = 'admin')
  );
