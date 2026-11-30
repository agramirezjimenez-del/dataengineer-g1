
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  select mes, categoria, count(1) as filas
from `workspace`.`taller_dbt_analytics`.`mart_ventas_categoria`
group by 1,2
having count(1) > 1
  
  
      
    ) dbt_internal_test