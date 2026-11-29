
-- ============================================================================
-- TABLES
-- ============================================================================

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null default '',
  role text not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.establishments (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  type text not null, -- e.g. 'Karinderya', 'Food stall', 'Small restaurant'
  address text not null default '',
  hours text not null default '',
  contact text not null default '',
  image_url text,
  rating numeric(2, 1) not null default 0.0,
  review_count int not null default 0,
  price_range text not null default '',
  lat double precision,
  lng double precision,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.meals (
  id uuid primary key default gen_random_uuid(),
  establishment_id uuid not null references public.establishments(id) on delete cascade,
  name text not null,
  price numeric(10, 2) not null check (price >= 0),
  category text not null default 'Other', -- 'Rice meals', 'Ulam', 'Silog', 'Merienda', 'Drinks', 'Other'
  image_url text,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  establishment_id uuid not null references public.establishments(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  rating int not null check (rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.saved_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  establishment_id uuid references public.establishments(id) on delete cascade,
  meal_id uuid references public.meals(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint saved_items_target_check check (
    establishment_id is not null or meal_id is not null
  )
);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  establishment_id uuid references public.establishments(id) on delete set null,
  place_name text not null,
  submitted_by uuid not null references public.profiles(id) on delete cascade,
  type text not null check (
    type in ('price_change', 'menu_update', 'new_listing', 'business_info')
  ),
  status text not null default 'pending' check (
    status in ('pending', 'approved', 'changes_requested', 'rejected')
  ),
  -- Array of diff rows: [{"label": "...", "current": "₱65", "submitted": "₱70", "changed": true}]
  payload jsonb not null default '[]'::jsonb,
  admin_note text,
  reviewed_by uuid references public.profiles(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  submission_id uuid references public.submissions(id) on delete cascade,
  status text not null check (
    status in ('pending', 'approved', 'changes_requested', 'rejected')
  ),
  title text not null,
  message text not null,
  unread boolean not null default true,
  created_at timestamptz not null default now()
);

-- ============================================================================
-- INDEXES
-- ============================================================================

create index if not exists idx_meal_establishment_id
  on public.meals (establishment_id);

create index if not exists idx_reviews_establishment_created
  on public.reviews (establishment_id, created_at desc);

create index if not exists idx_saved_items_user_id
  on public.saved_items (user_id);

create index if not exists idx_submissions_status_created
  on public.submissions (status, created_at desc);

create index if not exists idx_submissions_reviewed_at
  on public.submissions (reviewed_at desc)
  where reviewed_at is not null;

create index if not exists idx_submissions_submitted_by
  on public.submissions (submitted_by, created_at desc);

create index if not exists idx_notifications_user_created
  on public.notifications (user_id, created_at desc);

-- ============================================================================
-- FUNCTIONS & TRIGGERS
-- ============================================================================

-- Automatically create a profile row whenever a user registers via Supabase Auth.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, name, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'name', ''),
    'user'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Check if the signed-in user is an admin without triggering RLS recursion.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'admin'
  );
$$;

-- Recompute establishment rating and review_count whenever reviews change.
create or replace function public.refresh_establishment_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  target_id uuid := coalesce(new.establishment_id, old.establishment_id);
begin
  update public.establishments
  set
    rating = coalesce(
      (select round(avg(rating)::numeric, 1) from public.reviews where establishment_id = target_id),
      0.0
    ),
    review_count = (select count(*) from public.reviews where establishment_id = target_id),
    updated_at = now()
  where id = target_id;
  return null;
end;
$$;

drop trigger if exists on_review_change on public.reviews;
create trigger on_review_change
  after insert or update or delete on public.reviews
  for each row execute function public.refresh_establishment_rating();

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.establishments enable row level security;
alter table public.meals enable row level security;
alter table public.reviews enable row level security;
alter table public.saved_items enable row level security;
alter table public.submissions enable row level security;
alter table public.notifications enable row level security;

-- Profiles
drop policy if exists "Profiles are readable by owner or admin" on public.profiles;
create policy "Profiles are readable by owner or admin"
  on public.profiles for select
  using (auth.uid() = id or public.is_admin());

drop policy if exists "Users can update own name only" on public.profiles;
create policy "Users can update own name only"
  on public.profiles for update
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and role = (select p.role from public.profiles p where p.id = auth.uid())
  );

-- Establishments & meals (public read, admin write)
drop policy if exists "Establishments are publicly readable" on public.establishments;
create policy "Establishments are publicly readable"
  on public.establishments for select
  using (true);

drop policy if exists "Admins manage establishments" on public.establishments;
create policy "Admins manage establishments"
  on public.establishments for all
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "Meals are publicly readable" on public.meals;
create policy "Meals are publicly readable"
  on public.meals for select
  using (true);

drop policy if exists "Admins manage meals" on public.meals;
create policy "Admins manage meals"
  on public.meals for all
  using (public.is_admin())
  with check (public.is_admin());

-- Reviews
drop policy if exists "Reviews are publicly readable" on public.reviews;
create policy "Reviews are publicly readable"
  on public.reviews for select
  using (true);

drop policy if exists "Authenticated users can create reviews" on public.reviews;
create policy "Authenticated users can create reviews"
  on public.reviews for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own reviews" on public.reviews;
drop policy if exists "Users can update or delete own reviews" on public.reviews;
create policy "Users can update own reviews"
  on public.reviews for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users or admins can delete reviews" on public.reviews;
create policy "Users or admins can delete reviews"
  on public.reviews for delete
  using (auth.uid() = user_id or public.is_admin());

-- Saved items
drop policy if exists "Users manage own saved items" on public.saved_items;
create policy "Users manage own saved items"
  on public.saved_items for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Submissions
drop policy if exists "Users read own submissions and admins read all" on public.submissions;
create policy "Users read own submissions and admins read all"
  on public.submissions for select
  using (auth.uid() = submitted_by or public.is_admin());

drop policy if exists "Authenticated users can submit pending entries" on public.submissions;
create policy "Authenticated users can submit pending entries"
  on public.submissions for insert
  with check (
    auth.uid() = submitted_by
    and status = 'pending'
  );

drop policy if exists "Admins review submissions" on public.submissions;
create policy "Admins review submissions"
  on public.submissions for update
  using (public.is_admin())
  with check (public.is_admin());

-- Notifications
drop policy if exists "Users read own notifications" on public.notifications;
create policy "Users read own notifications"
  on public.notifications for select
  using (auth.uid() = user_id);

drop policy if exists "Users mark own notifications read" on public.notifications;
create policy "Users mark own notifications read"
  on public.notifications for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Admins create notifications" on public.notifications;
create policy "Admins create notifications"
  on public.notifications for insert
  with check (public.is_admin());