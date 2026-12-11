-- User-controlled memory and history; never automatically inferred from conversations.
create table public.intelligence_workspaces (
 user_id uuid primary key references auth.users on delete cascade,
 document jsonb not null check(jsonb_typeof(document)='object' and octet_length(document::text)<1000000),
 updated_at timestamptz not null default now()
);
alter table public.intelligence_workspaces enable row level security;
create policy owner on public.intelligence_workspaces for all to authenticated
 using(user_id=auth.uid()) with check(user_id=auth.uid());
create function public.save_intelligence_workspace(intelligence_document jsonb) returns void
 language plpgsql security invoker set search_path='' as $$
begin
 if jsonb_typeof(intelligence_document->'conversations') is distinct from 'array'
 or jsonb_typeof(intelligence_document->'moments') is distinct from 'array' then raise exception 'Invalid intelligence document'; end if;
 if jsonb_array_length(intelligence_document->'conversations')>10
 or jsonb_array_length(intelligence_document->'moments')>12 then raise exception 'Collection limit exceeded'; end if;
 insert into public.intelligence_workspaces(user_id,document) values(auth.uid(),intelligence_document)
 on conflict(user_id) do update set document=excluded.document,updated_at=now();
end $$;
revoke all on function public.save_intelligence_workspace(jsonb) from public;
grant execute on function public.save_intelligence_workspace(jsonb) to authenticated;

create or replace function public.export_my_data() returns jsonb language sql security invoker set search_path='' as $$
 select jsonb_build_object(
 'profiles',(select coalesce(jsonb_agg(p),'[]') from public.profiles p where id=auth.uid()),
 'clothing',(select coalesce(jsonb_agg(c),'[]') from public.clothing_items c where user_id=auth.uid()),
 'outfits',(select coalesce(jsonb_agg(o),'[]') from public.outfits o where user_id=auth.uid()),
 'outfit_items',(select coalesce(jsonb_agg(i),'[]') from public.outfit_items i),
 'fit_checks',(select coalesce(jsonb_agg(f),'[]') from public.fit_checks f where user_id=auth.uid()),
 'usage',(select coalesce(jsonb_agg(u),'[]') from public.ai_usage u where user_id=auth.uid()),
 'studio_drafts',(select coalesce(jsonb_agg(d),'[]') from public.outfit_drafts d where user_id=auth.uid()),
 'style_finder',(select coalesce(jsonb_agg(s),'[]') from public.style_finder_profiles s where user_id=auth.uid()),
 'creative',(select coalesce(jsonb_agg(c),'[]') from public.creative_workspaces c where user_id=auth.uid()),
 'lifestyle',(select coalesce(jsonb_agg(l),'[]') from public.lifestyle_workspaces l where user_id=auth.uid()),
 'intelligence',(select coalesce(jsonb_agg(i),'[]') from public.intelligence_workspaces i where user_id=auth.uid()));
$$;
