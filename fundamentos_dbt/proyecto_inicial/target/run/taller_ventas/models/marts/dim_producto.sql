
  
    
        create or replace table `workspace`.`taller_dbt_analytics`.`dim_producto`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      select 
    cliente_id,
    nombre,
    dni,
    ciudad
from `workspace`.`taller_dbt_analytics`.`stg_clientes`
  