select mes, categoria, count(1) as filas
from `workspace`.`taller_dbt_analytics`.`mart_ventas_categoria`
group by 1,2
having count(1) > 1