create or replace function public.rc_farm_board()
 returns table(pid text, farm jsonb)
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select p.pid, public.rc__farm_json(p.device)
    from public.rc_farm f join public.rc_players p on p.device = f.device
   where greatest(p.seen_at, p.last_login::timestamptz) > now() - interval '7 days' limit 300 $function$;
