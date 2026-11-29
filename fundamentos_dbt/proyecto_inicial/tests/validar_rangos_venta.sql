select * 
from {{ ref('fact_ventas') }}
where cantidad <= 0
    or precio_unitario < 0
    or descuento_pct not between 0 and 100