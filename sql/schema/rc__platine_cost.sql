create or replace function public.rc__platine_cost(r integer)
 returns integer
 language sql
 immutable
as $function$
  select (array[100, 250, 600, 1500, 4000])[r + 1] $function$;
