
  
    
        create or replace table `workspace`.`taller_dbt_analytics`.`mart_ventas_categoria`
      
      
    using delta
  
      
      
      
      
      
      
      
      
      as
      select 
    cast(date_trunc('month', fecha) as date) as mes,
    dp.categoria,
    sum(fv.venta_neta) as venta_neta

from `workspace`.`taller_dbt_analytics`.`fact_ventas` as fv
inner join `workspace`.`taller_dbt_analytics`.`dim_producto` as dp
on fv.producto_id = dp.producto_id 
where fv.estado = 'pagada'
group by mes, categoria
  