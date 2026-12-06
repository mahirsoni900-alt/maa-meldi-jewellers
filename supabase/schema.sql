-- Maa Meldi Jewellers database schema (Supabase / PostgreSQL)
-- Run this file in Supabase Dashboard -> SQL Editor.
-- Customer, order and payment tables intentionally have no public client policies.
-- Use a trusted server/Edge Function with the Supabase service role for checkout writes.

create extension if not exists pgcrypto;

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  category text not null check (category in ('Gold','Diamond','Silver','Bridal','Other')),
  sku text unique,
  price_inr numeric(12,2) not null default 0 check (price_inr >= 0),
  image_url text,
  stock_quantity integer not null default 0 check (stock_quantity >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  phone text not null,
  email text,
  created_at timestamptz not null default now(),
  unique (phone)
);

create table if not exists public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers(id) on delete cascade,
  address_line text not null,
  city text not null,
  state text not null default 'Gujarat',
  postal_code text,
  landmark text,
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  customer_id uuid not null references public.customers(id),
  shipping_address_id uuid references public.customer_addresses(id),
  subtotal_inr numeric(12,2) not null check (subtotal_inr >= 0),
  shipping_inr numeric(12,2) not null default 0 check (shipping_inr >= 0),
  total_inr numeric(12,2) not null check (total_inr >= 0),
  currency char(3) not null default 'INR' check (currency = 'INR'),
  order_status text not null default 'pending'
    check (order_status in ('pending','confirmed','processing','shipped','delivered','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id),
  product_name text not null,
  sku text,
  unit_price_inr numeric(12,2) not null check (unit_price_inr >= 0),
  quantity integer not null check (quantity > 0),
  line_total_inr numeric(12,2) not null check (line_total_inr >= 0)
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  provider text not null check (provider in ('razorpay','upi','cash')),
  provider_payment_id text unique,
  provider_order_id text,
  amount_inr numeric(12,2) not null check (amount_inr >= 0),
  currency char(3) not null default 'INR' check (currency = 'INR'),
  payment_status text not null default 'created'
    check (payment_status in ('created','pending','authorized','paid','failed','refunded')),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists products_category_active_idx on public.products(category, is_active);
create index if not exists orders_customer_created_idx on public.orders(customer_id, created_at desc);
create index if not exists order_items_order_idx on public.order_items(order_id);
create index if not exists payments_order_idx on public.payments(order_id);

-- Public visitors can view active products only. No public write access.
alter table public.products enable row level security;
drop policy if exists "Anyone can view active products" on public.products;
create policy "Anyone can view active products"
  on public.products for select
  using (is_active = true);

-- Enable RLS and intentionally add no anon/authenticated policies to private tables.
alter table public.customers enable row level security;
alter table public.customer_addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payments enable row level security;

