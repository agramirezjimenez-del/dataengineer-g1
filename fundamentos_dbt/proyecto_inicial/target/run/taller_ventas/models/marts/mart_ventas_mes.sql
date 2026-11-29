
  
    
        create or replace table `workspace`.`taller_dbt_analytics`.`mart_ventas_mes`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      select
    cast(date_trunc('month', fecha) as date) as mes,
    count(distinct venta_id) as ventas_pagadas,
    sum(cantidad) as unidades,
    sum(venta_neta) as venta_neta

from `workspace`.`taller_dbt_analytics`.`fact_ventas`
where estado = 'pagada'
group by mes 
-- TODO: filtrar pagadas y agrupar por mes
  