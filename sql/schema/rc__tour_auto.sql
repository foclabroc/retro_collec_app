create or replace function public.rc__tour_auto()
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare c jsonb; d date; st timestamptz; g text; sz int; v_id bigint; x bigint; dev text;
begin
  -- serveur eteint a l'heure du debut : on ne lance pas un tournoi du soir a une heure surprise
  for x in select id from public.rc_tour where auto is not null and status = 'open' and start_at < now() - interval '30 minutes' loop
    perform public.rc__tour_cancel(x);
  end loop;
  select value into c from public.rc_config where key = 'tour_auto';
  if c is null or not coalesce((c ->> 'on')::boolean, false) then return; end if;
  d := (now() at time zone 'Europe/Paris')::date;
  st := (d + make_time(coalesce((c ->> 'hour')::int, 20), coalesce((c ->> 'min')::int, 0), 0)) at time zone 'Europe/Paris';
  if st <= now() + interval '5 minutes' then
    -- celui de ce soir part (ou est parti) : inscriptions pour demain
    if now() < st then return; end if;
    d := d + 1;
    st := (d + make_time(coalesce((c ->> 'hour')::int, 20), coalesce((c ->> 'min')::int, 0), 0)) at time zone 'Europe/Paris';
  end if;
  if exists (select 1 from public.rc_tour where auto = d) then return; end if;
  g := c -> 'games' ->> (((d - date '2026-12-30') % jsonb_array_length(c -> 'games') + jsonb_array_length(c -> 'games')) % jsonb_array_length(c -> 'games'));
  sz := coalesce((c ->> 'size')::int, 16);
  insert into public.rc_tour (name, game, size, start_at, fee, split, lots, auto)
  values ('Tournoi du soir', g, sz, st, 0, 100, coalesce(c -> 'lots', '{}'::jsonb), d)
  on conflict do nothing returning id into v_id;
  if v_id is null then return; end if;
  select p.device into dev from public.rc_admins a join public.rc_players p on p.pid = a.pid
   order by (coalesce(a.role, 'full') = 'full') desc, p.created_at limit 1;
  begin
    perform public.rc__feed_put(dev, 'tournew', null, null, null, g, sz, 'Tournoi du soir');
  exception when others then null;
  end;
end $function$;
