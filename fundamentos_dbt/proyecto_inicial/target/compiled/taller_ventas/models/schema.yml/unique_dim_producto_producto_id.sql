
    
    

select
    producto_id as unique_field,
    count(*) as n_records

from `workspace`.`taller_dbt_analytics`.`dim_producto`
where producto_id is not null
group by producto_id
having count(*) > 1


