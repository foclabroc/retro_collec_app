create or replace function public.rc__farm_open(p_dev text)
 returns public.rc_farm
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare f public.rc_farm;
begin
  insert into public.rc_farm (device) values (p_dev) on conflict do nothing;
  select * into f from public.rc_farm where device = p_dev for update;
  return f;
end $function$;
