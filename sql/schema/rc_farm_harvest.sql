create or replace function public.rc_farm_harvest(p_device text, p_k int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare x record; q int; gold boolean := false; co int := 0; px int := 0; fr int := 0; pk int := 0; ca jsonb := '[]'::jsonb; nb int := 0;
begin
  perform public.rc__check(p_sig, p_device || '|farmharvest|' || p_k);
  perform 1 from public.rc_players where device = p_device for update;
  if not found then raise exception 'joueur inconnu'; end if;
  perform public.rc__farm_open(p_device);
  for x in delete from public.rc_farm_plots where device = p_device and ready_at <= now() and (p_k = -1 or k = p_k) returning * loop
    nb := nb + 1;
    declare g record;
    begin
      select * into g from public.rc__farm_crops() where c = x.crop;
      if g.c is null then continue; end if;
      q := greatest(0, g.n - x.stolen);
      if g.u in ('coins', 'frag', 'px') and random() < 0.05 then q := q * 2; gold := true; end if;
      if g.u = 'coins' then co := co + q; elsif g.u = 'px' then px := px + q; elsif g.u = 'frag' then fr := fr + q;
      elsif g.u = 'packs' then pk := pk + q;
      elsif g.u = 'carts' then ca := ca || to_jsonb(public.rc__bonus_give(p_device)); end if;
    end;
  end loop;
  if nb = 0 then raise exception 'farm_unripe'; end if;
  update public.rc_players set coins = coins + co, pixels = pixels + px, fragments = fragments + fr where device = p_device;
  if pk > 0 then
    perform set_config('rc.gift_from', 'Ma ferme', true);
    perform public.rc__grant(p_device, jsonb_build_object('packs', jsonb_build_object('mixte', pk)));
    perform set_config('rc.gift_from', '', true);
  end if;
  perform public.rc__act(p_device, 'reward', 2, 'ferme : ' || nb || U&' r\00E9colte(s)' || case when fr > 0 then ', ' || fr || ' fragments' else '' end
    || case when pk > 0 then ', ' || pk || ' paquet(s)' else '' end || case when ca <> '[]'::jsonb then ', cartouche' else '' end);
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device)
      || jsonb_build_object('got', jsonb_build_object('coins', co, 'px', px, 'frag', fr, 'packs', pk, 'carts', ca, 'gold', gold));
end $function$;
