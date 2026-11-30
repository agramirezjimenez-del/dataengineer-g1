select 
    cast(date_trunc('month', fecha) as date) as mes,
    dp.categoria,
    sum(fv.venta_neta) as venta_neta

from {{ ref('fact_ventas') }} as fv
inner join {{ ref('dim_producto') }} as dp
on fv.producto_id = dp.producto_id 
where fv.estado = 'pagada'
group by mes, categoria
