-- 26/12/2026 : 10 nouvelles sagas (Batman, Assassin's Creed, Bomberman, Spider-Man, Metal Gear, Tekken, GTA, Asterix, Tomb Raider, Need for Speed)
-- 10 cartes holo chacune, copies des cartes d'origine (rarete 3, album sg_<saga>). Relancable. 100 % ASCII.

insert into public.rc_cards (id, sys, num, rarity, title, saga, base)
select 'sg_' || x.saga || '_' || lpad(x.n::text, 2, '0'), 'sg_' || x.saga, x.n::int, 3, b.title, x.saga, b.id
  from (select v.saga, u.base, u.n from (values
    ('batman', 'amstradcpc_009 nes_006 lynx_003 gb_012 snes_091 gamegear_104 gamecube_003 xbox360_097 ps3_013 windows_024'),
    ('assassin', 'xbox360_006 xbox360_008 psp_003 xbox360_007 xbox360_010 ps3_008 ps3_009 windows_017 windows_016 windows_018'),
    ('bomberman', 'gb_122 nes_126 snes_067 megadrive_046 saturn_030 neogeo_042 n64_007 psx_111 gba_009 gamecube_007'),
    ('spiderman', 'mastersystem_081 gamegear_135 snes_059 megadrive_081 gbc_074 gamecube_084 psp_077 wii_079 windows_122 windows_123'),
    ('metalgear', 'nes_058 psx_053 gbc_050 xbox_024 psp_048 ps3_097 psp_049 ps3_098 ps3_096 windows_127'),
    ('tekken', 'psx_080 psx_081 ps2_046 ps2_044 ps2_045 psp_090 ps3_137 3ds_059 ps3_138 windows_176'),
    ('gta', 'msdos_041 gbc_026 ps2_024 ps2_023 gba_040 ps2_022 psp_027 psp_028 xbox360_076 windows_090'),
    ('asterix', 'atari2600_005 mastersystem_007 nes_112 mastersystem_008 gamegear_003 gb_108 gamecube_101 ps2_003 ps2_053 switch_008'),
    ('tombraider', 'saturn_042 psx_088 psx_089 gbc_090 gbc_091 gamecube_034 psp_093 windows_191 windows_160 windows_163'),
    ('nfs', 'msdos_060 psx_057 psx_056 gamecube_059 ps2_071 ps2_032 ps2_031 gamecube_057 ps3_104 windows_137')
  ) as v(saga, l) cross join lateral unnest(string_to_array(v.l, ' ')) with ordinality as u(base, n)) x
  join public.rc_cards b on b.id = x.base
on conflict (id) do update set title = excluded.title, base = excluded.base, num = excluded.num;

do $d$ declare s text := pg_get_functiondef('public.rc__tpool()'::regprocedure); k int; begin
  select count(*) into k from public.rc_cards where saga in ('batman', 'assassin', 'bomberman', 'spiderman', 'metalgear', 'tekken', 'gta', 'asterix', 'tombraider', 'nfs');
  if k <> 100 then raise exception 'cartes de saga : % au lieu de 100', k; end if;
  -- trophee Sagas : or = les 29 sagas (au lieu de 19)
  if position('(''sagas'', 1, 5, 29, 13)' in s) = 0 then
    if position('(''sagas'', 1, 5, 19, 13)' in s) = 0 then raise exception 'ancre rc__tpool absente'; end if;
    execute replace(s, '(''sagas'', 1, 5, 19, 13)', '(''sagas'', 1, 5, 29, 13)');
  end if;
end $d$;

notify pgrst, 'reload schema';

-- controle : 10 par saga, puis 29
select saga, count(*) from public.rc_cards where sys like 'sg\_%' group by saga order by saga;
select t3 from public.rc__tpool() where kind = 'sagas';
