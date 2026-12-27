create or replace function public.rc__bonus_x(p_device text, p_k text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select case when exists (select 1 from public.rc_bonus_act a where a.device = p_device and a.k = p_k
                             and (a.ends_at is null or a.ends_at > now()) and (a.packs is null or a.packs > 0)) then 2 else 1 end $function$;
