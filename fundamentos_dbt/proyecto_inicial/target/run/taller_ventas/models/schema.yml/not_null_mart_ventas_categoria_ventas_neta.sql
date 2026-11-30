
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select ventas_neta
from `workspace`.`taller_dbt_analytics`.`mart_ventas_categoria`
where ventas_neta is null



  
  
      
    ) dbt_internal_test