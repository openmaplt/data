-- Parenkama viena savivaldybė, kurią šiandien jau reikia tikrinti.
-- Lyginamos datos, o ne laikai: naktinis paleidimas kasdien prasideda vis kitu laiku.
-- last_attempt riboja iki vieno automatinio bandymo per dieną, o nepavykusi savivaldybė
-- atsiduria eilės gale ir netrukdo tikrinti kitų.
select sav_kod
  from address.savivaldybes
 where (last_check is null or last_check::date + coalesce(next_delay, 1) <= current_date)
   and (last_attempt is null or last_attempt::date < current_date)
 order by last_attempt nulls first, last_check nulls first, id
 limit 1;
