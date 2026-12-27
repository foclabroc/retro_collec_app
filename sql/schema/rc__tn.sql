CREATE OR REPLACE FUNCTION public.rc__tn(p_dev text)
 RETURNS TABLE(kind text, n integer, got integer, t integer[], ord integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  -- progression de chaque trophee : paquets, cartes et consoles lus en direct, le reste compte
  select k.kind,
         case k.kind when 'packs' then p.packs
                     when 'cards' then p.cards
                     when 'consoles' then (select count(distinct m.sys)::int from public.rc_milestones m
                                            where m.device = p_dev and m.step in (99, 100) and m.sys not like 'sg\_%')
                     when 'sagas' then (select count(*)::int from public.rc_milestones m
                                         where m.device = p_dev and m.step = 100 and m.sys like 'sg\_%')
                     when 'days' then p.days
                     when 'react' then (select count(*)::int from public.rc_feed_react r where r.device = p_dev)
                     when 'sagacards' then (select count(*)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                             where o.device = p_dev and o.qty > 0 and cc.saga is not null and cc.saga not in ('pk', 'da', 'db', 'wc', 'op'))
                     when 'pokemon' then (select count(*)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                           where o.device = p_dev and o.qty > 0 and cc.saga = 'pk')
                     when 'cartoon' then (select count(distinct o.card)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                           where o.device = p_dev and o.qty > 0 and cc.saga = 'da')
                     when 'dragonball' then (select count(distinct o.card)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                              where o.device = p_dev and o.qty > 0 and cc.saga = 'db')
                     when 'football' then (select count(distinct o.card)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                            where o.device = p_dev and o.qty > 0 and cc.saga = 'wc')
                     when 'onepiece' then (select count(distinct o.card)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                            where o.device = p_dev and o.qty > 0 and cc.saga = 'op')
                     when 'dbholo' then (select count(distinct o.card)::int from public.rc_owned o join public.rc_cards cc on cc.id = o.card
                                          where o.device = p_dev and o.qty > 0 and cc.saga = 'db' and cc.rarity >= 4)
                     when 'podium' then (select count(*)::int from public.rc_rj_wins w where w.device = p_dev)
                                      + (select count(*)::int from public.rc_rn_wins w where w.device = p_dev) + (select count(*)::int from public.rc_pl_wins w where w.device = p_dev)
                     when 'platine' then (select count(*)::int from public.rc_milestones m
                                           where m.device = p_dev and m.step = 200)
                     when 'score' then p.score
                     when 'boosters' then (select count(*)::int from public.rc_pack_log l
                                            where l.device = p_dev and l.kind in ('pokemon', 'cartoon', 'dragonball', 'football', 'onepiece'))
                     else coalesce(c.n, 0) end,
         coalesce(g.tier, 0), array[k.t1, k.t2, k.t3], k.ord
    from public.rc__tpool() k
    join public.rc_players p on p.device = p_dev
    left join public.rc_trophy_n c on c.device = p_dev and c.kind = k.kind
    left join public.rc_trophy_got g on g.device = p_dev and g.kind = k.kind $function$

