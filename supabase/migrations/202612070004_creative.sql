create table public.creative_workspaces (
 user_id uuid primary key references auth.users on delete cascade,
 document jsonb not null check(jsonb_typeof(document)='object' and octet_length(document::text)<100000),
 updated_at timestamptz not null default now()
);
alter table public.creative_workspaces enable row level security;
create policy owner on public.creative_workspaces for all to authenticated
 using(user_id=auth.uid()) with check(user_id=auth.uid());

create function public.save_creative_workspace(creative_document jsonb) returns void
 language plpgsql security invoker set search_path='' as $$
declare board jsonb; item text;
begin
 if jsonb_array_length(creative_document->'boards')>20 or jsonb_array_length(creative_document->'fusions')>20 then
  raise exception 'Collection limit exceeded';
 end if;
 for board in select value from jsonb_array_elements(creative_document->'boards') loop
  for item in select jsonb_array_elements_text(board->'item_ids') loop
   if not exists(select 1 from public.clothing_items where id=item::uuid and user_id=auth.uid()) then
    raise exception 'Unavailable wardrobe item';
   end if;
  end loop;
 end loop;
 insert into public.creative_workspaces(user_id,document) values(auth.uid(),creative_document)
 on conflict(user_id) do update set document=excluded.document,updated_at=now();
end $$;
revoke all on function public.save_creative_workspace(jsonb) from public;
grant execute on function public.save_creative_workspace(jsonb) to authenticated;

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
 'creative',(select coalesce(jsonb_agg(c),'[]') from public.creative_workspaces c where user_id=auth.uid()));
$$;

-- Keep historical boards usable when one of their owned clothing references is deleted.
create function public.prune_creative_item() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 update public.creative_workspaces set document=jsonb_set(document,'{boards}',
  coalesce((select jsonb_agg(jsonb_set(b,'{item_ids}',coalesce((select jsonb_agg(i) from jsonb_array_elements(b->'item_ids') i where i#>>'{}'<>old.id::text),'[]'::jsonb)))
    from jsonb_array_elements(document->'boards') b),'[]'::jsonb)),updated_at=now()
 where user_id=old.user_id;
 return old;
end $$;
create trigger prune_creative_item after delete on public.clothing_items for each row execute function public.prune_creative_item();
