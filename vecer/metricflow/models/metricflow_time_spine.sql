-- Kalendář po dnech, MetricFlow ho vyžaduje.
select cast(range as date) as date_day
from range(date '2015-01-01', date '2028-01-01', interval 1 day)
