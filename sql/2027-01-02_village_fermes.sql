-- 02/01/2027 : le Village (fermes) remplace le Voisinage. 100 % ASCII, relancable. A lancer avant l'appli 1.0.72.
-- Tout se decide ici : heure du serveur, recoltes, gains, limites. L'appli n'envoie que des demandes.
-- Verrous : toujours les joueurs d'abord (tries par device), puis la ferme : un double appui ne recolte pas deux fois.
-- Reglages sans toucher au code : rc_config 'farm' = {"sun": {"p": 40, "m": 480, "n": 100, "mx": 99}, ...} (champs facultatifs).

create table if not exists public.rc_farm (
  device      text primary key,
  name        text,                       -- null = nom par defaut (appli)
  name_day    date,                       -- dernier changement de nom (1 par jour)
  own         int not null default 6 check (own between 6 and 12),
  guard_until timestamptz,                -- epouvantail
  created_at  timestamptz not null default now()
);
create table if not exists public.rc_farm_plots (
  device     text not null,
  k          int  not null check (k between 0 and 11),
  crop       text not null,
  mins       int  not null,               -- duree totale de la pousse
  planted_at timestamptz not null default now(),
  ready_at   timestamptz not null,
  watered    boolean not null default false,  -- par le proprietaire
  helped     boolean not null default false,  -- par un voisin
  thief      text,                        -- un seul vol (ou essai) par plante
  stolen     int  not null default 0,
  primary key (device, k)
);
-- aides et vols (limites du jour + journal du joueur)
create table if not exists public.rc_farm_acts (
  id     bigserial primary key,
  at     timestamptz not null default now(),
  day    date not null default public.rc__today(),
  device text not null,                   -- qui agit
  owner  text not null,                   -- chez qui
  kind   text not null check (kind in ('help', 'steal', 'caught')),
  crop   text,
  u      text,
  n      int not null default 0
);
create index if not exists rc_farm_acts_dev on public.rc_farm_acts (device, day);
create index if not exists rc_farm_acts_own on public.rc_farm_acts (owner, id desc);
-- boite aux lettres
create table if not exists public.rc_farm_mail (
  id       bigserial primary key,
  at       timestamptz not null default now(),
  day      date not null default public.rc__today(),
  sender   text not null,
  receiver text not null,
  msg      text not null,
  read_at  timestamptz,
  gone     boolean not null default false, -- supprime par le destinataire
  reported boolean not null default false
);
create index if not exists rc_farm_mail_to on public.rc_farm_mail (receiver, id desc);
create index if not exists rc_farm_mail_from on public.rc_farm_mail (sender, day);
create table if not exists public.rc_farm_blocks (
  device  text not null,
  blocked text not null,
  primary key (device, blocked)
);
do $$ declare t text; begin
  foreach t in array array['rc_farm', 'rc_farm_plots', 'rc_farm_acts', 'rc_farm_mail', 'rc_farm_blocks'] loop
    execute format('alter table public.%I owner to rc_owner', t);
    execute format('revoke all on public.%I from public', t);
  end loop;
end $$;

-- graines : prix, minutes, gain (u, n), volable, nombre maximum plante a la fois
create or replace function public.rc__farm_crops()
 returns table(c text, o int, p int, m int, u text, n int, s boolean, mx int)
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select b.c, b.o, coalesce((j -> b.c ->> 'p')::int, b.p), coalesce((j -> b.c ->> 'm')::int, b.m), b.u,
         coalesce((j -> b.c ->> 'n')::int, b.n), b.s, coalesce((j -> b.c ->> 'mx')::int, b.mx)
    from (values ('coin', 1, 10, 60, 'coins', 20, true, 99), ('sun', 2, 40, 480, 'coins', 100, true, 99),
                 ('frag', 3, 30, 360, 'frag', 15, true, 99), ('pix', 4, 80, 1440, 'px', 2, false, 99),
                 ('pack', 5, 60, 1440, 'packs', 1, false, 2), ('cart', 6, 250, 2880, 'carts', 1, false, 1)) b(c, o, p, m, u, n, s, mx),
         (select coalesce((select value from public.rc_config where key = 'farm'), '{}'::jsonb) j) x $function$;

create or replace function public.rc__farm_price(p_own int)
 returns int
 language sql
 immutable
as $function$
  select (array[300, 600, 1000, 1500, 2500, 4000])[p_own - 5] $function$;

