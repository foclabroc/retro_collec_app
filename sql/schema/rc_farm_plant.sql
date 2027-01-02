create or replace function public.rc_farm_plant(p_device text, p_k int, p_crop text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; f public.rc_farm; g record;
begin
  perform public.rc__check(p_sig, p_device || '|farmplant|' || p_k || '|' || coalesce(p_crop, ''));
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  f := public.rc__farm_open(p_device);
  select * into g from public.rc__farm_crops() where c = p_crop;
  if g.c is null or p_k is null or p_k < 0 or p_k >= f.own then raise exception 'farm_bad'; end if;
  if exists (select 1 from public.rc_farm_plots where device = p_device and k = p_k) then raise exception 'farm_busy'; end if;
  if (select count(*) from public.rc_farm_plots where device = p_device and crop = p_crop) >= g.mx then raise exception 'farm_max'; end if;
  if v.coins < g.p then raise exception '%', U&'pas assez de pi\00E8ces'; end if;
  update public.rc_players set coins = coins - g.p where device = p_device;
  insert into public.rc_farm_plots (device, k, crop, mins, ready_at) values (p_device, p_k, p_crop, g.m, now() + make_interval(mins => g.m));
  perform public.rc__act(p_device, 'reward', 2, 'ferme : graine ' || p_crop);
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;
