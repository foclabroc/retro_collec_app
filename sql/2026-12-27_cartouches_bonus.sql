-- 27/12/2026 : cartouches bonus (effets personnels, 1 seule active a la fois).
-- 100 % ASCII, relancable. A lancer AVANT de pousser l'appli 1.0.66 (sans effet visible sur les versions plus anciennes).
--  - 5 cartouches : pix (pixels x2, 24 h), half (paquets en pieces a -50 %, 10 paquets dans les 15 h, sans le lot de 5),
--    luck (epiques et legendaires x2, 10 paquets), duel (pieces de duel x2, 24 h), rec (fragments x2, 1 h).
--  - Tirage dans rc_pick : 1 paquet sur 30 (reglage en direct 'bonus' = N, 0 = jamais), 2 fois plus dans les paquets
--    d'une console finie (palier 100). En plus des cartes du paquet.
--  - rc_bonus (reserve), rc_bonus_act (cartouche active) ; ni vente ni echange. Ejecter = perdue.
--  - Pas de cumul avec un evenement : le plus fort des deux compte, et une cartouche comptee en paquets
--    n'est pas usee si l'evenement est au moins aussi fort.
-- Fonctions existantes completees sur place (remplacements verifies : erreur si le texte attendu manque).

create table if not exists public.rc_bonus (
  device text not null,
  k      text not null check (k in ('pix', 'half', 'luck', 'duel', 'rec')),
  qty    integer not null default 0 check (qty >= 0),
  primary key (device, k)
);
create table if not exists public.rc_bonus_act (
  device  text primary key,
  k       text not null,
  at      timestamptz not null default now(),
  ends_at timestamptz,
  packs   integer
);
alter table public.rc_bonus owner to rc_owner;
alter table public.rc_bonus_act owner to rc_owner;
revoke all on public.rc_bonus, public.rc_bonus_act from public;
do $$ begin
  revoke all on public.rc_bonus, public.rc_bonus_act from anon, authenticated;
exception when undefined_object then null;
end $$;

