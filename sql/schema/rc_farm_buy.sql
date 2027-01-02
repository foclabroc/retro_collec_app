create or replace function public.rc_farm_buy(p_device text, p_own int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; f public.rc_farm; pr int;
begin
  -- p_own = nombre de parcelles avant l'achat : un double appui n'en achete pas deux
  perform public.rc__check(p_sig, p_device || '|farmbuy|' || p_own);
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  f := public.rc__farm_open(p_device);
  if f.own <> p_own or f.own >= 12 then raise exception 'farm_bad'; end if;
  pr := public.rc__farm_price(f.own);
  if v.coins < pr then raise exception '%', U&'pas assez de pi\00E8ces'; end if;
  update public.rc_players set coins = coins - pr where device = p_device;
  update public.rc_farm set own = own + 1 where device = p_device;
  perform public.rc__act(p_device, 'reward', 2, 'ferme : nouvelle parcelle');
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;
