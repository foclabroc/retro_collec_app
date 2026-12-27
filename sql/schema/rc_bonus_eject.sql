create or replace function public.rc_bonus_eject(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
begin
  perform public.rc__check(p_sig, p_device || '|bonuseject');
  delete from public.rc_bonus_act where device = p_device;
  return public.rc__bonus_json(p_device);
end $function$;
