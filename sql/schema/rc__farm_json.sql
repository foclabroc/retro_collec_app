create or replace function public.rc__farm_json(p_dev text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select jsonb_build_object(
    'name', (select name from public.rc_farm where device = p_dev),
    'own', coalesce((select own from public.rc_farm where device = p_dev), 6),
    'guard', coalesce((select greatest(0, extract(epoch from guard_until - now()))::int from public.rc_farm where device = p_dev), 0),
    'plots', coalesce((select jsonb_agg(jsonb_build_object('k', x.k, 'c', x.crop, 'l', extract(epoch from x.ready_at - now())::int, 'm', x.mins,
                                                           'w', x.watered, 'h', x.helped, 't', x.thief is not null, 'x', x.stolen) order by x.k)
                         from public.rc_farm_plots x where x.device = p_dev), '[]'::jsonb)) $function$;
