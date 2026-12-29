-- 29/12/2026 : 9 nouvelles cartouches bonus. 100 % ASCII, relancable. A lancer apres 2026-12-27_cartouches_bonus.sql
-- et AVANT de pousser l'appli 1.0.67 (les versions plus anciennes gardent ces cartouches sans les montrer).
--  xray  Rayons X : meilleure rarete de chacun des 6 boosters visible avant le choix (3 paquets, pas les cadeaux)
--  miss  Anti-doublon : au moins une carte manquante dans chaque paquet console (5 paquets ; la moins rare d'abord)
--  plat  Aimant Platine : 25 % au lieu de 10 % dans les paquets d'une console finie (10 paquets)
--  holo  Brillance x3 : brillantes et dorees (10 paquets)       saga  Aimant a sagas : x3 (10 paquets)
--  six   Carte en plus : une carte de plus par paquet (5 paquets)
--  free  Turbo gratuit : paquet gratuit toutes les 3 h (24 h)
--  party Tournee generale : un paquet mixte a chaque joueur en ligne, tout de suite, sans prendre la fente
--  pix3 / half3 / luck3 / duel3 / rec3 : cartouches dorees, x3 (ou -75 %) au lieu de x2 (ou -50 %)
-- Une cartouche comptee en paquets n'est usee que par un paquet sur lequel elle sert.

alter table public.rc_bonus drop constraint if exists rc_bonus_k_check;
alter table public.rc_bonus add constraint rc_bonus_k_check check (k in
  ('pix', 'half', 'luck', 'duel', 'rec', 'xray', 'miss', 'plat', 'holo', 'saga', 'six', 'free', 'party',
   'pix3', 'half3', 'luck3', 'duel3', 'rec3'));
alter table public.rc_pending add column if not exists xray boolean not null default false;

-- 1 = pas de bonus, 2 = cartouche p_k active, 3 = sa version doree
create or replace function public.rc__bonus_x(p_device text, p_k text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select coalesce((select case when a.k = p_k then 2 else 3 end from public.rc_bonus_act a
                    where a.device = p_device and a.k in (p_k, p_k || '3')
                      and (a.ends_at is null or a.ends_at > now()) and (a.packs is null or a.packs > 0)), 1) $function$;

create or replace function public.rc__bonus_use(p_device text, p_k text)
 returns void
 language sql
 security definer
 set search_path to 'public'
as $function$
  update public.rc_bonus_act set packs = packs - 1 where device = p_device and k in (p_k, p_k || '3') and packs > 0 $function$;

create or replace function public.rc__price_for(p_device text, k text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select public.rc__pack_base(k) * (100 - greatest(public.rc__promo(k), case public.rc__bonus_x(p_device, 'half') when 3 then 75 when 2 then 50 else 0 end)) / 100 $function$;

-- paquet gratuit : 6 h (reglage free_hours), evenement free_fast, ou 3 h avec Turbo gratuit
create or replace function public.rc__free_in(p_dev text)
 returns integer
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select coalesce((select greatest(0, ceil(extract(epoch from (last_free_at
           + make_interval(hours => least(coalesce(public.rc__effect('free_fast'), public.rc__cfg('free_hours', 6))::int,
                                          case when public.rc__bonus_x(p_dev, 'free') > 1 then 3 else 1000 end)) - now()))))::int
         from public.rc_players where device = p_dev), 0) $function$;

-- tirage : cartouche gagnee, ou null (poids sur 100)
create or replace function public.rc__bonus_drop(p_device text, p_kind text, p_sys text)
 returns text
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare n numeric := public.rc__cfg('bonus', 30); v text; x float;
begin
  if n <= 0 then return null; end if;
  if p_kind in ('console', 'sconsole') and exists (select 1 from public.rc_milestones where device = p_device and sys = p_sys and step = 100) then
    n := n / 2;
  end if;
  if random() * n >= 1 then return null; end if;
  x := random() * 100;
  select t.k into v from (
    select w.k, w.o, sum(w.p) over (order by w.o) s from (values
      (1, 'pix', 10), (2, 'luck', 10), (3, 'duel', 10), (4, 'rec', 10), (5, 'holo', 10), (6, 'saga', 9), (7, 'half', 8), (8, 'free', 8),
      (9, 'six', 7), (10, 'miss', 6), (11, 'xray', 4), (12, 'plat', 4), (13, 'party', 2), (14, 'gold', 2)) w(o, k, p)) t
   where t.s > x order by t.o limit 1;
  if v = 'gold' then v := (array['pix3', 'half3', 'luck3', 'duel3', 'rec3'])[1 + floor(random() * 5)::int]; end if;
  -- Aimant Platine : inutile sans console finie
  if v = 'plat' and not exists (select 1 from public.rc_milestones where device = p_device and step = 100) then v := 'holo'; end if;
  insert into public.rc_bonus (device, k, qty) values (p_device, v, 1)
  on conflict (device, k) do update set qty = public.rc_bonus.qty + 1;
  return v;
end $function$;

-- avant le tirage des 6 boosters : reglages de la transaction lus par rc__roll, rc__roll_finish, rc__saga_roll, rc__platine_mark
create or replace function public.rc__bonus_pre(p_device text, p_kind text, p_sys text)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare v int;
begin
  if p_kind in ('pokemon', 'cartoon', 'dragonball', 'football', 'onepiece') then return; end if;  -- pas de tirage de rarete
  v := public.rc__bonus_x(p_device, 'luck');
  if v > coalesce(public.rc__effect('rare_x'), 1) then
    perform set_config('rc.luck', v::text, true);
    perform public.rc__bonus_use(p_device, 'luck');
  end if;
  if public.rc__bonus_x(p_device, 'holo') = 2 and coalesce(public.rc__effect('holo_x'), 1) < 3 then
    perform set_config('rc.holo', '3', true);
    perform public.rc__bonus_use(p_device, 'holo');
  end if;
  if public.rc__bonus_x(p_device, 'saga') = 2 then
    perform set_config('rc.saga', '3', true);
    perform public.rc__bonus_use(p_device, 'saga');
  end if;
  if p_kind in ('console', 'sconsole') and public.rc__bonus_x(p_device, 'plat') = 2
     and exists (select 1 from public.rc_milestones where device = p_device and sys = p_sys and step = 100) then
    perform set_config('rc.plat', '0.25', true);
    perform public.rc__bonus_use(p_device, 'plat');
  end if;
end $function$;
alter function public.rc__bonus_pre(text, text, text) owner to rc_owner;

-- apres le tirage : carte en plus, carte manquante ; remet les reglages a zero
create or replace function public.rc__bonus_post(p_device text, p_kind text, p_sys text, p_packs jsonb)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare out jsonb := '[]'::jsonb; pk jsonb; e jsonb; o int; c text; r int;
begin
  perform set_config('rc.luck', '', true);
  perform set_config('rc.holo', '', true);
  perform set_config('rc.saga', '', true);
  if public.rc__bonus_x(p_device, 'six') = 2 then
    for pk in select * from jsonb_array_elements(p_packs) loop
      e := null;
      select t.x into e from jsonb_array_elements(public.rc__draw_pack(p_kind, p_sys, 0)) with ordinality t(x, n)
       where not exists (select 1 from jsonb_array_elements(pk) y where y ->> 'c' = t.x ->> 'c') order by t.n limit 1;
      out := out || jsonb_build_array(case when e is null then pk else pk || jsonb_build_array(e) end);
    end loop;
    perform public.rc__bonus_use(p_device, 'six');
    return out;
  end if;
  if p_kind in ('console', 'sconsole') and public.rc__bonus_x(p_device, 'miss') = 2
     and exists (select 1 from public.rc_cards k where k.sys = p_sys and k.saga is null
                    and not exists (select 1 from public.rc_owned w where w.device = p_device and w.card = k.id and w.finish < 3 and w.qty > 0)) then
    for pk in select * from jsonb_array_elements(p_packs) loop
      if not exists (select 1 from jsonb_array_elements(pk) y join public.rc_cards k on k.id = y ->> 'c'
                      where k.saga is null and k.sys = p_sys and (y ->> 'f')::int < 3
                        and not exists (select 1 from public.rc_owned w where w.device = p_device and w.card = k.id and w.finish < 3 and w.qty > 0)) then
        select k.id, k.rarity into c, r from public.rc_cards k where k.sys = p_sys and k.saga is null
           and not exists (select 1 from public.rc_owned w where w.device = p_device and w.card = k.id and w.finish < 3 and w.qty > 0)
         order by k.rarity, random() limit 1;
        -- prend la place de la carte la plus commune
        select (t.n - 1)::int, t.x into o, e from jsonb_array_elements(pk) with ordinality t(x, n)
         order by (t.x ->> 'r')::int, (t.x ->> 'f')::int, t.n limit 1;
        pk := jsonb_set(pk, array[o::text], jsonb_build_object('c', c, 'f', case when (e ->> 'f')::int < 3 then (e ->> 'f')::int else 0 end, 'r', r));
      end if;
      out := out || jsonb_build_array(pk);
    end loop;
    perform public.rc__bonus_use(p_device, 'miss');
    return out;
  end if;
  return p_packs;
end $function$;
alter function public.rc__bonus_post(text, text, text, jsonb) owner to rc_owner;

-- Rayons X : meilleure carte (rarete, finition) de chaque booster en attente, null sans la cartouche
create or replace function public.rc__xray(p_device text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select (select jsonb_agg((select jsonb_build_object('r', (y ->> 'r')::int, 'f', (y ->> 'f')::int) from jsonb_array_elements(t.p) y
                             order by ((y ->> 'f')::int = 4) desc, (y ->> 'r')::int * 3 + (y ->> 'f')::int desc limit 1) order by t.n)
            from jsonb_array_elements(d.packs) with ordinality t(p, n))
    from public.rc_pending d where d.device = p_device and d.xray $function$;
alter function public.rc__xray(text) owner to rc_owner;

create or replace function public.rc_bonus_start(p_device text, p_k text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare me public.rc_players; r record; n int := 0;
begin
  perform public.rc__check(p_sig, p_device || '|bonus|' || coalesce(p_k, ''));
  select * into me from public.rc_players where device = p_device for update;
  if me.device is null then raise exception 'joueur inconnu'; end if;
  if p_k <> 'party' and public.rc__bonus_json(p_device) -> 'act' <> 'null'::jsonb then raise exception 'bonus en cours'; end if;
  update public.rc_bonus set qty = qty - 1 where device = p_device and k = p_k and qty > 0;
  if not found then raise exception 'aucune cartouche'; end if;
  if p_k = 'party' then
    -- un paquet mixte pour chaque joueur en ligne (moi compris), comptes bloques ou de moins de 24 h exclus
    perform set_config('rc.gift_from', U&'Tourn\00E9e de ' || coalesce(me.name, '?'), true);
    for r in select device from public.rc_players
              where device = p_device or (seen_at > now() - interval '75 seconds' and not coalesce(blocked, false) and created_at < now() - interval '24 hours') loop
      perform public.rc__grant(r.device, '{"packs": {"mixte": 1}}'::jsonb);
      n := n + 1;
    end loop;
    perform set_config('rc.gift_from', '', true);
    perform public.rc__feed_put(p_device, 'party', null, null, null, null, n, null);
    return public.rc__bonus_json(p_device) || jsonb_build_object('party', n);
  end if;
  insert into public.rc_bonus_act (device, k, at, ends_at, packs)
  values (p_device, p_k, now(),
          now() + case when p_k in ('pix', 'duel', 'free', 'pix3', 'duel3') then interval '24 hours'
                       when p_k in ('half', 'half3') then interval '15 hours' when p_k in ('rec', 'rec3') then interval '1 hour' end,
          case when p_k in ('half', 'luck', 'plat', 'holo', 'saga', 'half3', 'luck3') then 10
               when p_k in ('miss', 'six') then 5 when p_k = 'xray' then 3 end)
  on conflict (device) do update set k = excluded.k, at = excluded.at, ends_at = excluded.ends_at, packs = excluded.packs;
  return public.rc__bonus_json(p_device);
end $function$;

do $$
declare r record; d text; nd text; o oid; n int;
begin
  for r in select * from (values
    ('rc_open_choice', 'p_device text, p_kind text, p_sys text, p_sig text', 'if public.rc__bonus_x(p_device, ''luck'') = 2 and coalesce(public.rc__effect(''rare_x''), 1) < 2
     and coalesce(gk, p_kind) not in (''pokemon'', ''cartoon'', ''dragonball'', ''football'', ''onepiece'') then
    perform set_config(''rc.luck'', ''2'', true);
    perform public.rc__bonus_use(p_device, ''luck'');
  end if;', 'perform public.rc__bonus_pre(p_device, coalesce(gk, p_kind), p_sys);'),
    ('rc_open_choice', 'p_device text, p_kind text, p_sys text, p_sig text', 'perform set_config(''rc.luck'', '''', true);', 'packs := public.rc__bonus_post(p_device, coalesce(gk, p_kind), p_sys, packs);'),
    ('rc_open_choice', 'p_device text, p_kind text, p_sys text, p_sig text', 'insert into public.rc_pending (device, kind, sys, packs, gk) values (p_device, p_kind, p_sys, packs, gk);',
      'insert into public.rc_pending (device, kind, sys, packs, gk, xray)
  values (p_device, p_kind, p_sys, packs, gk, p_kind <> ''gift'' and public.rc__bonus_x(p_device, ''xray'') = 2);
  if p_kind <> ''gift'' then perform public.rc__bonus_use(p_device, ''xray''); end if;'),
    ('rc_open_choice', 'p_device text, p_kind text, p_sys text, p_sig text', '''resumed'', true,', '''resumed'', true, ''xray'', public.rc__xray(p_device),'),
    ('rc_open_choice', 'p_device text, p_kind text, p_sys text, p_sig text', '''resumed'', false,', '''resumed'', false, ''xray'', public.rc__xray(p_device),'),
    ('rc_pending_get', 'p_device text, p_sig text', '''resumed'', true)', '''resumed'', true, ''xray'', public.rc__xray(p_device))'),
    ('rc__roll_finish', '', 'least(coalesce(public.rc__effect(''holo_x''), 1), 5)', 'least(greatest(coalesce(public.rc__effect(''holo_x''), 1), coalesce(nullif(current_setting(''rc.holo'', true), ''''), ''1'')::int), 5)'),
    ('rc__saga_roll', '', 'public.rc__cfg(''saga'', 3.2) / 100', 'public.rc__cfg(''saga'', 3.2) * coalesce(nullif(current_setting(''rc.saga'', true), ''''), ''1'')::int / 100'),
    ('rc__platine_mark', 'p_dev text, p_packs jsonb', 'random() < 0.10', 'random() < coalesce(nullif(current_setting(''rc.plat'', true), ''''), ''0.10'')::float')
  ) v(f, args, a, b) loop
    select count(*), max(p.oid) into n, o from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.proname = r.f and pg_get_function_identity_arguments(p.oid) = r.args;
    if n <> 1 then raise exception '% : % fonction(s) trouvee(s)', r.f, n; end if;
    d := replace(pg_get_functiondef(o), chr(13), '');
    if position(replace(r.b, chr(13), '') in d) > 0 then continue; end if;  -- deja fait
    nd := replace(d, replace(r.a, chr(13), ''), replace(r.b, chr(13), ''));
    if nd = d then raise exception '% : texte introuvable : %', r.f, r.a; end if;
    execute nd;
  end loop;
end $$;

notify pgrst, 'reload schema';
