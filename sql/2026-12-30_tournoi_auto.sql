-- 30/12/2026 : tournoi automatique tous les soirs a 20 h (heure de Paris). 100 % ASCII, relancable, rien a changer dans l'appli.
--  * inscriptions du lendemain ouvertes des que celui du soir a commence (annonce dans l'Actu), 16 places, gratuit
--  * jeu qui tourne : 4 en ligne, Retro Jump, Console Wars ; lots : voir rc_config 'tour_auto'
--  * moins de 2 inscrits : annule tout seul, disparait de la liste apres 1 h
-- Reglages : update rc_config set value = value || '{"hour": 21}' where key = 'tour_auto';   (on : false = arret)
-- Annuler celui d'un soir : outil admin, comme un tournoi normal (il n'est pas recree).

alter table public.rc_tour add column if not exists auto date;   -- jour du tournoi automatique, null = cree par un admin
create unique index if not exists rc_tour_auto on public.rc_tour (auto) where auto is not null;

insert into public.rc_config (key, value) values ('tour_auto', '{"on": true, "hour": 20, "min": 0, "size": 16, "games": ["c4", "rj", "bs"],
  "lots": {"1": {"coins": 500, "pixels": 5, "packs": {"premium": 1}}, "2": {"coins": 300, "pixels": 2}, "3": {"coins": 100}}}'::jsonb)
on conflict (key) do nothing;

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
alter function public.rc__tour_auto() owner to rc_owner;

do $$
declare r record; d text; nd text; o oid; n int;
begin
  for r in select * from (values
    ('rc__tour_tick', '', 'if not pg_try_advisory_xact_lock(7311001) then return; end if;',
     'if not pg_try_advisory_xact_lock(7311001) then return; end if;
  begin perform public.rc__tour_auto(); exception when others then null; end;   -- tournoi du soir'),
    ('rc_tour_list', 'p_device text', 'where status in (''open'', ''running'') or ended_at > now() - interval ''7 days''',
     'where status in (''open'', ''running'') or ended_at > now() - case when auto is not null and status = ''cancelled'' then interval ''1 hour'' else interval ''7 days'' end')
  ) v(f, args, a, b) loop
    select count(*), max(p.oid) into n, o from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.proname = r.f and pg_get_function_identity_arguments(p.oid) = r.args;
    if n <> 1 then raise exception '% : % fonction(s) trouvee(s)', r.f, n; end if;
    d := replace(pg_get_functiondef(o), chr(13), '');
    if position(replace(r.b, chr(13), '') in d) > 0 then continue; end if;   -- deja fait
    nd := replace(d, replace(r.a, chr(13), ''), replace(r.b, chr(13), ''));
    if nd = d then raise exception '% : texte introuvable : %', r.f, r.a; end if;
    execute nd;
  end loop;
end $$;

select public.rc__tour_auto();   -- ouvre tout de suite le prochain (une erreur s'affiche ici)
notify pgrst, 'reload schema';
