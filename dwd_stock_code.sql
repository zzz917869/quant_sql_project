select * from stock_big_data;


SELECT industry, COUNT(*) AS 股票数量, ROUND(AVG(pct_chg), 2) AS 平均涨幅
FROM stock_big_data
GROUP BY industry
ORDER BY 平均涨幅 DESC;

# 查出来每个行业龙头 
with a as (select
				stock_code,
                industry,
                pct_chg,
                rank()over(partition by industry order by pct_chg desc) as rnk
		  from stock_big_data)
select * from a
where rnk = 1
order by rnk;



select * from(
select stock_code,
       industry,
       pct_chg,
       rank()over(partition by industry order by pct_chg) as rnk
from stock_big_data) as t
where rnk = 1;       



    