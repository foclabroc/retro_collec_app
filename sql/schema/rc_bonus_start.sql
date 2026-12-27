create or replace function public.rc_bonus_start(p_device text, p_k text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
begin
  perform public.rc__check(p_sig, p_device || '|bonus|' || coalesce(p_k, ''));
  perform 1 from public.rc_players where device = p_device for update;
  if not found then raise exception 'joueur inconnu'; end if;
  if public.rc__bonus_json(p_device) -> 'act' <> 'null'::jsonb then raise exception 'bonus en cours'; end if;
  update public.rc_bonus set qty = qty - 1 where device = p_device and k = p_k and qty > 0;
  if not found then raise exception 'aucune cartouche'; end if;
  insert into public.rc_bonus_act (device, k, at, ends_at, packs)
  values (p_device, p_k, now(),
          now() + case p_k when 'pix' then interval '24 hours' when 'duel' then interval '24 hours'
                           when 'half' then interval '15 hours' when 'rec' then interval '1 hour' end,
          case when p_k in ('half', 'luck') then 10 end)
  on conflict (device) do update set k = excluded.k, at = excluded.at, ends_at = excluded.ends_at, packs = excluded.packs;
  return public.rc__bonus_json(p_device);
end $function$;
