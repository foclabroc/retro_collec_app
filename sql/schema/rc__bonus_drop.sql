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
