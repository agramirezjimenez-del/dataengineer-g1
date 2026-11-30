select mes, categoria, count(1) as filas
from {{ ref('mart_ventas_categoria') }}
group by 1,2
having count(1) > 1