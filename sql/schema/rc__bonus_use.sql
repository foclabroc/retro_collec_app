create or replace function public.rc__bonus_use(p_device text, p_k text)
 returns void
 language sql
 security definer
 set search_path to 'public'
as $function$
  update public.rc_bonus_act set packs = packs - 1 where device = p_device and k = p_k and packs > 0 $function$;