-- 2 si la cartouche p_k du joueur est active, 1 sinon
create or replace function public.rc__bonus_x(p_device text, p_k text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select case when exists (select 1 from public.rc_bonus_act a where a.device = p_device and a.k = p_k
                             and (a.ends_at is null or a.ends_at > now()) and (a.packs is null or a.packs > 0)) then 2 else 1 end $function$;
alter function public.rc__bonus_x(text, text) owner to rc_owner;

-- un paquet de moins sur une cartouche comptee en paquets
create or replace function public.rc__bonus_use(p_device text, p_k text)
 returns void
 language sql
 security definer
 set search_path to 'public'
as $function$
  update public.rc_bonus_act set packs = packs - 1 where device = p_device and k = p_k and packs > 0 $function$;
alter function public.rc__bonus_use(text, text) owner to rc_owner;

-- reserve + cartouche active, pour l'appli
create or replace function public.rc__bonus_json(p_device text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select jsonb_build_object(
    'inv', coalesce((select jsonb_object_agg(b.k, b.qty) from public.rc_bonus b where b.device = p_device and b.qty > 0), '{}'::jsonb),
    'act', (select jsonb_build_object('k', a.k, 'packs', a.packs, 'secs', ceil(extract(epoch from a.ends_at - now()))::int)
              from public.rc_bonus_act a where a.device = p_device
               and (a.ends_at is null or a.ends_at > now()) and (a.packs is null or a.packs > 0))) $function$;
alter function public.rc__bonus_json(text) owner to rc_owner;

-- tirage a l'ouverture d'un paquet : la cartouche gagnee, ou null
create or replace function public.rc__bonus_drop(p_device text, p_kind text, p_sys text)
 returns text
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare n numeric := public.rc__cfg('bonus', 30); v text;
begin
  if n <= 0 then return null; end if;
  if p_kind in ('console', 'sconsole') and exists (select 1 from public.rc_milestones where device = p_device and sys = p_sys and step = 100) then
    n := n / 2;
  end if;
  if random() * n >= 1 then return null; end if;
  v := (array['pix', 'half', 'luck', 'duel', 'rec'])[1 + floor(random() * 5)::int];
  insert into public.rc_bonus (device, k, qty) values (p_device, v, 1)
  on conflict (device, k) do update set qty = public.rc_bonus.qty + 1;
  return v;
end $function$;
alter function public.rc__bonus_drop(text, text, text) owner to rc_owner;

-- inserer une cartouche (une seule a la fois)
create or replace function public.rc_bonus_start(p_device text, p_k text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
begin
  perform public.rc__check(p_sig, p_device || '|bonus|' || coalesce(p_k, ''));
  perform 1 from public.rc_players where device = p_device for update;
  if not found then raise exception 'joueur inconnu'; end if;
  if public.rc__bonus_json(p_device) -> 'act' <> 'null'::jsonb then raise exception 'bonus en cours'; end if;
  update public.rc_bonus set qty = qty - 1 where device = p_device and k = p_k and qty > 0;
  if not found then raise exception 'aucune cartouche'; end if;
  insert into public.rc_bonus_act (device, k, at, ends_at, packs)
  values (p_device, p_k, now(),
          now() + case p_k when 'pix' then interval '24 hours' when 'duel' then interval '24 hours'
                           when 'half' then interval '15 hours' when 'rec' then interval '1 hour' end,
          case when p_k in ('half', 'luck') then 10 end)
  on conflict (device) do update set k = excluded.k, at = excluded.at, ends_at = excluded.ends_at, packs = excluded.packs;
  return public.rc__bonus_json(p_device);
end $function$;
alter function public.rc_bonus_start(text, text, text) owner to rc_owner;

-- ejecter la cartouche active : elle est perdue
create or replace function public.rc_bonus_eject(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
begin
  perform public.rc__check(p_sig, p_device || '|bonuseject');
  delete from public.rc_bonus_act where device = p_device;
  return public.rc__bonus_json(p_device);
end $function$;
alter function public.rc_bonus_eject(text, text) owner to rc_owner;

-- prix de base d'un paquet, prix public (promo d'evenement), prix pour un joueur (promo ou cartouche : la meilleure)
create or replace function public.rc__pack_base(k text)
 returns integer
 language sql
 stable
as $function$
  select case k when 'free' then 0 when 'mixte' then public.rc__cfg('mixte', 100)::int when 'console' then public.rc__cfg('console', 150)::int
                when 'premium' then public.rc__cfg('premium', 400)::int
                when 'mystery' then public.rc__cfg('mystery', 120)::int when 'dragonball' then 400 when 'football' then 400 when 'onepiece' then 400
                when 'gift' then 0 when 'lot' then 0 end $function$;
alter function public.rc__pack_base(text) owner to rc_owner;
create or replace function public.rc__pack_price(k text)
 returns integer
 language sql
 stable
as $function$
  select public.rc__pack_base(k) * (100 - public.rc__promo(k)) / 100 $function$;
alter function public.rc__pack_price(text) owner to rc_owner;
create or replace function public.rc__price_for(p_device text, k text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select public.rc__pack_base(k) * (100 - greatest(public.rc__promo(k), case when public.rc__bonus_x(p_device, 'half') = 2 then 50 else 0 end)) / 100 $function$;
alter function public.rc__price_for(text, text) owner to rc_owner;

do $$
declare r record; d text; nd text; o oid; n int;
begin
  for r in select * from (values
    ('rc_open_choice', 'price int := public.rc__pack_price(p_kind);', 'price int := public.rc__price_for(p_device, p_kind);'),
    ('rc_open_choice', 'set coins = coins - price where device = p_device;', 'set coins = coins - price where device = p_device;
    if price < public.rc__pack_price(p_kind) then perform public.rc__bonus_use(p_device, ''half''); end if;  -- cartouche moitie prix'),
    ('rc_open_choice', 'for i in 1..6 loop', '-- cartouche chance : paquets avec tirage de rarete seulement, pas usee si un evenement fait aussi bien
  if public.rc__bonus_x(p_device, ''luck'') = 2 and coalesce(public.rc__effect(''rare_x''), 1) < 2
     and coalesce(gk, p_kind) not in (''pokemon'', ''cartoon'', ''dragonball'', ''football'', ''onepiece'') then
    perform set_config(''rc.luck'', ''2'', true);
    perform public.rc__bonus_use(p_device, ''luck'');
  end if;
  for i in 1..6 loop'),
    ('rc_open_choice', 'packs := public.rc__platine_mark(p_device, packs);', 'perform set_config(''rc.luck'', '''', true);
  packs := public.rc__platine_mark(p_device, packs);'),
    ('rc__roll',         'least(coalesce(public.rc__effect(''rare_x''), 1), 5)', 'least(greatest(coalesce(public.rc__effect(''rare_x''), 1), coalesce(nullif(current_setting(''rc.luck'', true), ''''), ''1'')::int), 5)'),
    ('rc__c4_finish',    'coins + 150 * m', 'coins + 150 * greatest(m, public.rc__bonus_x(device, ''duel''))'),
    ('rc__c4_finish',    'coins + 10 * m',  'coins + 10 * greatest(m, public.rc__bonus_x(device, ''duel''))'),
    ('rc__bs_finish',    'coins + 150 * m', 'coins + 150 * greatest(m, public.rc__bonus_x(device, ''duel''))'),
    ('rc__bs_finish',    'coins + 10 * m',  'coins + 10 * greatest(m, public.rc__bonus_x(device, ''duel''))'),
    ('rc__rj_finish',    'coins + 150 * m', 'coins + 150 * greatest(m, public.rc__bonus_x(device, ''duel''))'),
    ('rc__rj_finish',    'coins + 10 * m',  'coins + 10 * greatest(m, public.rc__bonus_x(device, ''duel''))'),
    ('rc_recycle',       'least(coalesce(public.rc__effect(''recycle_x''), 1), 5)', 'least(greatest(coalesce(public.rc__effect(''recycle_x''), 1), public.rc__bonus_x(p_device, ''rec'')), 5)'),
    ('rc_recycle_dupes', 'least(coalesce(public.rc__effect(''recycle_x''), 1), 5)', 'least(greatest(coalesce(public.rc__effect(''recycle_x''), 1), public.rc__bonus_x(p_device, ''rec'')), 5)'),
    ('rc__ev_players_trg', 'm := public.rc__effect(''pixels_x2'');', 'm := greatest(coalesce(public.rc__effect(''pixels_x2''), 1), public.rc__bonus_x(new.device, ''pix''));'),
    ('rc_pick',          '''pixel_gain'', case when', '''bonus'', public.rc__bonus_drop(p_device, coalesce(pd.gk, pd.kind), pd.sys),
                            ''pixel_x'', greatest(coalesce(public.rc__effect(''pixels_x2''), 1), public.rc__bonus_x(p_device, ''pix'')),
                            ''pixel_gain'', case when'),
    ('rc_notifs',        '''lot_price'', public.rc__lot_price(),', '''lot_price'', public.rc__lot_price(), ''bonus'', public.rc__bonus_json(p_device),'),
    ('rc__live',         '''mystery'', public.rc__promo(''mystery''),', '''mystery'', public.rc__promo(''mystery''), ''dragonball'', public.rc__promo(''dragonball''),
                                ''football'', public.rc__promo(''football''), ''onepiece'', public.rc__promo(''onepiece''),'),
    ('rc__live',         '''chest_coins'', public.rc__cfg(', '''bonus'', public.rc__cfg(''bonus'', 30), ''chest_coins'', public.rc__cfg('),
    ('rc_admin_set_live', '''mystery'', ''chest_coins'',', '''mystery'', ''bonus'', ''chest_coins'',')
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
