create or replace function public.rc_farm_name(p_device text, p_name text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare f public.rc_farm; m text;
begin
  perform public.rc__check(p_sig, p_device || '|farmname|' || coalesce(p_name, ''));
  if not exists (select 1 from public.rc_players where device = p_device) then raise exception 'joueur inconnu'; end if;
  m := trim(regexp_replace(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', '', 'g'), '\s+', ' ', 'g'));
  if char_length(m) < 2 or char_length(m) > 24 or public.rc__chat_clean(m) is distinct from m then raise exception 'farm_name'; end if;
  f := public.rc__farm_open(p_device);
  if f.name_day = public.rc__today() then raise exception 'farm_name_day'; end if;
  update public.rc_farm set name = m, name_day = public.rc__today() where device = p_device;
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;
