create or replace function public.rc_farm_mail_send(p_device text, p_pid text, p_msg text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; o text; m text;
begin
  perform public.rc__check(p_sig, p_device || '|farmmail|' || coalesce(p_pid, '') || '|' || coalesce(p_msg, ''));
  select * into v from public.rc_players where device = p_device for update;
  select device into o from public.rc_players where pid = p_pid;
  if v.device is null or o is null or o = p_device then raise exception 'joueur inconnu'; end if;
  if exists (select 1 from public.rc_chat_bans where device = p_device and (until is null or until > now())) then raise exception 'chat interdit'; end if;
  if v.blocked then raise exception 'chat interdit'; end if;
  if v.created_at > now() - interval '24 hours' then raise exception 'farm_new'; end if;
  m := trim(regexp_replace(coalesce(p_msg, ''), '[[:cntrl:]]', ' ', 'g'));
  if m = '' then raise exception 'message vide'; end if;
  if char_length(m) > 200 then raise exception 'farm_long'; end if;
  if exists (select 1 from public.rc_farm_blocks where device = o and blocked = p_device) then raise exception 'farm_blocked'; end if;
  if (select count(*) from public.rc_farm_mail where sender = p_device and day = public.rc__today()) >= 15
     or (select count(*) from public.rc_farm_mail where sender = p_device and receiver = o and day = public.rc__today()) >= 3 then
    raise exception 'farm_limit';
  end if;
  if exists (select 1 from public.rc_farm_mail where sender = p_device and at > now() - interval '5 seconds') then raise exception 'attends un peu'; end if;
  insert into public.rc_farm_mail (sender, receiver, msg) values (p_device, o, public.rc__chat_clean(m));
  if random() < 0.02 then
    delete from public.rc_farm_mail where at < now() - interval '30 days';
    delete from public.rc_farm_acts where at < now() - interval '30 days';
  end if;
  perform public.rc__rt_safe(public.rc__rt_topic(o), 'me', jsonb_build_object('k', 'farm', 'what', 'mail', 'name', v.name));
  return public.rc__farm_view(p_device, o);
end $function$;
