create or replace function public.rc_farm_get(p_device text, p_pid text, p_sig text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'public', 'extensions'
as $function$
declare o text;
begin
  perform public.rc__check(p_sig, p_device || '|farm|' || coalesce(p_pid, ''));
  if not exists (select 1 from public.rc_players where device = p_device) then raise exception 'joueur inconnu'; end if;
  select device into o from public.rc_players where pid = p_pid;
  if o is null then raise exception 'joueur inconnu'; end if;
  return public.rc__farm_view(p_device, o);
end $function$;
