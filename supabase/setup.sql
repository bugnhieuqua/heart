-- =====================================================================
-- SUPABASE SETUP SCRIPT — THƯ VIỆN HỌC LIỆU 3D & VIDEO (LMS)
-- Chạy một lần trong Supabase Dashboard → SQL Editor
-- An toàn khi chạy lại nhiều lần (idempotent)
-- =====================================================================

-- 1. Tạo bảng lưu danh sách học liệu
create table if not exists public.lms_assets (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text default 'Chung',
  type text not null check (type in ('3d', 'video')),
  format text not null,
  file_url text not null,
  file_path text not null,
  thumb_url text,
  thumb_path text,
  file_size bigint default 0,
  annotations jsonb default '[]'::jsonb,
  created_at timestamptz default now()
);

alter table public.lms_assets
  add column if not exists annotations jsonb default '[]'::jsonb;

create index if not exists idx_lms_assets_created_at
  on public.lms_assets (created_at desc);

-- 2. Bật bảo mật RLS: Ai cũng xem được, chỉ Admin đăng nhập mới được thêm/xóa
alter table public.lms_assets enable row level security;

drop policy if exists "Public read assets" on public.lms_assets;
create policy "Public read assets"
  on public.lms_assets for select
  using (true);

drop policy if exists "Admin insert assets" on public.lms_assets;
create policy "Admin insert assets"
  on public.lms_assets for insert
  to authenticated
  with check (true);

drop policy if exists "Admin update assets" on public.lms_assets;
create policy "Admin update assets"
  on public.lms_assets for update
  to authenticated
  using (true)
  with check (true);

drop policy if exists "Admin delete assets" on public.lms_assets;
create policy "Admin delete assets"
  on public.lms_assets for delete
  to authenticated
  using (true);

-- 3. Tạo Storage Bucket công khai tên 'lms-assets'
insert into storage.buckets (id, name, public)
values ('lms-assets', 'lms-assets', true)
on conflict (id) do nothing;

drop policy if exists "Public read storage" on storage.objects;
create policy "Public read storage"
  on storage.objects for select
  using (bucket_id = 'lms-assets');

drop policy if exists "Admin upload storage" on storage.objects;
create policy "Admin upload storage"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'lms-assets');

drop policy if exists "Admin delete storage" on storage.objects;
create policy "Admin delete storage"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'lms-assets');

-- 4. Cấp quyền & làm mới Schema Cache cho API ngay lập tức
grant usage on schema public to anon, authenticated;
grant select on table public.lms_assets to anon, authenticated;
grant insert, update, delete on table public.lms_assets to authenticated;

notify pgrst, 'reload schema';
