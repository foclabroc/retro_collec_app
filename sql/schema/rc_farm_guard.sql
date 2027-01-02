create or replace function public.rc_farm_guard(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; f public.rc_farm;
begin
  perform public.rc__check(p_sig, p_device || '|farmguard');
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  f := public.rc__farm_open(p_device);
  if f.guard_until > now() then raise exception 'farm_guard'; end if;
  if v.coins < 50 then raise exception '%', U&'pas assez de pi\00E8ces'; end if;
  update public.rc_players set coins = coins - 50 where device = p_device;
  update public.rc_farm set guard_until = now() + interval '24 hours' where device = p_device;
  perform public.rc__act(p_device, 'reward', 2, U&'ferme : \00E9pouvantail');
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;
