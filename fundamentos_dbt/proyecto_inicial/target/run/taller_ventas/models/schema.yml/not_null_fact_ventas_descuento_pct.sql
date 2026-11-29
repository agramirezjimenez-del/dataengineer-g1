
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select descuento_pct
from `workspace`.`taller_dbt_analytics`.`fact_ventas`
where descuento_pct is null



  
  
      
    ) dbt_internal_test