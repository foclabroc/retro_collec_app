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
