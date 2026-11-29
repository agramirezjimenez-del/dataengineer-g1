
    
    

select
    linea_id as unique_field,
    count(*) as n_records

from `workspace`.`taller_dbt_analytics`.`fact_ventas`
where linea_id is not null
group by linea_id
having count(*) > 1


