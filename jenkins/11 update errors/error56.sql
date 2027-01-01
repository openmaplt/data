create or replace function error56() returns void
as '
declare
  c record;
begin
  raise notice ''Starting calculation of error 56'';
  delete from errors where source = ''lt'' and error_type = 1056;
  for c in (with parts as (
              -- each building:part is assigned to the smallest building containing it
              select parent.osm_id building_id
                    ,st_makevalid(p.way) way
                from planet_osm_polygon p
                     cross join lateral (
                       select o.osm_id
                         from planet_osm_polygon o
                        where o.way && p.way
                          and o.building is not null
                          and o.building != ''no''
                          and o.osm_id != p.osm_id
                          and st_contains(o.way, st_pointonsurface(p.way))
                        order by o.way_area
                        limit 1
                     ) parent
               where p."building:part" is not null
                 and p."building:part" != ''no''
            ), grouped as (
              select building_id
                    ,st_union(way) parts_way
                from parts
               group by building_id
            ), measured as (
              select b.osm_id
                    ,b.osm_timestamp
                    ,st_area(b.way) area
                    ,st_area(st_intersection(st_makevalid(b.way), g.parts_way)) covered
                    ,st_transform(st_pointonsurface(b.way), 4326) pt
                from grouped g
                     join planet_osm_polygon b on b.osm_id = g.building_id
            ), problems as (
              -- areas are calculated in web mercator, so convert them to real square metres
              select osm_id
                    ,osm_timestamp
                    ,pt
                    ,100 * covered / area covered_pct
                    ,(area - covered) * cos(radians(st_y(pt))) ^ 2 uncovered_m2
                from measured
               where area > 0
            )
            select osm_id osm_id
                  ,osm_timestamp
                  ,''building:part dengia tik '' || round(covered_pct::numeric, 1) || ''% pastato, neuždengta '' || round(uncovered_m2::numeric) || '' m²'' descr
                  ,case when osm_id < 0 then ''relation'' else ''way'' end object_type
                  ,st_x(pt) * 1000000 as lon
                  ,st_y(pt) * 1000000 as lat
              from problems
             where covered_pct < 90 -- more than 10% of the building has no part
               and uncovered_m2 > 20 -- ignore slivers along edges
             order by uncovered_m2 desc
             limit 10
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
      1056, -- error_type
      ''bad building parts'', -- error_name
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
