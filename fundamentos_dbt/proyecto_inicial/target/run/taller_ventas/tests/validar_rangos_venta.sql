
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  select * 
from `workspace`.`taller_dbt_analytics`.`fact_ventas`
where cantidad <= 0
    or precio_unitario < 0
    or descuento_pct not between 0 and 100
  
  
      
    ) dbt_internal_test