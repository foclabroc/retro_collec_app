create or replace function public.rc__bonus_json(p_device text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select jsonb_build_object(
    'inv', coalesce((select jsonb_object_agg(b.k, b.qty) from public.rc_bonus b where b.device = p_device and b.qty > 0), '{}'::jsonb),
    'act', (select jsonb_build_object('k', a.k, 'packs', a.packs, 'secs', ceil(extract(epoch from a.ends_at - now()))::int)
              from public.rc_bonus_act a where a.device = p_device
               and (a.ends_at is null or a.ends_at > now()) and (a.packs is null or a.packs > 0))) $function$;
