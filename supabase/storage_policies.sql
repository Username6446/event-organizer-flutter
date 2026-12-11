-- Хмарне сховище Eventory (Supabase Storage).
-- Виконайте скрипт у Supabase: SQL Editor → New query → Run.

-- 1. Публічний bucket для зображень: ліміт 5 МБ і лише формати зображень.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'eventory',
  'eventory',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- 2. Читання: будь-хто може відкрити файл за публічним посиланням.
create policy "Eventory: public read"
on storage.objects for select
to public
using (bucket_id = 'eventory');

-- 3. Завантаження: дозволено без автентифікації Supabase (допустимо для
--    навчального проєкту за методичкою), але лише зображення в bucket eventory.
create policy "Eventory: upload images"
on storage.objects for insert
to anon, authenticated
with check (
  bucket_id = 'eventory'
  and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp', 'gif')
);

-- Змінювати й видаляти файли з клієнта заборонено: політик update/delete немає.
