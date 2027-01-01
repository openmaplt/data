create or replace function error55() returns void
as '
declare
  c record;
begin
  raise notice ''Starting calculation of error 55'';
  delete from errors where source = ''lt'' and error_type = 1055;
  for c in (select osm_id osm_id
                  ,osm_timestamp
                  ,''building_passage yra žemės lygyje: pašalinti layer arba pakeisti tunnel=yes'' descr
                  ,case when osm_id < 0 then ''relation'' else ''way'' end object_type
                  ,st_x(st_transform(st_lineinterpolatepoint(way, 0.5), 4326)) * 1000000 as lon
                  ,st_y(st_transform(st_lineinterpolatepoint(way, 0.5), 4326)) * 1000000 as lat
              from planet_osm_line
             where tunnel = ''building_passage''
               and highway is not null
               and layer is not null
            ) loop
    insert into errors (
      source,
      schema,
      error_id,
      error_type,
      error_name,
      object_type,
      object_id,
      description,
      first_occurrence,
      last_checked,
      lat,
      lon,
      object_timestamp
    ) values (
      ''lt'', -- source
      null, -- schema
      nextval(''error_seq''), -- error_id
      1055, -- error_type
      ''bad tunnel'', -- error_name
      c.object_type, -- object_type
      c.osm_id, -- object_id
      c.descr, -- description
      c.osm_timestamp,
      now(),
      c.lat,
      c.lon,
      c.osm_timestamp
    );
  end loop;
end' language plpgsql;
