-- 31/12/2026 : une cartouche ne peut plus etre inseree si un evenement du meme type, aussi fort ou plus fort, est en cours
-- (elle ne servirait a rien : pas de cumul). La cartouche reste en reserve. 100 % ASCII, relancable.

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
alter function public.rc__bonus_useless(text) owner to rc_owner;

do $$
declare o oid; d text; nd text; n int;
  a text := 'raise exception ''bonus en cours''; end if;';
  b text := 'raise exception ''bonus en cours''; end if;
  if public.rc__bonus_useless(p_k) then raise exception ''%'', U&''Un \00E9v\00E9nement du m\00EAme type est d\00E9j\00E0 en cours : garde ta cartouche pour apr\00E8s''; end if;';
begin
  select count(*), max(p.oid) into n, o from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'rc_bonus_start';
  if n <> 1 then raise exception 'rc_bonus_start : % fonction(s)', n; end if;
  d := replace(pg_get_functiondef(o), chr(13), '');
  if position('rc__bonus_useless' in d) = 0 then
    nd := replace(d, a, replace(b, chr(13), ''));
    if nd = d then raise exception 'texte introuvable'; end if;
    execute nd;
  end if;
end $$;

notify pgrst, 'reload schema';
