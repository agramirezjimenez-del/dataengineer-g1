
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select producto_id
from `workspace`.`taller_dbt_analytics`.`dim_producto`
where producto_id is null



  
  
      
    ) dbt_internal_test