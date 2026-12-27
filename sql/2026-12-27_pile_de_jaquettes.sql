-- 27/12/2026 : "Pile de jaquettes" (empilement a un doigt), solo du jour + duel en direct.
-- 100 % ASCII, relancable. A lancer AVANT de pousser l'appli 1.0.65 (sans effet sur les versions plus anciennes).
-- Meme montage que la Course de jaquettes :
--  - duel : partie rc_rj avec kind = 'pile' (code client 'pl'), score = boites empilees, memes gains que les autres duels ;
--  - solo : tables rc_pl_* et fonctions rc_pl_solo_* copiees de rc_rn_* (memes lots : rc__rj_solo_prize) ;
--  - plafond : 3 + 3 boites par seconde (une boite met au moins 0,34 s a arriver au-dessus de la pile) ;
--  - propose seulement aux joueurs en 1.0.65 ou plus (rc__pl_ok). Pas de tournoi.
-- Les fonctions existantes sont completees sur place (remplacements verifies : erreur si le texte attendu manque).

create table if not exists public.rc_pl_day (
  day  date primary key,
  seed integer not null,
  paid boolean not null default false
);
create table if not exists public.rc_pl_runs (
  id         bigserial primary key,
  device     text not null,
  day        date not null,
  started_at timestamptz not null default now(),
  score      integer,
  ended_at   timestamptz
);
create index if not exists rc_pl_runs_dev on public.rc_pl_runs (device, started_at desc);
create table if not exists public.rc_pl_best (
  day    date not null,
  device text not null,
  score  integer not null,
  at     timestamptz not null default now(),
  primary key (day, device)
);
create index if not exists rc_pl_best_rank on public.rc_pl_best (day, score desc, at);
create table if not exists public.rc_pl_wins (
  day    date not null,
  place  integer not null,
  device text not null,
  score  integer not null,
  reward jsonb not null,
  primary key (day, place)
);
alter table public.rc_pl_day owner to rc_owner;
alter table public.rc_pl_runs owner to rc_owner;
alter table public.rc_pl_best owner to rc_owner;
alter table public.rc_pl_wins owner to rc_owner;
revoke all on public.rc_pl_day, public.rc_pl_runs, public.rc_pl_best, public.rc_pl_wins from public;
do $$ begin
  revoke all on public.rc_pl_day, public.rc_pl_runs, public.rc_pl_best, public.rc_pl_wins from anon, authenticated;
  revoke all on sequence public.rc_pl_runs_id_seq from anon, authenticated;
exception when undefined_object then null;
end $$;
create or replace trigger rc_pl_runs_rt after insert or update of ended_at on public.rc_pl_runs
  for each statement execute function public.rc__rt_all('duels');

-- copie des fonctions de la course : rn -> pl
do $$
declare f text; d text; s regprocedure;
begin
  foreach f in array array['rc__rn_ok(text)', 'rc__rn_seed(date)', 'rc__rn_solo_pay()', 'rc_rn_solo_board(text)',
                           'rc_rn_solo_start(text,text)', 'rc_rn_solo_end(text,bigint,integer,text)', 'rc_rn_solo_winners(integer)'] loop
    d := pg_get_functiondef(('public.' || f)::regprocedure);
    d := replace(replace(d, 'rc_rn_', 'rc_pl_'), 'rc__rn_', 'rc__pl_');
    d := replace(replace(replace(d, '|rnsstart', '|plsstart'), '|rnsend|', '|plsend|'), '''rnsolo''', '''plsolo''');
    if f like 'rc\_\_rn\_ok%' then
      if position('array[1, 0, 32]' in d) = 0 then raise exception 'rc__rn_ok : version introuvable'; end if;
      d := replace(d, 'array[1, 0, 32]', 'array[1, 0, 65]');
    end if;
    if f like 'rc\_rn\_solo\_end%' then
      if position('100 + floor(40 *' in d) = 0 then raise exception 'rc_rn_solo_end : plafond introuvable'; end if;
      d := replace(d, '100 + floor(40 *', '3 + floor(3 *');
    end if;
    if d ~ '\mrn|_rn' then raise exception 'copie incomplete : %', f; end if;
    execute d;
    s := ('public.' || replace(f, 'rn_', 'pl_'))::regprocedure;
    execute 'alter function ' || s || ' owner to rc_owner';
  end loop;
end $$;

