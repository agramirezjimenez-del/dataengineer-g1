
  
    
        create or replace table `workspace`.`taller_dbt_analytics`.`stg_clientes`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      select
    cast(id_cliente as integer) as cliente_id,
    initcap(trim(nombre)) as nombre,
    trim(dni) as dni,
    initcap(trim(ciudad)) as ciudad
    -- TODO: normalizar nombre, conservar DNI textual, normalizar ciudad
from `workspace`.`taller_dbt_raw`.`clientes`
  