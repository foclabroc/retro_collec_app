create or replace function public.rc__farm_price(p_own int)
 returns int
 language sql
 immutable
as $function$
  select (array[300, 600, 1000, 1500, 2500, 4000])[p_own - 5] $function$;
