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

create table if not exists public.photos (
  id uuid primary key default gen_random_uuid(),
  establishment_id uuid references public.establishments(id) on delete cascade,
  meal_id uuid references public.meals(id) on delete cascade,
  uploaded_by uuid not null references public.profiles(id) on delete cascade,
  storage_path text not null unique, -- path inside the 'photos' bucket: {user_id}/{file}
  caption text not null default '',
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  constraint photos_target_check check (
    establishment_id is not null or meal_id is not null
  )
);

-- ============================================================================
-- STORAGE BUCKETS
-- ============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'photos',
  'photos',
  true,
  5242880, -- 5 MB
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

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

create index if not exists idx_photos_establishment
  on public.photos (establishment_id, sort_order, created_at);

create index if not exists idx_photos_meal
  on public.photos (meal_id, sort_order, created_at);

create index if not exists idx_photos_uploaded_by
  on public.photos (uploaded_by);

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

-- Approve a pending submission, publish changes to establishments/meals
-- (including lat/lng coordinates), and notify the submitter.
drop function if exists public.approve_submission(uuid);
create or replace function public.approve_submission(p_submission_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sub public.submissions%rowtype;
  v_est_id uuid;
  v_name text;
  v_type text;
  v_address text;
  v_hours text;
  v_contact text;
  v_price_range text;
  v_lat double precision;
  v_lng double precision;
  v_elem jsonb;
  v_label text;
  v_submitted text;
  v_changed boolean;
  v_coord_parts text[];
  v_price numeric(10, 2);
  v_meal_id uuid;
  v_dishes jsonb;
  v_dishes_text text;
  v_dish jsonb;
  v_dish_part text;
  v_dish_match text[];
  v_dish_name text;
  v_dish_price_raw text;
  v_notif_title text;
begin
  if not public.is_admin() then
    raise exception 'Admin access required';
  end if;

  select * into v_sub
  from public.submissions
  where id = p_submission_id
  for update;

  if not found then
    raise exception 'Submission not found: %', p_submission_id;
  end if;

  v_est_id := v_sub.establishment_id;

  if v_sub.type <> 'new_listing' and v_est_id is null then
    select id into v_est_id
    from public.establishments
    where lower(name) = lower(trim(v_sub.place_name))
    limit 1;
  end if;

  if v_sub.type = 'new_listing' then
    for v_elem in select * from jsonb_array_elements(v_sub.payload)
    loop
      v_label := lower(trim(coalesce(v_elem ->> 'label', '')));
      v_submitted := trim(coalesce(v_elem ->> 'submitted', ''));

      if v_label = 'name' and v_submitted <> '' then
        v_name := v_submitted;
      elsif v_label = 'type' and v_submitted <> '' then
        v_type := v_submitted;
      elsif v_label in ('location', 'address') then
        v_address := v_submitted;
      elsif v_label = 'hours' then
        v_hours := v_submitted;
      elsif v_label = 'contact' then
        v_contact := v_submitted;
      elsif v_label = 'price range' then
        v_price_range := v_submitted;
      elsif v_label = 'dishes' then
        if jsonb_typeof(v_elem -> 'dishes') = 'array' then
          v_dishes := v_elem -> 'dishes';
        end if;
        if v_submitted <> '' then
          v_dishes_text := v_submitted;
        end if;
      elsif v_label in ('latitude', 'lat')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -90 and 90 then
        v_lat := v_submitted::double precision;
      elsif v_label in ('longitude', 'lng', 'lon', 'long')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -180 and 180 then
        v_lng := v_submitted::double precision;
      elsif v_label in ('coordinates', 'coords', 'map pin', 'pin')
        and v_submitted <> '' then
        v_coord_parts := regexp_split_to_array(v_submitted, '[\s,;]+');
        if array_length(v_coord_parts, 1) = 2 then
          if v_lat is null
            and v_coord_parts[1] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[1]::double precision between -90 and 90 then
            v_lat := v_coord_parts[1]::double precision;
          end if;
          if v_lng is null
            and v_coord_parts[2] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[2]::double precision between -180 and 180 then
            v_lng := v_coord_parts[2]::double precision;
          end if;
        end if;
      end if;
    end loop;

    insert into public.establishments (
      name, type, address, hours, contact, price_range, lat, lng
    )
    values (
      coalesce(nullif(v_name, ''), v_sub.place_name),
      coalesce(nullif(v_type, ''), 'Karinderya'),
      coalesce(v_address, ''),
      coalesce(v_hours, ''),
      coalesce(v_contact, ''),
      coalesce(v_price_range, ''),
      v_lat,
      v_lng
    )
    returning id into v_est_id;

    if v_dishes is not null and jsonb_array_length(v_dishes) > 0 then
      for v_dish in select * from jsonb_array_elements(v_dishes)
      loop
        v_dish_name := trim(coalesce(v_dish ->> 'name', ''));
        v_dish_price_raw := trim(coalesce(v_dish ->> 'price', ''));
        if v_dish_name = ''
          or v_dish_price_raw !~ '^₱?\s*[0-9]+(\.[0-9]+)?$' then
          continue;
        end if;

        v_price := regexp_replace(v_dish_price_raw, '[^0-9.]', '', 'g')::numeric(10, 2);

        select id into v_meal_id
        from public.meals
        where establishment_id = v_est_id
          and lower(name) = lower(v_dish_name)
        limit 1;

        if v_meal_id is null then
          insert into public.meals (establishment_id, name, price)
          values (v_est_id, v_dish_name, v_price);
        end if;
      end loop;
    elsif v_dishes_text is not null and v_dishes_text <> '' then
      foreach v_dish_part in array string_to_array(v_dishes_text, ';')
      loop
        v_dish_match := regexp_match(
          trim(v_dish_part),
          '^(.*)\s*[–-]\s*₱?\s*([0-9]+(?:\.[0-9]+)?)$'
        );
        if v_dish_match is null then
          continue;
        end if;

        v_dish_name := trim(v_dish_match[1]);
        if v_dish_name = '' then
          continue;
        end if;

        v_price := v_dish_match[2]::numeric(10, 2);

        select id into v_meal_id
        from public.meals
        where establishment_id = v_est_id
          and lower(name) = lower(v_dish_name)
        limit 1;

        if v_meal_id is null then
          insert into public.meals (establishment_id, name, price)
          values (v_est_id, v_dish_name, v_price);
        end if;
      end loop;
    end if;

  elsif v_sub.type = 'business_info' and v_est_id is not null then
    for v_elem in select * from jsonb_array_elements(v_sub.payload)
    loop
      v_changed := coalesce((v_elem ->> 'changed')::boolean, false);
      if not v_changed then
        continue;
      end if;

      v_label := lower(trim(coalesce(v_elem ->> 'label', '')));
      v_submitted := trim(coalesce(v_elem ->> 'submitted', ''));

      if v_label = 'name' and v_submitted <> '' then
        v_name := v_submitted;
      elsif v_label = 'type' and v_submitted <> '' then
        v_type := v_submitted;
      elsif v_label in ('location', 'address') and v_submitted <> '' and v_submitted <> '—' then
        v_address := v_submitted;
      elsif v_label = 'hours' and v_submitted <> '' and v_submitted <> '—' then
        v_hours := v_submitted;
      elsif v_label = 'contact' and v_submitted <> '' and v_submitted <> '—' then
        v_contact := v_submitted;
      elsif v_label = 'price range' and v_submitted <> '' and v_submitted <> '—' then
        v_price_range := v_submitted;
      elsif v_label in ('latitude', 'lat')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -90 and 90 then
        v_lat := v_submitted::double precision;
      elsif v_label in ('longitude', 'lng', 'lon', 'long')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -180 and 180 then
        v_lng := v_submitted::double precision;
      elsif v_label in ('coordinates', 'coords', 'map pin', 'pin')
        and v_submitted <> '' then
        v_coord_parts := regexp_split_to_array(v_submitted, '[\s,;]+');
        if array_length(v_coord_parts, 1) = 2 then
          if v_lat is null
            and v_coord_parts[1] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[1]::double precision between -90 and 90 then
            v_lat := v_coord_parts[1]::double precision;
          end if;
          if v_lng is null
            and v_coord_parts[2] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[2]::double precision between -180 and 180 then
            v_lng := v_coord_parts[2]::double precision;
          end if;
        end if;
      end if;
    end loop;

    update public.establishments
    set
      name = coalesce(v_name, name),
      type = coalesce(v_type, type),
      address = coalesce(v_address, address),
      hours = coalesce(v_hours, hours),
      contact = coalesce(v_contact, contact),
      price_range = coalesce(v_price_range, price_range),
      lat = coalesce(v_lat, lat),
      lng = coalesce(v_lng, lng),
      updated_at = now()
    where id = v_est_id;

  elsif v_sub.type in ('price_change', 'menu_update') and v_est_id is not null then
    for v_elem in select * from jsonb_array_elements(v_sub.payload)
    loop
      v_changed := coalesce((v_elem ->> 'changed')::boolean, false);
      if not v_changed then
        continue;
      end if;

      v_label := trim(coalesce(v_elem ->> 'label', ''));
      v_submitted := regexp_replace(coalesce(v_elem ->> 'submitted', ''), '[^0-9.]', '', 'g');
      if v_label = '' or v_submitted = '' or v_submitted !~ '^[0-9]+(\.[0-9]+)?$' then
        continue;
      end if;

      v_price := v_submitted::numeric(10, 2);

      select id into v_meal_id
      from public.meals
      where establishment_id = v_est_id
        and lower(name) = lower(v_label)
      limit 1;

      if v_meal_id is not null then
        update public.meals
        set price = v_price, updated_at = now()
        where id = v_meal_id;
      else
        insert into public.meals (establishment_id, name, price)
        values (v_est_id, v_label, v_price);
      end if;
    end loop;
  end if;

  update public.submissions
  set
    status = 'approved',
    reviewed_at = now(),
    reviewed_by = auth.uid(),
    establishment_id = coalesce(v_est_id, establishment_id)
  where id = p_submission_id;

  v_notif_title := case v_sub.type
    when 'price_change' then 'Price change approved'
    when 'menu_update' then 'Menu update approved'
    when 'new_listing' then 'Submission approved'
    when 'business_info' then 'Business info approved'
    else 'Submission approved'
  end;

  if v_sub.submitted_by is not null then
    insert into public.notifications (user_id, submission_id, status, title, message)
    values (v_sub.submitted_by, v_sub.id, 'approved', v_notif_title, v_sub.place_name);
  end if;
end;
$$;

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
alter table public.photos enable row level security;

-- Profiles
drop policy if exists "Profiles are readable by owner or admin" on public.profiles;
drop policy if exists "Authenticated users can read profiles" on public.profiles;
create policy "Authenticated users can read profiles"
  on public.profiles for select
  to authenticated
  using (true);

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

-- Photos
drop policy if exists "Photos are publicly readable" on public.photos;
create policy "Photos are publicly readable"
  on public.photos for select
  using (true);

drop policy if exists "Authenticated users can add own photos" on public.photos;
create policy "Authenticated users can add own photos"
  on public.photos for insert
  with check (auth.uid() = uploaded_by);

drop policy if exists "Owners or admins update photos" on public.photos;
create policy "Owners or admins update photos"
  on public.photos for update
  using (auth.uid() = uploaded_by or public.is_admin())
  with check (auth.uid() = uploaded_by or public.is_admin());

drop policy if exists "Owners or admins delete photos" on public.photos;
create policy "Owners or admins delete photos"
  on public.photos for delete
  using (auth.uid() = uploaded_by or public.is_admin());

-- ============================================================================
-- STORAGE RLS (storage.objects, bucket 'photos')
-- Files must be uploaded under a folder named after the user's id.
-- ============================================================================

drop policy if exists "Photos bucket is publicly readable" on storage.objects;
create policy "Photos bucket is publicly readable"
  on storage.objects for select
  using (bucket_id = 'photos');

drop policy if exists "Users upload to own photos folder" on storage.objects;
create policy "Users upload to own photos folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Owners or admins delete photo files" on storage.objects;
create policy "Owners or admins delete photo files"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'photos'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );