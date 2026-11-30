
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select categoria
from `workspace`.`taller_dbt_analytics`.`mart_ventas_categoria`
where categoria is null



  
  
      
    ) dbt_internal_test