-- part du voleur : 20 %, arrondi au-dessus
create or replace function public.rc__farm_cut(p_n int)
 returns int
 language sql
 immutable
as $function$
  select ceil(p_n * 0.2)::int $function$;

create or replace function public.rc__farm_json(p_dev text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select jsonb_build_object(
    'name', (select name from public.rc_farm where device = p_dev),
    'own', coalesce((select own from public.rc_farm where device = p_dev), 6),
    'guard', coalesce((select greatest(0, extract(epoch from guard_until - now()))::int from public.rc_farm where device = p_dev), 0),
    'plots', coalesce((select jsonb_agg(jsonb_build_object('k', x.k, 'c', x.crop, 'l', extract(epoch from x.ready_at - now())::int, 'm', x.mins,
                                                           'w', x.watered, 'h', x.helped, 't', x.thief is not null, 'x', x.stolen) order by x.k)
                         from public.rc_farm_plots x where x.device = p_dev), '[]'::jsonb)) $function$;

-- toutes les fermes du village (joueurs vus dans les 7 derniers jours, comme rc_board)
create or replace function public.rc_farm_board()
 returns table(pid text, farm jsonb)
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select p.pid, public.rc__farm_json(p.device)
    from public.rc_farm f join public.rc_players p on p.device = f.device
   where greatest(p.seen_at, p.last_login::timestamptz) > now() - interval '7 days' limit 300 $function$;

create or replace function public.rc__farm_view(p_device text, p_owner text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select public.rc__farm_json(p_owner) || jsonb_build_object(
    'pid', (select pid from public.rc_players where device = p_owner),
    'crops', (select jsonb_agg(to_jsonb(c) order by c.o) from public.rc__farm_crops() c),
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

create or replace function public.rc_farm_get(p_device text, p_pid text, p_sig text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'public', 'extensions'
as $function$
declare o text;
begin
  perform public.rc__check(p_sig, p_device || '|farm|' || coalesce(p_pid, ''));
  if not exists (select 1 from public.rc_players where device = p_device) then raise exception 'joueur inconnu'; end if;
  select device into o from public.rc_players where pid = p_pid;
  if o is null then raise exception 'joueur inconnu'; end if;
  return public.rc__farm_view(p_device, o);
end $function$;

create or replace function public.rc_farm_log(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'public', 'extensions'
as $function$
begin
  perform public.rc__check(p_sig, p_device || '|farmlog');
  return coalesce((select jsonb_agg(jsonb_build_object('at', a.at, 'kind', a.kind, 'mine', a.device = p_device, 'name', p.name, 'pid', p.pid,
                                                       'c', a.crop, 'u', a.u, 'n', a.n) order by a.id desc)
    from (select * from public.rc_farm_acts where owner = p_device or device = p_device order by id desc limit 40) a
    join public.rc_players p on p.device = case when a.device = p_device then a.owner else a.device end), '[]'::jsonb);
end $function$;

-- previent le proprietaire (canal du joueur) et le village
create or replace function public.rc__farm_tell(p_owner text, p_what text, p_from text, p_x jsonb default '{}'::jsonb)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  if p_what is not null then
    perform public.rc__rt_safe(public.rc__rt_topic(p_owner), 'me',
      jsonb_build_object('k', 'farm', 'what', p_what, 'name', (select name from public.rc_players where device = p_from)) || p_x);
  end if;
  perform public.rc__rt_safe('rc_all', 'farm', jsonb_build_object('pid', (select pid from public.rc_players where device = p_owner)));
end $function$;

create or replace function public.rc__farm_open(p_dev text)
 returns public.rc_farm
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare f public.rc_farm;
begin
  insert into public.rc_farm (device) values (p_dev) on conflict do nothing;
  select * into f from public.rc_farm where device = p_dev for update;
  return f;
end $function$;

create or replace function public.rc_farm_plant(p_device text, p_k int, p_crop text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; f public.rc_farm; g record;
begin
  perform public.rc__check(p_sig, p_device || '|farmplant|' || p_k || '|' || coalesce(p_crop, ''));
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  f := public.rc__farm_open(p_device);
  select * into g from public.rc__farm_crops() where c = p_crop;
  if g.c is null or p_k is null or p_k < 0 or p_k >= f.own then raise exception 'farm_bad'; end if;
  if exists (select 1 from public.rc_farm_plots where device = p_device and k = p_k) then raise exception 'farm_busy'; end if;
  if (select count(*) from public.rc_farm_plots where device = p_device and crop = p_crop) >= g.mx then raise exception 'farm_max'; end if;
  if v.coins < g.p then raise exception '%', U&'pas assez de pi\00E8ces'; end if;
  update public.rc_players set coins = coins - g.p where device = p_device;
  insert into public.rc_farm_plots (device, k, crop, mins, ready_at) values (p_device, p_k, p_crop, g.m, now() + make_interval(mins => g.m));
  perform public.rc__act(p_device, 'reward', 2, 'ferme : graine ' || p_crop);
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;

-- arroser : chez soi, ou chez un voisin (+5 pieces, 5 par jour dont 2 par ferme)
create or replace function public.rc_farm_water(p_device text, p_pid text, p_k int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; o text; x public.rc_farm_plots; mine boolean;
begin
  perform public.rc__check(p_sig, p_device || '|farmwater|' || coalesce(p_pid, '') || '|' || p_k);
  select * into v from public.rc_players where device = p_device for update;
  select device into o from public.rc_players where pid = p_pid;
  if v.device is null or o is null then raise exception 'joueur inconnu'; end if;
  mine := o = p_device;
  perform public.rc__farm_open(o);
  select * into x from public.rc_farm_plots where device = o and k = p_k;
  if x.k is null then raise exception 'farm_empty'; end if;
  if x.ready_at <= now() then raise exception 'farm_ripe'; end if;
  if (mine and x.watered) or (not mine and x.helped) then raise exception 'farm_wet'; end if;
  if not mine then
    perform public.rc__not_blocked(p_device);
    if v.created_at > now() - interval '24 hours' then raise exception 'farm_new'; end if;
    if (select count(*) from public.rc_farm_acts where device = p_device and day = public.rc__today() and kind = 'help') >= 5
       or (select count(*) from public.rc_farm_acts where device = p_device and owner = o and day = public.rc__today() and kind = 'help') >= 2 then
      raise exception 'farm_limit';
    end if;
    insert into public.rc_farm_acts (device, owner, kind, crop, u, n) values (p_device, o, 'help', x.crop, 'coins', 5);
    update public.rc_players set coins = coins + 5 where device = p_device;
    perform public.rc__act(p_device, 'reward', 2, 'ferme : arrosage chez un voisin', null, null, (select name from public.rc_players where device = o));
  end if;
  update public.rc_farm_plots
     set ready_at = now() + (ready_at - now()) * 0.85, watered = watered or mine, helped = helped or not mine
   where device = o and k = p_k;
  perform public.rc__farm_tell(o, case when mine then null else 'help' end, p_device, jsonb_build_object('c', x.crop));
  return public.rc__farm_view(p_device, o);
end $function$;

-- une cartouche au hasard (memes poids que les paquets)
create or replace function public.rc__bonus_give(p_device text)
 returns text
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare v text; x float := random() * 100;
begin
  select t.k into v from (
    select w.k, w.o, sum(w.p) over (order by w.o) s from (values
      (1, 'pix', 10), (2, 'luck', 10), (3, 'duel', 10), (4, 'rec', 10), (5, 'holo', 10), (6, 'saga', 9), (7, 'half', 8), (8, 'free', 8),
      (9, 'six', 7), (10, 'miss', 6), (11, 'xray', 4), (12, 'plat', 4), (13, 'party', 2), (14, 'gold', 2)) w(o, k, p)) t
   where t.s > x order by t.o limit 1;
  if v = 'gold' then v := (array['pix3', 'half3', 'luck3', 'duel3', 'rec3'])[1 + floor(random() * 5)::int]; end if;
  if v = 'plat' and not exists (select 1 from public.rc_milestones where device = p_device and step = 100) then v := 'holo'; end if;
  insert into public.rc_bonus (device, k, qty) values (p_device, v, 1)
  on conflict (device, k) do update set qty = public.rc_bonus.qty + 1;
  return v;
end $function$;

-- recolter une parcelle, ou toutes (p_k = -1)
create or replace function public.rc_farm_harvest(p_device text, p_k int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare x record; q int; gold boolean := false; co int := 0; px int := 0; fr int := 0; pk int := 0; ca jsonb := '[]'::jsonb; nb int := 0;
begin
  perform public.rc__check(p_sig, p_device || '|farmharvest|' || p_k);
  perform 1 from public.rc_players where device = p_device for update;
  if not found then raise exception 'joueur inconnu'; end if;
  perform public.rc__farm_open(p_device);
  for x in delete from public.rc_farm_plots where device = p_device and ready_at <= now() and (p_k = -1 or k = p_k) returning * loop
    nb := nb + 1;
    declare g record;
    begin
      select * into g from public.rc__farm_crops() where c = x.crop;
      if g.c is null then continue; end if;
      q := greatest(0, g.n - x.stolen);
      if g.u in ('coins', 'frag', 'px') and random() < 0.05 then q := q * 2; gold := true; end if;
      if g.u = 'coins' then co := co + q; elsif g.u = 'px' then px := px + q; elsif g.u = 'frag' then fr := fr + q;
      elsif g.u = 'packs' then pk := pk + q;
      elsif g.u = 'carts' then ca := ca || to_jsonb(public.rc__bonus_give(p_device)); end if;
    end;
  end loop;
  if nb = 0 then raise exception 'farm_unripe'; end if;
  update public.rc_players set coins = coins + co, pixels = pixels + px, fragments = fragments + fr where device = p_device;
  if pk > 0 then
    perform set_config('rc.gift_from', 'Ma ferme', true);
    perform public.rc__grant(p_device, jsonb_build_object('packs', jsonb_build_object('mixte', pk)));
    perform set_config('rc.gift_from', '', true);
  end if;
  perform public.rc__act(p_device, 'reward', 2, 'ferme : ' || nb || U&' r\00E9colte(s)' || case when fr > 0 then ', ' || fr || ' fragments' else '' end
    || case when pk > 0 then ', ' || pk || ' paquet(s)' else '' end || case when ca <> '[]'::jsonb then ', cartouche' else '' end);
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device)
      || jsonb_build_object('got', jsonb_build_object('coins', co, 'px', px, 'frag', fr, 'packs', pk, 'carts', ca, 'gold', gold));
end $function$;

-- voler 20 % d'une recolte mure depuis plus d'1 h (3 par jour, 1 par ferme) ; l'epouvantail attrape un voleur sur deux
create or replace function public.rc_farm_steal(p_device text, p_pid text, p_k int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; w public.rc_players; o text; f public.rc_farm; x public.rc_farm_plots; g record; q int; r jsonb;
begin
  perform public.rc__check(p_sig, p_device || '|farmsteal|' || coalesce(p_pid, '') || '|' || p_k);
  select device into o from public.rc_players where pid = p_pid;
  if o is null or o = p_device then raise exception 'farm_bad'; end if;
  perform 1 from public.rc_players where device in (p_device, o) order by device for update;
  select * into v from public.rc_players where device = p_device;
  select * into w from public.rc_players where device = o;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  perform public.rc__not_blocked(p_device);
  if v.created_at > now() - interval '24 hours' then raise exception 'farm_new'; end if;
  if w.created_at > now() - interval '24 hours' then raise exception 'farm_safe'; end if;
  f := public.rc__farm_open(o);
  select * into x from public.rc_farm_plots where device = o and k = p_k;
  if x.k is null then raise exception 'farm_empty'; end if;
  select * into g from public.rc__farm_crops() where c = x.crop;
  if g.c is null or not g.s then raise exception 'farm_nosteal'; end if;
  if x.ready_at > now() - interval '1 hour' then raise exception 'farm_early'; end if;
  if x.thief is not null then raise exception 'farm_robbed'; end if;
  if (select count(*) from public.rc_farm_acts where device = p_device and day = public.rc__today() and kind <> 'help') >= 3
     or exists (select 1 from public.rc_farm_acts where device = p_device and owner = o and day = public.rc__today() and kind <> 'help') then
    raise exception 'farm_limit';
  end if;
  if f.guard_until > now() and random() < 0.5 then
    q := least(10, greatest(v.coins, 0));
    update public.rc_farm_plots set thief = p_device where device = o and k = p_k;
    update public.rc_players set coins = coins - q where device = p_device;
    update public.rc_players set coins = coins + q where device = o;
    insert into public.rc_farm_acts (device, owner, kind, crop, u, n) values (p_device, o, 'caught', x.crop, 'coins', q);
    perform public.rc__act(p_device, 'reward', 2, U&'ferme : attrap\00E9 par un \00E9pouvantail', null, null, w.name);
    perform public.rc__act(o, 'reward', 2, U&'ferme : voleur attrap\00E9', null, null, v.name);
    r := jsonb_build_object('caught', true, 'n', q);
    perform public.rc__farm_tell(o, 'caught', p_device, jsonb_build_object('n', q));
  else
    q := public.rc__farm_cut(g.n);
    update public.rc_farm_plots set thief = p_device, stolen = q where device = o and k = p_k;
    update public.rc_players set coins = coins + case when g.u = 'coins' then q else 0 end,
                                 fragments = fragments + case when g.u = 'frag' then q else 0 end where device = p_device;
    insert into public.rc_farm_acts (device, owner, kind, crop, u, n) values (p_device, o, 'steal', x.crop, g.u, q);
    perform public.rc__act(p_device, 'reward', 2, 'ferme : vol, ' || q || case g.u when 'frag' then ' fragments' else U&' pi\00E8ces' end, null, null, w.name);
    r := jsonb_build_object('caught', false, 'n', q, 'u', g.u);
    perform public.rc__farm_tell(o, 'steal', p_device, jsonb_build_object('n', q, 'u', g.u, 'c', x.crop));
  end if;
  return public.rc__farm_view(p_device, o) || jsonb_build_object('steal', r);
end $function$;

create or replace function public.rc_farm_buy(p_device text, p_own int, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; f public.rc_farm; pr int;
begin
  -- p_own = nombre de parcelles avant l'achat : un double appui n'en achete pas deux
  perform public.rc__check(p_sig, p_device || '|farmbuy|' || p_own);
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  f := public.rc__farm_open(p_device);
  if f.own <> p_own or f.own >= 12 then raise exception 'farm_bad'; end if;
  pr := public.rc__farm_price(f.own);
  if v.coins < pr then raise exception '%', U&'pas assez de pi\00E8ces'; end if;
  update public.rc_players set coins = coins - pr where device = p_device;
  update public.rc_farm set own = own + 1 where device = p_device;
  perform public.rc__act(p_device, 'reward', 2, 'ferme : nouvelle parcelle');
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;

create or replace function public.rc_farm_guard(p_device text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; f public.rc_farm;
begin
  perform public.rc__check(p_sig, p_device || '|farmguard');
  select * into v from public.rc_players where device = p_device for update;
  if v.device is null then raise exception 'joueur inconnu'; end if;
  f := public.rc__farm_open(p_device);
  if f.guard_until > now() then raise exception 'farm_guard'; end if;
  if v.coins < 50 then raise exception '%', U&'pas assez de pi\00E8ces'; end if;
  update public.rc_players set coins = coins - 50 where device = p_device;
  update public.rc_farm set guard_until = now() + interval '24 hours' where device = p_device;
  perform public.rc__act(p_device, 'reward', 2, U&'ferme : \00E9pouvantail');
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;

create or replace function public.rc_farm_name(p_device text, p_name text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare f public.rc_farm; m text;
begin
  perform public.rc__check(p_sig, p_device || '|farmname|' || coalesce(p_name, ''));
  if not exists (select 1 from public.rc_players where device = p_device) then raise exception 'joueur inconnu'; end if;
  m := trim(regexp_replace(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', '', 'g'), '\s+', ' ', 'g'));
  if char_length(m) < 2 or char_length(m) > 24 or public.rc__chat_clean(m) is distinct from m then raise exception 'farm_name'; end if;
  f := public.rc__farm_open(p_device);
  if f.name_day = public.rc__today() then raise exception 'farm_name_day'; end if;
  update public.rc_farm set name = m, name_day = public.rc__today() where device = p_device;
  perform public.rc__farm_tell(p_device, null, null);
  return public.rc__farm_view(p_device, p_device);
end $function$;

-- ---- boite aux lettres ----
create or replace function public.rc_farm_mail_send(p_device text, p_pid text, p_msg text, p_sig text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare v public.rc_players; o text; m text;
begin
  perform public.rc__check(p_sig, p_device || '|farmmail|' || coalesce(p_pid, '') || '|' || coalesce(p_msg, ''));
  select * into v from public.rc_players where device = p_device for update;
  select device into o from public.rc_players where pid = p_pid;
  if v.device is null or o is null or o = p_device then raise exception 'joueur inconnu'; end if;
  if exists (select 1 from public.rc_chat_bans where device = p_device and (until is null or until > now())) then raise exception 'chat interdit'; end if;
  if v.blocked then raise exception 'chat interdit'; end if;
  if v.created_at > now() - interval '24 hours' then raise exception 'farm_new'; end if;
  m := trim(regexp_replace(coalesce(p_msg, ''), '[[:cntrl:]]', ' ', 'g'));
  if m = '' then raise exception 'message vide'; end if;
  if char_length(m) > 200 then raise exception 'farm_long'; end if;
  if exists (select 1 from public.rc_farm_blocks where device = o and blocked = p_device) then raise exception 'farm_blocked'; end if;
  if (select count(*) from public.rc_farm_mail where sender = p_device and day = public.rc__today()) >= 15
     or (select count(*) from public.rc_farm_mail where sender = p_device and receiver = o and day = public.rc__today()) >= 3 then
    raise exception 'farm_limit';
  end if;
  if exists (select 1 from public.rc_farm_mail where sender = p_device and at > now() - interval '5 seconds') then raise exception 'attends un peu'; end if;
  insert into public.rc_farm_mail (sender, receiver, msg) values (p_device, o, public.rc__chat_clean(m));
  if random() < 0.02 then
    delete from public.rc_farm_mail where at < now() - interval '30 days';
    delete from public.rc_farm_acts where at < now() - interval '30 days';
  end if;
  perform public.rc__rt_safe(public.rc__rt_topic(o), 'me', jsonb_build_object('k', 'farm', 'what', 'mail', 'name', v.name));
  return public.rc__farm_view(p_device, o);
end $function$;

-- lit la boite (et marque tout comme lu)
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

-- p_act : del / report / block / unblock (sur un message recu)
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

do $$ declare r record; begin
  for r in select p.oid::regprocedure s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and (p.proname like 'rc\_\_farm\_%' or p.proname like 'rc\_farm\_%' or p.proname = 'rc__bonus_give') loop
    execute 'alter function ' || r.s || ' owner to rc_owner';
  end loop;
end $$;

-- retouches sur place (verifiees) : pastilles dans rc_notifs, alertes admin
do $$
declare r record; d text;
begin
  for r in select * from (values
    ('rc_notifs', 'text', '''farm_mail''', $a$    'lot_price', public.rc__lot_price(),$a$,
     $b$    'farm_mail', (select count(*)::int from public.rc_farm_mail m where m.receiver = p_device and m.read_at is null and not m.gone),
    'farm_ripe', (select count(*)::int from public.rc_farm_plots x where x.device = p_device and x.ready_at <= now()),
    'lot_price', public.rc__lot_price(),$b$),
    ('rc__adm_alerts', '', 'farmmail', $a$  ) x where not exists$a$,
     $b$    union all
    select jsonb_build_object('key', 'farmmail:' || m.id, 'kind', 'farmmail', 'level', 'md', 'pid', s.pid, 'from', s.name, 'to', d.name, 'msg', m.msg)
      from rc_farm_mail m join rc_players s on s.device = m.sender join rc_players d on d.device = m.receiver
     where m.reported and m.at > now() - interval '14 days'
    union all
    -- tous les vols et aides d'un compte chez un seul joueur : compte nourricier ?
    select jsonb_build_object('key', 'farmfeed:' || a.pid || ':' || b.pid || ':' || to_char(now(), 'IYYY-IW'), 'kind', 'farmfeed', 'level', 'lo',
                              'pid', a.pid, 'from', a.name, 'to', b.name, 'n', g.n)
      from (select device, min(owner) owner, count(*) n from rc_farm_acts
             where at > now() - interval '7 days' group by device having count(distinct owner) = 1 and count(*) >= 10) g
      join rc_players a on a.device = g.device join rc_players b on b.device = g.owner
  ) x where not exists$b$)) v(fn, args, done, o, n) loop
    d := replace(pg_get_functiondef(('public.' || r.fn || '(' || r.args || ')')::regprocedure), chr(13), '');
    if position(r.done in d) > 0 then continue; end if;
    if position(r.o in d) = 0 then raise exception 'ancrage introuvable : %', r.fn; end if;
    execute replace(d, r.o, r.n);
  end loop;
end $$;

notify pgrst, 'reload schema';
