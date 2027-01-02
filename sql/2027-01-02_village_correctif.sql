-- 02/01/2027 : liste des graines envoyee en entier (l'alias c designait la colonne c, pas la ligne). Relancable.
create or replace function public.rc__farm_view(p_device text, p_owner text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select public.rc__farm_json(p_owner) || jsonb_build_object(
    'pid', (select pid from public.rc_players where device = p_owner),
    'crops', (select jsonb_agg(to_jsonb(z) order by z.o) from public.rc__farm_crops() z),
    'price', public.rc__farm_price(coalesce((select own from public.rc_farm where device = p_owner), 6)),
    'helps', 5 - (select count(*)::int from public.rc_farm_acts where device = p_device and day = public.rc__today() and kind = 'help'),
    'steals', 3 - (select count(*)::int from public.rc_farm_acts where device = p_device and day = public.rc__today() and kind <> 'help'),
    'helps_here', 2 - (select count(*)::int from public.rc_farm_acts where device = p_device and owner = p_owner and day = public.rc__today() and kind = 'help'),
    'robbed', exists (select 1 from public.rc_farm_acts where device = p_device and owner = p_owner and day = public.rc__today() and kind <> 'help'),
    'mails', least(3 - (select count(*)::int from public.rc_farm_mail where sender = p_device and receiver = p_owner and day = public.rc__today()),
                   15 - (select count(*)::int from public.rc_farm_mail where sender = p_device and day = public.rc__today())),
    'rename', coalesce((select name_day is distinct from public.rc__today() from public.rc_farm where device = p_owner), true),
    'unread', case when p_device = p_owner then (select count(*)::int from public.rc_farm_mail where receiver = p_device and read_at is null and not gone) else 0 end,
    'me', (select jsonb_build_object('coins', coins, 'pixels', pixels, 'fragments', fragments) from public.rc_players where device = p_device)) $function$;
alter function public.rc__farm_view(text, text) owner to rc_owner;

notify pgrst, 'reload schema';