-- fonctions existantes completees
do $$
declare r record; d text; nd text; o oid; n int;
begin
  for r in select * from (values
    ('rc__adm_duels',  'case when kind = ''run'' then ''rn'' else ''rj'' end', 'case kind when ''run'' then ''rn'' when ''pile'' then ''pl'' else ''rj'' end'),
    ('rc__adm_econ',   'case when kind = ''run'' then ''rn'' else ''rj'' end', 'case kind when ''run'' then ''rn'' when ''pile'' then ''pl'' else ''rj'' end'),
    ('rc__adm_player', 'case when kind = ''run'' then ''rn'' else ''rj'' end', 'case kind when ''run'' then ''rn'' when ''pile'' then ''pl'' else ''rj'' end'),
    ('rc__feed_duel',  'case when to_jsonb(new)->>''kind'' = ''run'' then ''rn'' else ''rj'' end', 'case to_jsonb(new)->>''kind'' when ''run'' then ''rn'' when ''pile'' then ''pl'' else ''rj'' end'),
    ('rc__duel_busy',  'or exists (select 1 from public.rc_rn_runs r where', 'or exists (select 1 from public.rc_pl_runs r where r.device = p_device and r.ended_at is null and r.started_at > now() - interval ''3 minutes'')
      or exists (select 1 from public.rc_rn_runs r where'),
    ('rc__tn',         '+ (select count(*)::int from public.rc_rn_wins w where w.device = p_dev)', '+ (select count(*)::int from public.rc_rn_wins w where w.device = p_dev) + (select count(*)::int from public.rc_pl_wins w where w.device = p_dev)'),
    ('rc_admin_x',     'k not in (''c4'', ''bs'', ''rj'', ''rn'')', 'k not in (''c4'', ''bs'', ''rj'', ''rn'', ''pl'')'),
    ('rc_admin_x',     'if k = ''rn'' then k := ''rj''', 'if k in (''rn'', ''pl'') then k := ''rj'''),
    ('rc_duel_ping',   'perform public.rc__rn_solo_pay();', 'perform public.rc__pl_solo_pay(); perform public.rc__rn_solo_pay();'),
    ('rc_duel_ping',   'and (g.kind = ''jump'' or public.rc__rn_ok(p_device))', 'and case g.kind when ''jump'' then true when ''pile'' then public.rc__pl_ok(p_device) else public.rc__rn_ok(p_device) end'),
    ('rc_rj_invite',   'p_kind not in (''jump'', ''run'')', 'p_kind not in (''jump'', ''run'', ''pile'')'),
    ('rc_rj_invite',   'case when p_kind = ''run'' then ''|run'' else '''' end', 'case when p_kind in (''run'', ''pile'') then ''|'' || p_kind else '''' end'),
    ('rc_rj_invite',   'if p_kind = ''run'' and not public.rc__rn_ok(o.device) then', 'if (p_kind = ''run'' and not public.rc__rn_ok(o.device)) or (p_kind = ''pile'' and not public.rc__pl_ok(o.device)) then'),
    ('rc_rj_online',   'case when p_kind = ''run'' then public.rc__rn_ok(q.device) else', 'case when p_kind = ''run'' then public.rc__rn_ok(q.device) when p_kind = ''pile'' then public.rc__pl_ok(q.device) else'),
    ('rc_rj_score',    'case when g.kind = ''run'' then 100 + floor(40 * sec)::int else', 'case when g.kind = ''run'' then 100 + floor(40 * sec)::int when g.kind = ''pile'' then 3 + floor(3 * sec)::int else'),
    ('rc_tops',        '''rn'', rc__tops_list(', '''pl'', rc__tops_list((select jsonb_object_agg(device, n) from (select device, max(score) n from rc_pl_best
               where day >= rc__today() - (v_days - 1) group by device) x)),
    ''rn'', rc__tops_list(')
  ) v(f, a, b) loop
    select count(*), max(p.oid) into n, o from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = r.f;
    if n <> 1 then raise exception '% : % fonction(s) trouvee(s)', r.f, n; end if;
    d := pg_get_functiondef(o);
    if position(r.b in d) > 0 then continue; end if;  -- deja fait
    nd := replace(d, r.a, r.b);
    if nd = d then raise exception '% : texte introuvable : %', r.f, r.a; end if;
    execute nd;
  end loop;
end $$;

notify pgrst, 'reload schema';
