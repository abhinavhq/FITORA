create table public.atelier_workspaces (
 user_id uuid primary key references auth.users on delete cascade,
 document jsonb not null check(jsonb_typeof(document)='object' and octet_length(document::text)<2000000),
 updated_at timestamptz not null default now()
);
alter table public.atelier_workspaces enable row level security;
create policy owner on public.atelier_workspaces for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create function public.save_atelier_workspace(atelier_document jsonb) returns void language plpgsql security invoker set search_path='' as $$
declare row_data jsonb; item text;
begin
 if jsonb_typeof(atelier_document->'designs') is distinct from 'array' or jsonb_typeof(atelier_document->'capsules') is distinct from 'array' or jsonb_typeof(atelier_document->'journal') is distinct from 'array' or jsonb_typeof(atelier_document->'laundry') is distinct from 'array' or jsonb_typeof(atelier_document->'wishlist') is distinct from 'array' then raise exception 'Invalid atelier document'; end if;
 if jsonb_array_length(atelier_document->'designs')>20 or jsonb_array_length(atelier_document->'capsules')>20 or jsonb_array_length(atelier_document->'journal')>200 or jsonb_array_length(atelier_document->'laundry')>300 or jsonb_array_length(atelier_document->'wishlist')>100 then raise exception 'Collection limit exceeded'; end if;
 for row_data in select value from jsonb_array_elements((atelier_document->'capsules')||(atelier_document->'journal')) loop
  for item in select jsonb_array_elements_text(row_data->'item_ids') loop
   if not exists(select 1 from public.clothing_items where id=item::uuid and user_id=auth.uid()) then raise exception 'Unavailable garment'; end if;
  end loop;
 end loop;
 for row_data in select value from jsonb_array_elements(atelier_document->'laundry') loop
  if not exists(select 1 from public.clothing_items where id=(row_data->>'item_id')::uuid and user_id=auth.uid()) then raise exception 'Unavailable laundry garment'; end if;
 end loop;
 insert into public.atelier_workspaces(user_id,document) values(auth.uid(),atelier_document) on conflict(user_id) do update set document=excluded.document,updated_at=now();
end $$;
revoke all on function public.save_atelier_workspace(jsonb) from public;
grant execute on function public.save_atelier_workspace(jsonb) to authenticated;
create function public.prune_atelier_item() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 update public.atelier_workspaces set document=jsonb_set(jsonb_set(jsonb_set(document,'{capsules}',coalesce((select jsonb_agg(jsonb_set(c,'{item_ids}',coalesce((select jsonb_agg(i) from jsonb_array_elements(c->'item_ids') i where i#>>'{}'<>old.id::text),'[]'::jsonb))) from jsonb_array_elements(document->'capsules') c),'[]'::jsonb)),'{journal}',coalesce((select jsonb_agg(jsonb_set(j,'{item_ids}',coalesce((select jsonb_agg(i) from jsonb_array_elements(j->'item_ids') i where i#>>'{}'<>old.id::text),'[]'::jsonb))) from jsonb_array_elements(document->'journal') j),'[]'::jsonb)),'{laundry}',coalesce((select jsonb_agg(l) from jsonb_array_elements(document->'laundry') l where l->>'item_id'<>old.id::text),'[]'::jsonb)),updated_at=now() where user_id=old.user_id;
 return old;
end $$;
create trigger prune_atelier_item after delete on public.clothing_items for each row execute function public.prune_atelier_item();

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
 'intelligence',(select coalesce(jsonb_agg(i),'[]') from public.intelligence_workspaces i where user_id=auth.uid()),
 'atelier',(select coalesce(jsonb_agg(a),'[]') from public.atelier_workspaces a where user_id=auth.uid()));
$$;
