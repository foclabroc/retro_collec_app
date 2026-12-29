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
