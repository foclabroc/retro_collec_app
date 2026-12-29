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
