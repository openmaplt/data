begin;

truncate table address.status;
insert into address.status values (:sav_kodas);

-- Jei adresas neturi gatvės, jam priskiriamas gatvės kodas 0
delete from address.gatves where gat_kodas = 0;
insert into address.gatves (gat_kodas, vardas_k) values (0, null);

drop view if exists address.address_source;
create view address.address_source as
  select objectid AS id
        ,gy.vardas AS city
        ,ga.vardas_k || ' ' || ga.tipo_santrumpa AS street
        ,f.nr AS housenumber
        ,f.korpuso_nr AS unit
        ,geom
    from address.addresses a
        ,address.addresses_full f
        ,address.gyvenvietes gy
        ,address.gatves ga
   where a.aob_kodas = f.aob_kodas
     and gy.gyv_kodas = a.gyv_kodas
     and (ga.gyv_kodas = a.gyv_kodas or ga.gat_kodas = 0)
     and ga.gat_kodas = a.gat_kodas
;

-- Apsauga nuo tuščių ar dalinai užkrautų duomenų (csv arba geojson): įprastai skiriasi tik keliasdešimt adresų
do $$
declare
  l_full bigint;
  l_geom bigint;
  l_source bigint;
begin
  select count(1) into l_full from address.addresses_full;
  select count(1) into l_geom from address.addresses;
  select count(1) into l_source from address.address_source;
  raise notice 'Adresų sąraše: %, su koordinatėmis: %, paruošta tikrinimui: %', l_full, l_geom, l_source;
  if l_source = 0 or l_source < greatest(l_full, l_geom) * 0.9 then
    raise exception 'Užkrauti ne visi adresai: paruošta % iš %', l_source, greatest(l_full, l_geom);
  end if;
end$$;

commit;

--create index addresses_full_idx on address.addresses_full (aob_kodas);
--create index addresses_gyvenvietes_idx on address.gyvenvietes (gyv_kodas);
--create index addresses_gatves_idx on address.gatves(gyv_kodas, gat_kodas);
