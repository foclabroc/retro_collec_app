create or replace function public.rc__price_for(p_device text, k text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select public.rc__pack_base(k) * (100 - greatest(public.rc__promo(k), case public.rc__bonus_x(p_device, 'half') when 3 then 75 when 2 then 50 else 0 end)) / 100 $function$;
