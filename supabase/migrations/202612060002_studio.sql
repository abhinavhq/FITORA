create table public.outfit_drafts (
 user_id uuid primary key references auth.users on delete cascade,
 document jsonb not null check(jsonb_typeof(document)='object'),
 updated_at timestamptz not null default now()
);
alter table public.outfit_drafts enable row level security;
create policy owner on public.outfit_drafts for all to authenticated
 using(user_id=auth.uid()) with check(user_id=auth.uid());

create function public.validate_studio_document() returns trigger
 language plpgsql set search_path='' as $$
declare element jsonb;
begin
 if jsonb_typeof(new.document->'pieces') is distinct from 'array'
    or jsonb_array_length(new.document->'pieces') > 30
    or coalesce(length(new.document->>'name'),0) not between 1 and 80
    or octet_length(new.document::text) > 50000 then
   raise exception 'Invalid draft document';
 end if;
 if (select count(*) from jsonb_array_elements(new.document->'pieces')) <>
    (select count(distinct value->>'item_id') from jsonb_array_elements(new.document->'pieces')) then
   raise exception 'Duplicate wardrobe reference';
 end if;
 for element in select * from jsonb_array_elements(new.document->'pieces') loop
   if not exists(select 1 from public.clothing_items where id=(element->>'item_id')::uuid and user_id=new.user_id and not archived) then
     raise exception 'Invalid wardrobe reference';
   end if;
   if ((element->>'x')::numeric between 0 and 1 and (element->>'y')::numeric between 0 and 1
     and (element->>'scale')::numeric between 0.5 and 1.6 and (element->>'angle')::numeric between -0.8 and 0.8) is not true then
     raise exception 'Invalid canvas geometry';
   end if;
 end loop;
 new.updated_at=now();
 return new;
end $$;
create trigger studio_document before insert or update on public.outfit_drafts
 for each row execute function public.validate_studio_document();

-- Repeat ownership validation inside PostgreSQL so bypassing FastAPI cannot
-- create references to clothing from another account.
create function public.save_studio_draft(draft_document jsonb) returns void
 language plpgsql security invoker set search_path='' as $$
declare element jsonb;
begin
 if jsonb_typeof(draft_document->'pieces') is distinct from 'array'
    or jsonb_array_length(draft_document->'pieces') > 30 then
   raise exception 'Invalid draft';
 end if;
 for element in select * from jsonb_array_elements(draft_document->'pieces') loop
   if not exists(select 1 from public.clothing_items where id=(element->>'item_id')::uuid and user_id=auth.uid() and not archived) then
     raise exception 'Invalid wardrobe reference';
   end if;
 end loop;
 insert into public.outfit_drafts(user_id,document,updated_at) values(auth.uid(),draft_document,now())
 on conflict(user_id) do update set document=excluded.document,updated_at=excluded.updated_at;
end $$;
revoke all on function public.save_studio_draft(jsonb) from public;
grant execute on function public.save_studio_draft(jsonb) to authenticated;

-- Include Studio documents in privacy exports without changing the existing contract.
create or replace function public.export_my_data() returns jsonb language sql security invoker set search_path='' as $$
 select jsonb_build_object(
 'profiles',(select coalesce(jsonb_agg(p),'[]') from public.profiles p where id=auth.uid()),
 'clothing',(select coalesce(jsonb_agg(c),'[]') from public.clothing_items c where user_id=auth.uid()),
 'outfits',(select coalesce(jsonb_agg(o),'[]') from public.outfits o where user_id=auth.uid()),
 'outfit_items',(select coalesce(jsonb_agg(i),'[]') from public.outfit_items i),
 'fit_checks',(select coalesce(jsonb_agg(f),'[]') from public.fit_checks f where user_id=auth.uid()),
 'usage',(select coalesce(jsonb_agg(u),'[]') from public.ai_usage u where user_id=auth.uid()),
 'studio_drafts',(select coalesce(jsonb_agg(d),'[]') from public.outfit_drafts d where user_id=auth.uid()));
$$;
