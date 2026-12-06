create table public.profiles (
 id uuid primary key references auth.users on delete cascade,
 preferences jsonb not null default '{}', created_at timestamptz not null default now()
);
create table public.clothing_items (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade,
 name text not null check(length(name) between 1 and 100), category text not null, color text not null,
 formality integer not null default 2 check(formality between 1 and 5),
 favorite boolean not null default false, archived boolean not null default false,
 image_path text check(image_path is null or image_path like user_id::text || '/%'),
 created_at timestamptz not null default now()
);
create index clothing_owner_created on public.clothing_items(user_id,created_at desc);
create table public.outfits (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade,
 name text not null, created_at timestamptz not null default now()
);
create table public.outfit_items (
 outfit_id uuid references public.outfits on delete cascade,
 clothing_id uuid references public.clothing_items on delete cascade,
 primary key(outfit_id,clothing_id)
);
create table public.fit_checks (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users on delete cascade,
 feedback jsonb not null, created_at timestamptz not null default now()
);
create table public.ai_usage (
 user_id uuid references auth.users on delete cascade, day date not null default current_date,
 requests integer not null default 0 check(requests >= 0), primary key(user_id,day)
);
alter table public.profiles enable row level security;
alter table public.clothing_items enable row level security;
alter table public.outfits enable row level security;
alter table public.outfit_items enable row level security;
alter table public.fit_checks enable row level security;
alter table public.ai_usage enable row level security;
create policy owner on public.profiles for all to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy owner on public.clothing_items for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy owner on public.outfits for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy owner on public.fit_checks for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy owner on public.ai_usage for select to authenticated using(user_id=auth.uid());
create policy owner on public.outfit_items for all to authenticated
 using(exists(select 1 from public.outfits where id=outfit_id and user_id=auth.uid()))
 with check(exists(select 1 from public.outfits where id=outfit_id and user_id=auth.uid())
 and exists(select 1 from public.clothing_items where id=clothing_id and user_id=auth.uid()));

create function public.validate_outfit_owner() returns trigger language plpgsql set search_path='' as $$
begin
 if not exists(select 1 from public.outfits o join public.clothing_items c on c.id=new.clothing_id where o.id=new.outfit_id and o.user_id=c.user_id) then
 raise exception 'Outfit ownership mismatch'; end if;
 return new;
end $$;
create trigger outfit_owner before insert or update on public.outfit_items for each row execute function public.validate_outfit_owner();

create function public.save_profile(preferences jsonb) returns void language sql security invoker set search_path='' as $$
 insert into public.profiles(id,preferences) values(auth.uid(),preferences)
 on conflict(id) do update set preferences=excluded.preferences;
$$;
create function public.save_outfit(outfit_name text, clothing_ids uuid[]) returns uuid language plpgsql security invoker set search_path='' as $$
declare new_id uuid;
begin
 if cardinality(clothing_ids) < 1 or cardinality(clothing_ids)>12 or
 (select count(*) from public.clothing_items where id=any(clothing_ids) and user_id=auth.uid()) <> cardinality(clothing_ids) then
 raise exception 'Invalid wardrobe identifiers'; end if;
 insert into public.outfits(user_id,name) values(auth.uid(),outfit_name) returning id into new_id;
 insert into public.outfit_items select new_id,unnest(clothing_ids);
 return new_id;
end $$;
-- Only the API calls this function with a server-configured limit. Public callers
-- cannot exceed the database ceiling even if they bypass the API.
create function public.reserve_ai_usage(daily_limit integer) returns void language plpgsql security definer set search_path='' as $$
declare amount integer;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 insert into public.ai_usage(user_id,day,requests) values(auth.uid(),current_date,1)
 on conflict(user_id,day) do update set requests=public.ai_usage.requests+1
 returning requests into amount;
 if amount > least(greatest(daily_limit,0),5) then raise exception 'Daily AI limit reached'; end if;
end $$;
revoke all on function public.reserve_ai_usage(integer) from public;
grant execute on function public.reserve_ai_usage(integer) to authenticated;

create function public.export_my_data() returns jsonb language sql security invoker set search_path='' as $$
 select jsonb_build_object(
 'profiles',(select coalesce(jsonb_agg(p),'[]') from public.profiles p where id=auth.uid()),
 'clothing',(select coalesce(jsonb_agg(c),'[]') from public.clothing_items c where user_id=auth.uid()),
 'outfits',(select coalesce(jsonb_agg(o),'[]') from public.outfits o where user_id=auth.uid()),
 'outfit_items',(select coalesce(jsonb_agg(i),'[]') from public.outfit_items i),
 'fit_checks',(select coalesce(jsonb_agg(f),'[]') from public.fit_checks f where user_id=auth.uid()),
 'usage',(select coalesce(jsonb_agg(u),'[]') from public.ai_usage u where user_id=auth.uid()));
$$;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values('wardrobe','wardrobe',false,8388608,array['image/jpeg']);
create policy wardrobe_owner on storage.objects for all to authenticated
 using(bucket_id='wardrobe' and (storage.foldername(name))[1]=auth.uid()::text)
 with check(bucket_id='wardrobe' and (storage.foldername(name))[1]=auth.uid()::text);
