-- 30/12/2026 : tournois de Pile de jaquettes (jeu 'pl'), et deux tournois tous les soirs : Pile a 19 h 30, Retro Jump a 20 h. 100 % ASCII, relancable.
-- A lancer apres 2026-12-30_tournoi_auto.sql. Il faut l'appli 1.0.69 pour s'inscrire a un tournoi de Pile (les autres sont refuses proprement).

alter table public.rc_tour drop constraint if exists rc_tour_game_check;
alter table public.rc_tour add constraint rc_tour_game_check check (game in ('c4', 'bs', 'rj', 'pl'));

-- appli assez recente pour jouer un match de Pile en tournoi
create or replace function public.rc__pltour_ok(p_device text)
 returns boolean
 language plpgsql
 stable security definer
 set search_path to 'public'
as $function$
declare v text;
begin
  select split_part(coalesce(app_ver, ''), '|', 1) into v from public.rc_players where device = p_device;
  if v is null or v = '' then return false; end if;
  return string_to_array(v, '.')::int[] >= array[1, 0, 69];
exception when others then
  return false;
end $function$;
alter function public.rc__pltour_ok(text) owner to rc_owner;

do $$
declare r record; d text; nd text; o oid; n int;
begin
  for r in select * from (values
    -- manche de Pile = partie rc_rj de type 'pile'
    ('rc__tour_game', 'p_mid bigint', 'elsif jeu = ''rj'' then', 'elsif jeu in (''rj'', ''pl'') then'),
    ('rc__tour_game', 'p_mid bigint', '(p1, p2, status, seed, start_at, end_at, move_at, tmatch)', '(p1, p2, kind, status, seed, start_at, end_at, move_at, tmatch)'),
    ('rc__tour_game', 'p_mid bigint', 'values (a, b, ''playing'', floor(', 'values (a, b, case jeu when ''pl'' then ''pile'' else ''jump'' end, ''playing'', floor('),
    ('rc_admin_tour_save', 'p_device text, p_sig text, p_data text', 'not in (''c4'', ''bs'', ''rj'')', 'not in (''c4'', ''bs'', ''rj'', ''pl'')'),
    ('rc_tour_join', 'p_device text, p_id bigint, p_sig text', 'if exists (select 1 from public.rc_tour_players where tid = p_id and device = p_device)',
     'if t.game = ''pl'' and not public.rc__pltour_ok(p_device) then raise exception ''%'', U&''Mets \00E0 jour l\0027appli (1.0.69) pour t\0027inscrire \00E0 ce tournoi''; end if;
  if exists (select 1 from public.rc_tour_players where tid = p_id and device = p_device)')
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

-- deux tournois automatiques par jour : Pile a 19 h 30, Retro Jump a 20 h (rc_config 'tour_auto', liste slots)
alter table public.rc_tour add column if not exists auto_at timestamptz;   -- heure prevue (start_at peut etre repousse)
update public.rc_tour set auto_at = start_at where auto is not null and auto_at is null;
drop index if exists public.rc_tour_auto;
create unique index if not exists rc_tour_auto2 on public.rc_tour (auto, game) where auto is not null;
update public.rc_tour set name = U&'R\00E9tro Jump du soir' where auto is not null and game = 'rj' and status = 'open' and name = 'Tournoi du soir';
update public.rc_feed set extra = U&'R\00E9tro Jump du soir' where kind = 'tournew' and sys = 'rj' and extra = 'Tournoi du soir';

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
alter function public.rc__tour_auto() owner to rc_owner;

update public.rc_config set value = (value - 'games' - 'hour' - 'min')
  || '{"slots": [{"game": "pl", "hour": 19, "min": 30}, {"game": "rj", "hour": 20, "min": 0}]}'::jsonb where key = 'tour_auto';
select public.rc__tour_auto();   -- ouvre tout de suite les prochains (une erreur s'affiche ici)
notify pgrst, 'reload schema';
