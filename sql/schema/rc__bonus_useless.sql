create or replace function public.rc__bonus_useless(p_k text)
 returns boolean
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select coalesce(case p_k
    when 'pix'   then public.rc__effect('pixels_x2') >= 2   when 'pix3'  then public.rc__effect('pixels_x2') >= 3
    when 'luck'  then public.rc__effect('rare_x') >= 2      when 'luck3' then public.rc__effect('rare_x') >= 3
    when 'duel'  then public.rc__effect('duel_x') >= 2      when 'duel3' then public.rc__effect('duel_x') >= 3
    when 'rec'   then public.rc__effect('recycle_x') >= 2   when 'rec3'  then public.rc__effect('recycle_x') >= 3
    when 'holo'  then public.rc__effect('holo_x') >= 3
    when 'free'  then public.rc__effect('free_fast') <= 3
    when 'half'  then least(public.rc__promo('mixte'), public.rc__promo('console'), public.rc__promo('premium')) >= 50
    when 'half3' then least(public.rc__promo('mixte'), public.rc__promo('console'), public.rc__promo('premium')) >= 75
  end, false) $function$;
