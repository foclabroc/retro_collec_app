create or replace function public.rc_farm_mail_list(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare r jsonb;
begin
  perform public.rc__check(p_sig, p_device || '|farmmails');
  select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'at', m.at, 'msg', m.msg, 'new', m.read_at is null, 'reported', m.reported,
                                               'pid', p.pid, 'name', p.name, 'avatar', p.avatar,
                                               'blocked', exists (select 1 from public.rc_farm_blocks b where b.device = p_device and b.blocked = m.sender)) order by m.id desc), '[]'::jsonb)
    into r
    from (select * from public.rc_farm_mail where receiver = p_device and not gone and at > now() - interval '30 days' order by id desc limit 100) m
    join public.rc_players p on p.device = m.sender;
  update public.rc_farm_mail set read_at = now() where receiver = p_device and read_at is null;
  return r;
end $function$;
