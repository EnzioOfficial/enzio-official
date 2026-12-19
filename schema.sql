-- Skema awal database Enzio Official.
-- Jalankan di Supabase SQL Editor setelah membuat project.
-- RLS aktif; kebijakan akses perlu disesuaikan setelah alur login admin/teknisi ditetapkan.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'technician'
    check (role in ('admin','technician')),
  created_at timestamptz not null default now()
);

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  phone text,
  address text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.materials (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  unit text not null default 'pcs',
  stock numeric not null default 0 check (stock >= 0),
  minimum_stock numeric not null default 0,
  purchase_price numeric not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid references public.customers(id) on delete set null,
  invoice_no text unique,
  job_date date not null default current_date,
  job_type text,
  ac_brand text,
  ac_capacity text,
  status text not null default 'Selesai',
  revenue numeric not null default 0,
  material_cost numeric not null default 0,
  warranty_until date,
  follow_up_date date,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.job_materials (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs(id) on delete cascade,
  material_id uuid not null references public.materials(id),
  quantity numeric not null check (quantity > 0),
  unit_price numeric not null default 0
);

create table if not exists public.cash_transactions (
  id uuid primary key default gen_random_uuid(),
  job_id uuid references public.jobs(id) on delete set null,
  transaction_type text not null check (transaction_type in ('income','expense')),
  amount numeric not null check (amount >= 0),
  description text,
  received_by uuid references auth.users(id),
  transaction_date date not null default current_date,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.customers enable row level security;
alter table public.materials enable row level security;
alter table public.jobs enable row level security;
alter table public.job_materials enable row level security;
alter table public.cash_transactions enable row level security;

-- Kebijakan produksi belum dibuka secara umum.
-- Tambahkan policy berbasis role setelah akun admin pertama dibuat.
