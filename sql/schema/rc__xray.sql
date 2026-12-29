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
