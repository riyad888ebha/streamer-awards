-- Plak dit in Supabase > SQL Editor > Run
create table if not exists votes(
  id bigserial primary key,
  voter text not null,
  category text not null,
  nominee text not null,
  created_at timestamptz default now(),
  unique(voter, category)
);
alter table votes enable row level security;  -- niemand kan de tabel direct lezen/schrijven

create or replace function cast_votes(p_voter text, p_votes jsonb)
returns void language plpgsql security definer set search_path=public as $$
declare k text; begin
  if now() > timestamptz '2026-12-11 03:30:00+01' then raise exception 'Voting is closed'; end if;
  if length(trim(p_voter)) < 2 then raise exception 'Name required'; end if;
  for k in select jsonb_object_keys(p_votes) loop
    insert into votes(voter,category,nominee) values (lower(trim(p_voter)),k,p_votes->>k)
    on conflict (voter,category) do update set nominee=excluded.nominee;
  end loop;
end $$;

create or replace function admin_votes(pw text)
returns table(voter text, category text, nominee text, created_at timestamptz)
language plpgsql security definer set search_path=public as $$
begin
  if pw <> 'riyadishere' then raise exception 'Wrong password'; end if;
  return query select v.voter,v.category,v.nominee,v.created_at from votes v order by v.created_at desc;
end $$;

grant execute on function cast_votes(text,jsonb), admin_votes(text) to anon;
