create or replace function public.rc__pack_price(k text)
 returns integer
 language sql
 stable
as $function$
  select public.rc__pack_base(k) * (100 - public.rc__promo(k)) / 100 $function$;
