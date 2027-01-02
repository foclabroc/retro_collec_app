create or replace function public.rc_farm_steal(p_device text, p_pid text, p_k int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; w public.rc_players; o text; f public.rc_farm; x public.rc_farm_plots; g record; q int; r jsonb;
begin
  perform public.rc__check(p_sig, p_device || '|farmsteal|' || coalesce(p_pid, '') || '|' || p_k);
  select device into o from public.rc_players where pid = p_pid;
  if o is null or o = p_device then raise exception 'farm_bad'; end if;
  perform 1 from public.rc_players where device in (p_device, o) order by device for update;
  select * into v from public.rc_players where device = p_device;
  select * into w from public.rc_players where device = o;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  perform public.rc__not_blocked(p_device);
  if v.created_at > now() - interval '24 hours' then raise exception 'farm_new'; end if;
  if w.created_at > now() - interval '24 hours' then raise exception 'farm_safe'; end if;
  f := public.rc__farm_open(o);
  select * into x from public.rc_farm_plots where device = o and k = p_k;
  if x.k is null then raise exception 'farm_empty'; end if;
  select * into g from public.rc__farm_crops() where c = x.crop;
  if g.c is null or not g.s then raise exception 'farm_nosteal'; end if;
  if x.ready_at > now() - interval '1 hour' then raise exception 'farm_early'; end if;
  if x.thief is not null then raise exception 'farm_robbed'; end if;
  if (select count(*) from public.rc_farm_acts where device = p_device and day = public.rc__today() and kind <> 'help') >= 3
     or exists (select 1 from public.rc_farm_acts where device = p_device and owner = o and day = public.rc__today() and kind <> 'help') then
    raise exception 'farm_limit';
  end if;
  if f.guard_until > now() and random() < 0.5 then
    q := least(10, greatest(v.coins, 0));
    update public.rc_farm_plots set thief = p_device where device = o and k = p_k;
    update public.rc_players set coins = coins - q where device = p_device;
    update public.rc_players set coins = coins + q where device = o;
    insert into public.rc_farm_acts (device, owner, kind, crop, u, n) values (p_device, o, 'caught', x.crop, 'coins', q);
    perform public.rc__act(p_device, 'reward', 2, U&'ferme : attrap\00E9 par un \00E9pouvantail', null, null, w.name);
    perform public.rc__act(o, 'reward', 2, U&'ferme : voleur attrap\00E9', null, null, v.name);
    r := jsonb_build_object('caught', true, 'n', q);
    perform public.rc__farm_tell(o, 'caught', p_device, jsonb_build_object('n', q));
  else
    q := public.rc__farm_cut(g.n);
    update public.rc_farm_plots set thief = p_device, stolen = q where device = o and k = p_k;
    update public.rc_players set coins = coins + case when g.u = 'coins' then q else 0 end,
                                 fragments = fragments + case when g.u = 'frag' then q else 0 end where device = p_device;
    insert into public.rc_farm_acts (device, owner, kind, crop, u, n) values (p_device, o, 'steal', x.crop, g.u, q);
    perform public.rc__act(p_device, 'reward', 2, 'ferme : vol, ' || q || case g.u when 'frag' then ' fragments' else U&' pi\00E8ces' end, null, null, w.name);
    r := jsonb_build_object('caught', false, 'n', q, 'u', g.u);
    perform public.rc__farm_tell(o, 'steal', p_device, jsonb_build_object('n', q, 'u', g.u, 'c', x.crop));
  end if;
  return public.rc__farm_view(p_device, o) || jsonb_build_object('steal', r);
end $function$;
