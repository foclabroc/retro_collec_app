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
