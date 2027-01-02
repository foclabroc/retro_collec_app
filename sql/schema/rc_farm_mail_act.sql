create or replace function public.rc_farm_mail_act(p_device text, p_id bigint, p_act text, p_sig text)
 returns boolean
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare m public.rc_farm_mail;
begin
  perform public.rc__check(p_sig, p_device || '|farmmailact|' || p_id || '|' || coalesce(p_act, ''));
  select * into m from public.rc_farm_mail where id = p_id and receiver = p_device for update;
  if m.id is null then return false; end if;
  if p_act = 'del' then update public.rc_farm_mail set gone = true where id = p_id;
  elsif p_act = 'report' then update public.rc_farm_mail set reported = true where id = p_id;
  elsif p_act = 'block' then insert into public.rc_farm_blocks (device, blocked) values (p_device, m.sender) on conflict do nothing;
  elsif p_act = 'unblock' then delete from public.rc_farm_blocks where device = p_device and blocked = m.sender;
  else raise exception 'farm_bad'; end if;
  return true;
end $function$;
