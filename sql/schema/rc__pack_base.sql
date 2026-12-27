create or replace function public.rc__pack_base(k text)
 returns integer
 language sql
 stable
as $function$
  select case k when 'free' then 0 when 'mixte' then public.rc__cfg('mixte', 100)::int when 'console' then public.rc__cfg('console', 150)::int
                when 'premium' then public.rc__cfg('premium', 400)::int
                when 'mystery' then public.rc__cfg('mystery', 120)::int when 'dragonball' then 400 when 'football' then 400 when 'onepiece' then 400
                when 'gift' then 0 when 'lot' then 0 end $function$;
