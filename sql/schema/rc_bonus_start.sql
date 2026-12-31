create or replace function public.rc_bonus_start(p_device text, p_k text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare me public.rc_players; r record; n int := 0;
begin
  perform public.rc__check(p_sig, p_device || '|bonus|' || coalesce(p_k, ''));
  select * into me from public.rc_players where device = p_device for update;
  if me.device is null then raise exception 'joueur inconnu'; end if;
  if p_k <> 'party' and public.rc__bonus_json(p_device) -> 'act' <> 'null'::jsonb then raise exception 'bonus en cours'; end if;
  if public.rc__bonus_useless(p_k) then raise exception '%', U&'Un \00E9v\00E9nement du m\00EAme type est d\00E9j\00E0 en cours : garde ta cartouche pour apr\00E8s'; end if;
  update public.rc_bonus set qty = qty - 1 where device = p_device and k = p_k and qty > 0;
  if not found then raise exception 'aucune cartouche'; end if;
  if p_k = 'party' then
    -- un paquet mixte pour chaque joueur en ligne (moi compris), comptes bloques ou de moins de 24 h exclus
    perform set_config('rc.gift_from', U&'Tourn\00E9e de ' || coalesce(me.name, '?'), true);
    for r in select device from public.rc_players
              where device = p_device or (seen_at > now() - interval '75 seconds' and not coalesce(blocked, false) and created_at < now() - interval '24 hours') loop
      perform public.rc__grant(r.device, '{"packs": {"mixte": 1}}'::jsonb);
      n := n + 1;
    end loop;
    perform set_config('rc.gift_from', '', true);
    perform public.rc__feed_put(p_device, 'party', null, null, null, null, n, null);
    return public.rc__bonus_json(p_device) || jsonb_build_object('party', n);
  end if;
  insert into public.rc_bonus_act (device, k, at, ends_at, packs)
  values (p_device, p_k, now(),
          now() + case when p_k in ('pix', 'duel', 'free', 'pix3', 'duel3') then interval '24 hours'
                       when p_k in ('half', 'half3') then interval '15 hours' when p_k in ('rec', 'rec3') then interval '1 hour' end,
          case when p_k in ('half', 'luck', 'plat', 'holo', 'saga', 'half3', 'luck3') then 10
               when p_k in ('miss', 'six') then 5 when p_k = 'xray' then 3 end)
  on conflict (device) do update set k = excluded.k, at = excluded.at, ends_at = excluded.ends_at, packs = excluded.packs;
  return public.rc__bonus_json(p_device);
end $function$;
