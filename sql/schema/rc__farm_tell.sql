create or replace function public.rc__farm_tell(p_owner text, p_what text, p_from text, p_x jsonb default '{}'::jsonb)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  if p_what is not null then
    perform public.rc__rt_safe(public.rc__rt_topic(p_owner), 'me',
      jsonb_build_object('k', 'farm', 'what', p_what, 'name', (select name from public.rc_players where device = p_from)) || p_x);
  end if;
  perform public.rc__rt_safe('rc_all', 'farm', jsonb_build_object('pid', (select pid from public.rc_players where device = p_owner)));
end $function$;
