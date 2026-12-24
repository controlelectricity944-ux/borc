-- Bina adlarını dəyişmək üçün. Supabase -> SQL Editor -> bir dəfə işə salın.
-- Mövcud cədvəllərə və məlumatlara toxunmur.

create table if not exists public.building_names (
  building_id int primary key check (building_id between 1 and 12),
  label text not null check (char_length(label) between 1 and 20)
);
-- Cədvələ birbaşa giriş bağlıdır, yalnız aşağıdakı funksiyalar işləyir
alter table public.building_names enable row level security;

create or replace function public.get_building_names()
returns json language sql security definer set search_path = public as $$
  select coalesce(json_object_agg(building_id, label), '{}'::json) from public.building_names;
$$;

create or replace function public.set_building_name(p_token text, p_building int, p_label text)
returns void language plpgsql security definer set search_path = public as $$
declare r jsonb;
begin
  -- Rolu mövcud get_data funksiyası ilə yoxlayırıq
  execute format('select (public.get_data(p_token => %L))::jsonb', p_token) into r;
  if coalesce(r->'me'->>'role', '') not in ('admin', 'super_admin') then
    raise exception 'İcazə yoxdur';
  end if;
  insert into public.building_names (building_id, label)
  values (p_building, btrim(p_label))
  on conflict (building_id) do update set label = excluded.label;
end;
$$;

grant execute on function public.get_building_names() to anon, authenticated;
grant execute on function public.set_building_name(text, int, text) to anon, authenticated;

notify pgrst, 'reload schema';
