create or replace function public.rc_farm_water(p_device text, p_pid text, p_k int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; o text; x public.rc_farm_plots; mine boolean;
begin
  perform public.rc__check(p_sig, p_device || '|farmwater|' || coalesce(p_pid, '') || '|' || p_k);
  select * into v from public.rc_players where device = p_device for update;
  select device into o from public.rc_players where pid = p_pid;
  if v.device is null or o is null then raise exception 'joueur inconnu'; end if;
  mine := o = p_device;
  perform public.rc__farm_open(o);
  select * into x from public.rc_farm_plots where device = o and k = p_k;
  if x.k is null then raise exception 'farm_empty'; end if;
  if x.ready_at <= now() then raise exception 'farm_ripe'; end if;
  if (mine and x.watered) or (not mine and x.helped) then raise exception 'farm_wet'; end if;
  if not mine then
    perform public.rc__not_blocked(p_device);
    if v.created_at > now() - interval '24 hours' then raise exception 'farm_new'; end if;
    if (select count(*) from public.rc_farm_acts where device = p_device and day = public.rc__today() and kind = 'help') >= 5
       or (select count(*) from public.rc_farm_acts where device = p_device and owner = o and day = public.rc__today() and kind = 'help') >= 2 then
      raise exception 'farm_limit';
    end if;
    insert into public.rc_farm_acts (device, owner, kind, crop, u, n) values (p_device, o, 'help', x.crop, 'coins', 5);
    update public.rc_players set coins = coins + 5 where device = p_device;
    perform public.rc__act(p_device, 'reward', 2, 'ferme : arrosage chez un voisin', null, null, (select name from public.rc_players where device = o));
  end if;
  update public.rc_farm_plots
     set ready_at = now() + (ready_at - now()) * 0.85, watered = watered or mine, helped = helped or not mine
   where device = o and k = p_k;
  perform public.rc__farm_tell(o, case when mine then null else 'help' end, p_device, jsonb_build_object('c', x.crop));
  return public.rc__farm_view(p_device, o);
end $function$;
