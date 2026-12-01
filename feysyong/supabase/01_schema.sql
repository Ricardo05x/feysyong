-- 1. Kolom email
alter table public.profiles    add column email text;
alter table public.submissions add column email text;

-- 2. Isi data lama
update public.profiles p set email = u.email
from auth.users u where u.id = p.id;

update public.submissions s set email = p.email
from public.profiles p where p.id = s.user_id;

-- 3. Pendaftaran baru: simpan email di profil
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email, umkm_name, role, lokasi, sektor, omzet)
  values (
    new.id,
    new.email,
    trim(new.raw_user_meta_data->>'umkm_name'),
    case when new.raw_user_meta_data->>'role' = 'employee' then 'employee' else 'owner' end,
    nullif(new.raw_user_meta_data->>'lokasi', ''),
    nullif(new.raw_user_meta_data->>'sektor', ''),
    nullif(new.raw_user_meta_data->>'omzet', '')::bigint
  );
  return new;
end $$;

-- 4. Submission baru: salin email otomatis dari profil
--    (tanpa mengubah fungsi submit_assessment)
create or replace function public.set_submission_email()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  select email into new.email from public.profiles where id = new.user_id;
  return new;
end $$;

create trigger submissions_set_email
  before insert on public.submissions
  for each row execute function public.set_submission_email();
