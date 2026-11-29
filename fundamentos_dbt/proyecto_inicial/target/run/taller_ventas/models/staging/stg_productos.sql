
  
    
        create or replace table `workspace`.`taller_dbt_analytics`.`stg_productos`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      select
    cast(id_producto as integer) as producto_id,
    initcap(trim(nombre)) as producto,
    lower(trim(categoria)) as categoria
    -- TODO: producto_id entero, producto con initcap, categoria en minúsculas
from `workspace`.`taller_dbt_raw`.`productos`
  