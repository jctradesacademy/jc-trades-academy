-- Run this in Supabase SQL Editor.
-- Then create your first account through the website and promote it to admin
-- using the final UPDATE statement below.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  is_admin boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.courses (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  price_ugx integer not null default 0,
  is_premium boolean not null default false,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  lesson_number integer not null,
  title text not null,
  content text not null default '',
  video_url text,
  sort_order integer not null default 0,
  is_preview boolean not null default false,
  created_at timestamptz not null default now(),
  unique(course_id, lesson_number)
);

create table if not exists public.enrollments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','comped')),
  transaction_ref text,
  created_at timestamptz not null default now(),
  unique(user_id, course_id)
);

create or replace function public.is_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(select 1 from public.profiles where id = auth.uid() and is_admin = true);
$$;

alter table public.profiles enable row level security;
alter table public.courses enable row level security;
alter table public.lessons enable row level security;
alter table public.enrollments enable row level security;

create policy "Profiles readable by owner or admin"
on public.profiles for select using (id = auth.uid() or public.is_admin());
create policy "Users can create own profile"
on public.profiles for insert with check (id = auth.uid());
create policy "Users can update own basic profile"
on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());

create policy "Published courses are visible"
on public.courses for select using (is_published = true or public.is_admin());
create policy "Admins manage courses"
on public.courses for all using (public.is_admin()) with check (public.is_admin());

create policy "First three lessons or enrolled lessons are visible"
on public.lessons for select using (
  public.is_admin()
  or lesson_number <= 3
  or exists (
    select 1 from public.enrollments e
    where e.course_id = lessons.course_id
      and e.user_id = auth.uid()
      and e.payment_status in ('paid','comped')
  )
);
create policy "Admins manage lessons"
on public.lessons for all using (public.is_admin()) with check (public.is_admin());

create policy "Users see own enrollments"
on public.enrollments for select using (user_id = auth.uid() or public.is_admin());
create policy "Admins manage enrollments"
on public.enrollments for all using (public.is_admin()) with check (public.is_admin());

-- ACCESS RULE:
-- Lessons 1, 2 and 3 in every course are free.
-- Lesson 4 onward is protected by row-level security until a paid/comped
-- enrollment exists for that student and course.
-- Admin lesson creation in the website assigns lesson numbers automatically.

-- IMPORTANT: Replace the email with your own registered student email.
-- Run only after creating your account on the website:
-- update public.profiles
-- set is_admin = true
-- where id = (select id from auth.users where email = 'YOUR_EMAIL_HERE');
