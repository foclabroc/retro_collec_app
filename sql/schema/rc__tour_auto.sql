create or replace function public.rc__tour_auto()
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare c jsonb; s jsonb; d date; st timestamptz; g text; sz int; v_id bigint; x bigint; dev text; nm text;
begin
  -- serveur eteint a l'heure du debut : on ne lance pas un tournoi du soir a une heure surprise
  for x in select id from public.rc_tour where auto is not null and status = 'open' and start_at < now() - interval '30 minutes' loop
    perform public.rc__tour_cancel(x);
  end loop;
  -- un inscrit joue encore dans l'autre tournoi du soir : debut repousse minute par minute, 20 min au plus
  update public.rc_tour t set start_at = now() + interval '1 minute'
   where t.auto is not null and t.status = 'open' and t.start_at <= now() + interval '15 seconds' and now() < t.auto_at + interval '20 minutes'
     and exists (select 1 from public.rc_tour o
                   join public.rc_tour_players a on a.tid = o.id
                   join public.rc_tour_players b on b.tid = t.id and b.device = a.device
                  where o.auto is not null and o.status = 'running' and o.id <> t.id
                    and not exists (select 1 from public.rc_tour_matches m where m.tid = o.id and m.status = 'done'
                                       and a.device in (m.p1, m.p2) and m.winner is distinct from a.device));
  select value into c from public.rc_config where key = 'tour_auto';
  if c is null or not coalesce((c ->> 'on')::boolean, false) then return; end if;
  sz := coalesce((c ->> 'size')::int, 16);
  for s in select * from jsonb_array_elements(coalesce(c -> 'slots', '[]'::jsonb)) loop
    g := s ->> 'game';
    d := (now() at time zone 'Europe/Paris')::date;
    st := (d + make_time((s ->> 'hour')::int, coalesce((s ->> 'min')::int, 0), 0)) at time zone 'Europe/Paris';
    if st <= now() + interval '5 minutes' then
      -- celui de ce soir part (ou est parti) : inscriptions pour demain
      if now() < st then continue; end if;
      d := d + 1;
      st := (d + make_time((s ->> 'hour')::int, coalesce((s ->> 'min')::int, 0), 0)) at time zone 'Europe/Paris';
    end if;
    if exists (select 1 from public.rc_tour where auto = d and game = g) then continue; end if;
    nm := case g when 'pl' then 'Pile du soir' when 'rj' then U&'R\00E9tro Jump du soir' when 'bs' then 'Console Wars du soir' else '4 en ligne du soir' end;
    v_id := null;
    insert into public.rc_tour (name, game, size, start_at, fee, split, lots, auto, auto_at)
    values (nm, g, sz, st, 0, 100, coalesce(s -> 'lots', c -> 'lots', '{}'::jsonb), d, st)
    on conflict do nothing returning id into v_id;
    if v_id is null then continue; end if;
    select p.device into dev from public.rc_admins a join public.rc_players p on p.pid = a.pid
     order by (coalesce(a.role, 'full') = 'full') desc, p.created_at limit 1;
    begin
      perform public.rc__feed_put(dev, 'tournew', null, null, null, g, sz, nm);
    exception when others then null;
    end;
  end loop;
end $function$;
