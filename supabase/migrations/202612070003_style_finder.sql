create table public.style_finder_profiles (
 user_id uuid primary key references auth.users on delete cascade,
 state jsonb not null check(jsonb_typeof(state)='object' and octet_length(state::text)<12000),
 updated_at timestamptz not null default now()
);
alter table public.style_finder_profiles enable row level security;
create policy owner on public.style_finder_profiles for all to authenticated
 using(user_id=auth.uid()) with check(user_id=auth.uid());

create function public.save_style_finder(preferences_state jsonb, style_names text[], apply_profile boolean)
 returns void language plpgsql security invoker set search_path='' as $$
begin
 insert into public.style_finder_profiles(user_id,state,updated_at) values(auth.uid(),preferences_state,now())
 on conflict(user_id) do update set state=excluded.state,updated_at=excluded.updated_at;
 if apply_profile then
   insert into public.profiles(id,preferences) values(auth.uid(),jsonb_build_object(
     'aesthetics',style_names,'colors',preferences_state->'colors','fits',preferences_state->'fits','occasions',preferences_state->'occasions'))
   on conflict(id) do update set preferences=public.profiles.preferences || excluded.preferences;
 end if;
end $$;
revoke all on function public.save_style_finder(jsonb,text[],boolean) from public;
grant execute on function public.save_style_finder(jsonb,text[],boolean) to authenticated;

create or replace function public.export_my_data() returns jsonb language sql security invoker set search_path='' as $$
 select jsonb_build_object(
 'profiles',(select coalesce(jsonb_agg(p),'[]') from public.profiles p where id=auth.uid()),
 'clothing',(select coalesce(jsonb_agg(c),'[]') from public.clothing_items c where user_id=auth.uid()),
 'outfits',(select coalesce(jsonb_agg(o),'[]') from public.outfits o where user_id=auth.uid()),
 'outfit_items',(select coalesce(jsonb_agg(i),'[]') from public.outfit_items i),
 'fit_checks',(select coalesce(jsonb_agg(f),'[]') from public.fit_checks f where user_id=auth.uid()),
 'usage',(select coalesce(jsonb_agg(u),'[]') from public.ai_usage u where user_id=auth.uid()),
 'studio_drafts',(select coalesce(jsonb_agg(d),'[]') from public.outfit_drafts d where user_id=auth.uid()),
 'style_finder',(select coalesce(jsonb_agg(s),'[]') from public.style_finder_profiles s where user_id=auth.uid()));
$$;
