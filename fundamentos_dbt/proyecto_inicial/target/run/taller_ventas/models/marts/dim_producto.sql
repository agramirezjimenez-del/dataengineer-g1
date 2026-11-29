
  
    
        create or replace table `workspace`.`taller_dbt_analytics`.`dim_producto`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      select 
    producto_id,
    producto,
    categoria
from `workspace`.`taller_dbt_analytics`.`stg_productos`
  