create or replace function public.rc_farm_log(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'public', 'extensions'
as $function$
begin
  perform public.rc__check(p_sig, p_device || '|farmlog');
  return coalesce((select jsonb_agg(jsonb_build_object('at', a.at, 'kind', a.kind, 'mine', a.device = p_device, 'name', p.name, 'pid', p.pid,
                                                       'c', a.crop, 'u', a.u, 'n', a.n) order by a.id desc)
    from (select * from public.rc_farm_acts where owner = p_device or device = p_device order by id desc limit 40) a
    join public.rc_players p on p.device = case when a.device = p_device then a.owner else a.device end), '[]'::jsonb);
end $function$;
