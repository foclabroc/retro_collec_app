create or replace function public.rc_craft_platine(p_device text, p_card text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare
  r int; cost int; v public.rc_players; is_new boolean; ev jsonb;
begin
  perform public.rc__check(p_sig, p_device || '|craftplat|' || p_card);
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  select rarity into r from public.rc_cards where id = p_card and saga is null;
  cost := public.rc__platine_cost(r);
  if cost is null or not public.rc__platine_ok(p_device, p_card) then raise exception 'platine verrouillee'; end if;
  if exists (select 1 from public.rc_owned where device = p_device and card = p_card and finish = 4 and qty > 0) then
    raise exception 'platine deja possedee';
  end if;
  if v.fragments < cost then raise exception 'pas assez de fragments'; end if;
  is_new := public.rc__is_new(p_device, p_card, 4);
  update public.rc_players set fragments = fragments - cost where device = p_device;
  perform public.rc__give(p_device, p_card, 4, 1);
  ev := public.rc__milestones(p_device);   -- serie Platine finie : 5 000 pieces
  perform public.rc__rescore(p_device);
  return jsonb_build_object('n', is_new, 'fragments', v.fragments - cost, 'events', ev);
end $function$;
