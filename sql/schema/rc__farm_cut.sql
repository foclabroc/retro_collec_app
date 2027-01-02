create or replace function public.rc__farm_cut(p_n int)
 returns int
 language sql
 immutable
as $function$
  select ceil(p_n * 0.2)::int $function$;
