#1. 建个专用的量化库
CREATE DATABASE IF NOT EXISTS quant_db;
USE quant_db;

#2. 建股票基础信息表（行业表）
DROP TABLE IF EXISTS stock_info; # 用删除 谨慎 

CREATE TABLE stock_info (
    stock_code VARCHAR(10) PRIMARY KEY,
    stock_name VARCHAR(20),
    industry VARCHAR(20)
);

INSERT INTO stock_info VALUES 
('600519', '贵州茅台', '白酒'),
('000858', '五粮液', '白酒'),
('300750', '宁德时代', '新能源'),
('002594', '比亚迪', '新能源'),
('601318', '中国平安', '保险');

#3. 建日线行情表
DROP TABLE IF EXISTS stock_daily;

CREATE TABLE stock_daily (
    stock_code VARCHAR(10),
    trade_date DATE,
    close_price DECIMAL(10,2),
    pct_chg DECIMAL(5,2),  -- 涨跌幅，比如 2.50 代表涨2.5%
    volume BIGINT
);

-- 插入模拟行情数据
USE quant_db;

-- 1. 清空旧数据
TRUNCATE TABLE stock_daily;

-- 2. 插入 5 天数据
INSERT INTO stock_daily (stock_code, trade_date, close_price, pct_chg, volume) VALUES
-- 1月1日
('600519', '2023-01-01', 1700.00, 1.20, 30000), ('000858', '2023-01-01', 180.00, 0.50, 40000), ('300750', '2023-01-01', 400.00, 0.50, 150000), ('002594', '2023-01-01', 250.00, -0.20, 60000), ('601318', '2023-01-01', 45.00, 0.10, 40000),
-- 1月2日
('600519', '2023-01-02', 1720.00, 1.17, 35000), ('000858', '2023-01-02', 182.00, 1.11, 42000), ('300750', '2023-01-02', 410.00, 2.50, 200000), ('002594', '2023-01-02', 252.00, 0.80, 62000), ('601318', '2023-01-02', 45.10, 0.22, 41000),
-- 1月3日
('600519', '2023-01-03', 1750.00, 1.74, 40000), ('000858', '2023-01-03', 180.00, -1.09, 50000), ('300750', '2023-01-03', 405.00, -1.22, 180000), ('002594', '2023-01-03', 250.00, -0.79, 60000), ('601318', '2023-01-03', 45.00, null, 40000),
-- 1月4日
('600519', '2023-01-04', 1780.00, 1.71, 45000), ('000858', '2023-01-04', 178.00, -1.11, 48000), ('300750', '2023-01-04', 420.00, 3.70, 250000), ('002594', '2023-01-04', 248.00, -0.80, 55000), ('601318', '2023-01-04', 45.50, 1.11, 42000),
-- 1月5日
('600519', '2023-01-05', 1760.00, -1.12, 38000), ('000858', '2023-01-05', 179.00, 0.56, 52000), ('300750', '2023-01-05', 425.00, 1.19, 220000), ('002594', '2023-01-05', 255.00, 2.82, 75000), ('601318', '2023-01-05', 46.00, 1.09, 45000);



truncate table stock_daily;
select * from stock_daily;
truncate table stock_daily;
select * from stock_info;


# 1,找出全市一月5日涨幅排名前三名的股票 
select *
from stock_daily as d
left join 
stock_info as i on d.stock_code = i.stock_code;


select i.stock_name,
d.stock_code,
d.pct_chg
from stock_daily as d
left join 
stock_info as i on d.stock_code = i.stock_code
where d.trade_date = '2023-01-05'
order by d.pct_chg desc
limit 3;

# 找出缺失数据的股票 
select i.stock_name,
d.stock_code,
d.trade_date,
d.pct_chg
from stock_daily as d 
left join 
stock_info as i on d.stock_code = i.stock_code
where pct_chg is null;

# 算茅台的（600519）的五日移动平均线（MA5）
select  
	stock_code,
	trade_date,
	close_price,
	avg(close_price)
over(partition by stock_code 
order by trade_date 
rows between 4 preceding and current row ) as MA5
from stock_daily
where stock_code = 600519;

# 查询连续三天上涨的股票信息 
select * from
(select 
stock_code,
trade_date,
pct_chg,
lag(pct_chg,1)over(partition by stock_code order by trade_date) as 昨天涨,  # lag 是将数据挪 向下一行 这里是获取昨天 
lag(pct_chg,2)over(partition by stock_code order by trade_date) as 前天涨
from stock_daily) as t
where pct_chg > 0 and 昨天涨 > 0 and 前天涨>0;
      
# 第二种写法 
with t as     # 给临时查询结果起个名字 
(select stock_code, trade_date,pct_chg,
	lag(pct_chg,1)over(partition by stock_code order by trade_date) as 昨天涨,  # lag 是将数据挪 向下一行 这里是获取昨天 
    lag(pct_chg,2)over(partition by stock_code order by trade_date) as 前天涨	
    from stock_daily
)
select * from t
where pct_chg > 0 and 昨天涨 > 0 and 前天涨>0;
      
# -----------------------------------------------------------------------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS quant_advanced;
USE quant_advanced;

-- 1. 建行业分类表
DROP TABLE IF EXISTS stock_info;
CREATE TABLE stock_info (
    stock_code VARCHAR(10) PRIMARY KEY,
    stock_name VARCHAR(20),
    industry VARCHAR(20)
);
INSERT INTO stock_info VALUES 
('002508', '老板电器', '家用电器'),
('002230', '科大讯飞', '人工智能'),
('601012', '隆基绿能', '新能源'),
('600887', '伊利股份', '食品饮料'),
('000333', '美的集团', '家用电器');

-- 2. 建日线行情表（包含7个交易日）
DROP TABLE IF EXISTS daily_price;
CREATE TABLE daily_price (
    stock_code VARCHAR(10),
    trade_date DATE,
    close_price DECIMAL(10,2),
    pct_chg DECIMAL(5,2), 
    volume BIGINT 
);

-- 3. 灌入模拟真实盘面数据（注意看：科大讯飞1月4号停牌了，隆基绿能暴涨）
INSERT INTO daily_price (stock_code, trade_date, close_price, pct_chg, volume) VALUES
-- 1月1日
('002508', '2023-01-01', 25.50, 1.20, 15000), ('002230', '2023-01-01', 45.00, 0.50, 35000), ('601012', '2023-01-01', 60.00, -0.10, 80000), ('600887', '2023-01-01', 30.50, 0.20, 25000), ('000333', '2023-01-01', 55.00, 1.00, 20000),
-- 1月2日
('002508', '2023-01-02', 26.10, 2.35, 18000), ('002230', '2023-01-02', 46.20, 2.66, 40000), ('601012', '2023-01-02', 61.00, 1.66, 85000), ('600887', '2023-01-02', 30.20, -0.98, 24000), ('000333', '2023-01-02', 56.00, 1.81, 22000),
-- 1月3日
('002508', '2023-01-03', 25.80, -1.15, 16000), ('002230', '2023-01-03', 45.50, -1.51, 38000), ('601012', '2023-01-03', 62.50, 2.45, 90000), ('600887', '2023-01-03', 31.00, 2.64, 26000), ('000333', '2023-01-03', 55.50, -0.89, 21000),
-- 1月4日（科大讯飞停牌！）
('002508', '2023-01-04', 26.50, 2.71, 17000), ('002230', '2023-01-04', NULL, NULL, NULL), ('601012', '2023-01-04', 64.00, 2.40, 95000), ('600887', '2023-01-04', 31.50, 1.61, 27000), ('000333', '2023-01-04', 56.50, 1.80, 23000),
-- 1月5日
('002508', '2023-01-05', 26.00, -1.88, 15500), ('002230', '2023-01-05', 47.00, 3.29, 45000), ('601012', '2023-01-05', 63.00, -1.56, 88000), ('600887', '2023-01-05', 31.20, -0.95, 26500), ('000333', '2023-01-05', 56.00, -0.88, 22500),
-- 1月6日
('002508', '2023-01-06', 27.00, 3.84, 19000), ('002230', '2023-01-06', 48.00, 2.12, 47000), ('601012', '2023-01-06', 65.00, 3.17, 100000), ('600887', '2023-01-06', 32.00, 2.56, 28000), ('000333', '2023-01-06', 57.00, 1.78, 24000),
-- 1月7日
('002508', '2023-01-07', 26.80, -0.74, 16000), ('002230', '2023-01-07', 47.50, -1.04, 45000), ('601012', '2023-01-07', 66.00, 1.53, 105000), ('600887', '2023-01-07', 31.80, -0.62, 26000), ('000333', '2023-01-07', 56.50, -0.87, 22000);



# 找出断层数据 
select 
    i.stock_name AS '股票名称',
    d.trade_date AS '停牌日期',
    d.close_price AS '收盘价'
from daily_price d
left join stock_info i on d.stock_code = i.stock_code
where d.close_price is null;


# 找出每个行业的龙头  pct   (由于股票太少 所以可能没有那么显眼)
select * from(
select i.stock_name ,
	   i.industry,
       d.pct_chg,
       rank()over(partition by i.industry order by d.pct_chg desc) as rnk
from stock_info as i
left join daily_price as d on i.stock_code = d.stock_code
where d.trade_date = '2023-01-06') as t
where rnk = 1;


# 找出 两连阳 （时间顺序）
select * from
(select i.stock_code,
        i.stock_name,
	    d.trade_date as '触发日期',
        d.pct_chg as 今天涨,
                                                    # lag 是将数据挪 向下一行 这里是获取昨天 
lag(pct_chg,1)over(partition by stock_code order by trade_date) as 昨天涨 
from stock_info as i 
left join  daily_price as d on i.stock_code = d.stock_code) as t
where 今天涨 > 0 and 昨天涨>0;

#  请算出2023年1.1到1.7的  新能源行业的总收益率 industry = '新能源'



WITH StockReturns AS (
    -- 第一步：算出每一只股票在这7天内的区间收益率
    SELECT 
        i.stock_code,
        i.stock_name,
        i.industry,
        -- 拿最后一天(1月7日)的价格，除以第一天(1月1日)的价格
        (MAX(CASE WHEN d.trade_date = '2023-01-07' THEN d.close_price END) / 
         MAX(CASE WHEN d.trade_date = '2023-01-01' THEN d.close_price END) - 1) AS stock_return
    FROM stock_info i
    JOIN daily_price d ON i.stock_code = d.stock_code
    WHERE d.trade_date IN ('2023-01-01', '2023-01-07') -- 只查首尾两天的数据
    GROUP BY i.stock_code, i.stock_name, i.industry
)
-- 第二步：按行业分组，算出该行业所有股票收益率的“等权平均值”
SELECT 
    industry AS '行业名称',
    COUNT(*) AS '统计股票数',
    ROUND(AVG(stock_return) * 100, 2) AS '区间等权收益率(%)'
FROM StockReturns
WHERE industry = '新能源'  -- 如果你把这句话删掉，就能算出所有行业的排名
GROUP BY industry;





SELECT 
    i.industry AS '行业',
    -- 拿到窗口里的第一行（第一天）
    FIRST_VALUE(d.close_price) OVER (PARTITION BY i.industry ORDER BY d.trade_date) AS '起始价',
    -- 拿到窗口里的最后一行（第七天）
    LAST_VALUE(d.close_price) OVER (
        PARTITION BY i.industry ORDER BY d.trade_date 
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS '期末价',
    -- 算收益率，保留两位小数，化成百分比
    ROUND(
        (
            LAST_VALUE(d.close_price) OVER (PARTITION BY i.industry ORDER BY d.trade_date ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) 
            / 
            FIRST_VALUE(d.close_price) OVER (PARTITION BY i.industry ORDER BY d.trade_date) 
            - 1
        ) * 100, 2
    ) AS '总收益率(%)'
FROM stock_info i
LEFT JOIN daily_price d ON i.stock_code = d.stock_code
WHERE i.industry = '新能源'
LIMIT 1; -- 因为上面每一行算出来的结果都一样，我们只要看第一行结果就行



SELECT 
    ROUND(
        -- 分母：1月7日的价格
        (SELECT close_price FROM daily_price d JOIN stock_info i ON d.stock_code = i.stock_code WHERE i.industry = '新能源' AND trade_date = '2023-01-07' LIMIT 1)
        /
        -- 分子：1月1日的价格
        (SELECT close_price FROM daily_price d JOIN stock_info i ON d.stock_code = i.stock_code WHERE i.industry = '新能源' AND trade_date = '2023-01-01' LIMIT 1)
        * 100 - 100
    , 2) AS '新能源总收益率(%)';
    
    
    
    
USE quant_advanced;

-- 1. 更新股票基础信息表（加入市盈率PE、市净率PB、是否ST）
DROP TABLE IF EXISTS stock_info_new;
CREATE TABLE stock_info_new (
    stock_code VARCHAR(10) PRIMARY KEY,
    stock_name VARCHAR(20),
    industry VARCHAR(20),
    pe_ratio DECIMAL(10,2),   -- 市盈率
    pb_ratio DECIMAL(10,2),   -- 市净率
    is_st VARCHAR(5)          -- '是'或'否'
);

INSERT INTO stock_info_new VALUES 
('600519', '贵州茅台', '白酒', 35.0, 12.5, '否'),
('000858', '五粮液', '白酒', 22.0, 5.8, '否'),
('000568', '泸州老窖', '白酒', 28.5, 8.1, '否'),
('300750', '宁德时代', '新能源', 45.2, 6.5, '否'),
('601012', '隆基绿能', '新能源', 15.8, 2.1, '否'),
('002594', '比亚迪', '新能源', 60.5, 4.8, '否'),
('601318', '中国平安', '保险', 8.5, 0.9, '否'),
('601601', '中国太保', '保险', 7.2, 0.8, '否'),
('600036', '招商银行', '银行', 6.5, 0.85, '否'),
('601398', '工商银行', '银行', 5.1, 0.65, '否'),
('000333', '美的集团', '家电', 14.2, 3.2, '否'),
('002508', '老板电器', '家电', 12.8, 2.8, '否'),
('002230', '科大讯飞', '人工智能', 120.5, 8.5, '否'),
('600887', '伊利股份', '食品饮料', 18.5, 3.5, '否'),
('600276', '恒瑞医药', '医药', 55.2, 7.2, '否'),
('300760', '迈瑞医疗', '医药', 38.5, 9.1, '否'),
('000001', '平安银行', '银行', 5.8, 0.6, '否'),
('000004', 'ST国华', '计算机', -5.0, 3.5, '是'), -- 故意造一个亏损的ST股
('000587', 'ST金洲', '商贸零售', -12.0, 1.2, '是'), -- 再造一个
('688981', '中芯国际', '半导体', 80.0, 4.2, '否');

select * from stock_info_new;
-- 2. 行情表（我们给这20只股票随便造一天的行情，日期：2023-02-01）
DROP TABLE IF EXISTS daily_price_new;
CREATE TABLE daily_price_new (
    stock_code VARCHAR(10),
    trade_date DATE,
    close_price DECIMAL(10,2),
    high_price DECIMAL(10,2),
    low_price DECIMAL(10,2),
    pct_chg DECIMAL(5,2),
    amount BIGINT
);

-- 插入模拟行情（我用随机逻辑给你造了20条）
INSERT INTO daily_price_new VALUES 
('600519', '2023-02-01', 1800.00, 1820.00, 1780.00, 1.20, 5000000),
('000858', '2023-02-01', 200.00, 205.00, 198.00, -0.50, 3500000),
('000568', '2023-02-01', 230.00, 235.00, 228.00, 2.10, 2100000),
('300750', '2023-02-01', 450.00, 460.00, 440.00, 3.50, 8000000),
('601012', '2023-02-01', 45.00, 46.50, 44.00, -2.10, 6500000),
('002594', '2023-02-01', 300.00, 305.00, 295.00, 0.80, 4200000),
('601318', '2023-02-01', 50.00, 51.00, 49.50, 1.10, 3000000),
('601601', '2023-02-01', 25.00, 25.50, 24.80, 0.30, 1500000),
('600036', '2023-02-01', 38.00, 39.00, 37.50, -1.20, 2800000),
('601398', '2023-02-01', 4.50, 4.55, 4.45, 0.00, 5000000),
('000333', '2023-02-01', 60.00, 62.00, 59.00, 4.20, 3100000),
('002508', '2023-02-01', 28.00, 29.50, 27.50, 5.10, 1200000),
('002230', '2023-02-01', 55.00, 56.00, 53.00, -3.50, 4100000),
('600887', '2023-02-01', 32.00, 32.50, 31.50, 0.50, 1900000),
('600276', '2023-02-01', 45.00, 46.00, 44.00, -1.50, 2200000),
('300760', '2023-02-01', 320.00, 325.00, 315.00, 1.80, 1700000),
('000001', '2023-02-01', 14.00, 14.20, 13.80, 0.20, 2500000),
('000004', '2023-02-01', 8.50, 8.80, 8.20, -4.90, 500000), -- ST股暴跌
('000587', '2023-02-01', 2.10, 2.15, 2.05, -5.00, 300000),
('688981', '2023-02-01', 48.00, 49.50, 47.00, 2.50, 3300000);
select * from daily_price_new;
# 1 查出行业 = 银行    或者行业 = 保险  并且pe_ratio小于10  且 is_st='否'的股票代码和名字 

select stock_name,stock_code 
from stock_info_new
where (industry = '保险'or industry = '银行')
and pe_ratio < 10
and is_st = '否';

# 2 算 全市场振幅 算出所有股票在 2.1的振幅 保留2位小数 并按照振幅从大到小排序 

select stock_code as '股票代码',
high_price as '最高价',
low_price as '最低价',
round((high_price - low_price) / low_price * 100,2)as '振幅'
from daily_price_new
where trade_date = '2023-02-01'         ########## 日期一定要写出来
order by 振幅 desc;

#3 统计行业平均成交额  
select i.industry,
round(avg(amount)/10000,2) as '平均成交额'
from stock_info_new as i 
left join daily_price_new as d on i.stock_code = d.stock_code
group by industry
order by 平均成交额 asc;

#4查出 2023年2.1 涨幅大于 3% 的股票 

select i.stock_name as '股票名称',
i.stock_code as '股票代码',
i.industry as '行业',
d.pct_chg
from stock_info_new as i 
left join 
daily_price_new as d on i.stock_code = d.stock_code
where d.pct_chg > 3;
# 5 剔除 ST股票 找每个行业的第一名 

select * from(
select i.industry as'行业名称',
i.stock_name as '股票名称',
d.pct_chg as '涨跌幅',
rank()over(partition by i.industry order by d.pct_chg desc) as '排名'
from stock_info_new as i 
left join 
daily_price_new as d on i.stock_code = d.stock_code
where i.is_st = '否') as t
where 排名 = 1 and 涨跌幅 > 0;


# ————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————
USE quant_advanced;

-- 1. 建最新的股票信息表
DROP TABLE IF EXISTS stock_info_new;
CREATE TABLE stock_info_new (
    stock_code VARCHAR(10) PRIMARY KEY,
    stock_name VARCHAR(20),
    industry VARCHAR(20),
    pe_ratio DECIMAL(10,2),
    is_st VARCHAR(5)
);

INSERT INTO stock_info_new VALUES 
('600519', '贵州茅台', '白酒', 35.0, '否'), ('000858', '五粮液', '白酒', 22.0, '否'), ('000568', '泸州老窖', '白酒', 28.5, '否'),
('300750', '宁德时代', '新能源', 45.2, '否'), ('601012', '隆基绿能', '新能源', 15.8, '否'), ('002594', '比亚迪', '新能源', 60.5, '否'),
('601318', '中国平安', '保险', 8.5, '否'), ('601601', '中国太保', '保险', 7.2, '否'), ('601336', '新华保险', '保险', 9.1, '否'),
('600036', '招商银行', '银行', 6.5, '否'), ('601398', '工商银行', '银行', 5.1, '否'), ('601288', '农业银行', '银行', 4.9, '否'),
('000333', '美的集团', '家电', 14.2, '否'), ('002508', '老板电器', '家电', 12.8, '否'), ('000651', '格力电器', '家电', 8.5, '否'),
('002230', '科大讯飞', '人工智能', 120.5, '否'), ('688256', '寒武纪', '人工智能', 250.0, '否'), ('002415', '海康威视', '人工智能', 25.0, '否'),
('600887', '伊利股份', '食品饮料', 18.5, '否'), ('603288', '海天味业', '食品饮料', 45.0, '否'), ('600809', '山西汾酒', '白酒', 32.0, '否'),
('600276', '恒瑞医药', '医药', 55.2, '否'), ('300760', '迈瑞医疗', '医药', 38.5, '否'), ('603259', '药明康德', '医药', 30.1, '否'),
('000001', '平安银行', '银行', 5.8, '否'), ('000004', 'ST国华', '计算机', -5.0, '是'), ('000587', 'ST金洲', '商贸零售', -12.0, '是'),
('688981', '中芯国际', '半导体', 80.0, '否'), ('002371', '北方华创', '半导体', 90.0, '否'), ('688012', '中微公司', '半导体', 75.0, '否');
select * from stock_info_new;
-- 2. 行情表（增加成交额 amount 和 换手率 turnover）
DROP TABLE IF EXISTS daily_price_new;
CREATE TABLE daily_price_new (
    stock_code VARCHAR(10),
    trade_date DATE,
    close_price DECIMAL(10,2),
    pct_chg DECIMAL(5,2),
    amount BIGINT,
    turnover DECIMAL(5,2)
);

-- 这里我随机给 30 只股票造了 2023-02-01 的行情数据
INSERT INTO daily_price_new (stock_code, trade_date, close_price, pct_chg, amount, turnover) VALUES 
('600519', '2023-02-01', 1800.00, 1.20, 5000000, 0.55), ('000858', '2023-02-01', 200.00, -0.50, 3500000, 1.20), ('000568', '2023-02-01', 230.00, 2.10, 2100000, 0.80),
('300750', '2023-02-01', 450.00, 3.50, 8000000, 2.10), ('601012', '2023-02-01', 45.00, -2.10, 6500000, 3.50), ('002594', '2023-02-01', 300.00, 0.80, 4200000, 1.50),
('601318', '2023-02-01', 50.00, 1.10, 3000000, 0.40), ('601601', '2023-02-01', 25.00, 0.30, 1500000, 0.35), ('601336', '2023-02-01', 40.00, -0.80, 1200000, 0.60),
('600036', '2023-02-01', 38.00, -1.20, 2800000, 0.45), ('601398', '2023-02-01', 4.50, 0.00, 5000000, 0.10), ('601288', '2023-02-01', 3.80, 0.50, 4000000, 0.12),
('000333', '2023-02-01', 60.00, 4.20, 3100000, 1.10), ('002508', '2023-02-01', 28.00, 5.10, 1200000, 2.50), ('000651', '2023-02-01', 35.00, 2.30, 2500000, 0.90),
('002230', '2023-02-01', 55.00, -3.50, 4100000, 3.20), ('688256', '2023-02-01', 120.00, 8.50, 2000000, 5.10), ('002415', '2023-02-01', 35.00, 1.20, 3000000, 0.70),
('600887', '2023-02-01', 32.00, 0.50, 1900000, 0.60), ('603288', '2023-02-01', 80.00, -1.50, 800000, 0.30), ('600809', '2023-02-01', 280.00, 3.20, 1500000, 1.20),
('600276', '2023-02-01', 45.00, -1.50, 2200000, 0.80), ('300760', '2023-02-01', 320.00, 1.80, 1700000, 0.90), ('603259', '2023-02-01', 85.00, -2.80, 2500000, 1.60),
('000001', '2023-02-01', 14.00, 0.20, 2500000, 0.50), ('000004', '2023-02-01', 8.50, -4.90, 500000, 4.50), ('000587', '2023-02-01', 2.10, -5.00, 300000, 6.80),
('688981', '2023-02-01', 48.00, 2.50, 3300000, 1.30), ('002371', '2023-02-01', 150.00, 4.50, 1800000, 2.20), ('688012', '2023-02-01', 130.00, -1.10, 1000000, 1.80);

select * from daily_price_new;


# 1.请查出2.1这一天 成交额最小的5只股票 要求； 展示股票名称  行业 成交额 换成万 保留2位小数 .
select i.stock_name as '股票名称',
i.industry as '行业',
round(d.amount/10000,2) as '成交额（万）'
from stock_info_new as i 
left join
daily_price_new as d on i.stock_code = d.stock_code
where trade_date = '2023-02-01'
order by amount asc
limit 5;
#2  .请找出2.1这一天 换手率 > 2% 并且 涨幅 > 2%的股票 展示名称 行业 换手率 涨幅 并按照换手率从高到低排序 
select 
i.stock_name as '股票名称',
i.industry as '行业',
d.turnover as '换手率',
d.pct_chg as '涨幅'
from stock_info_new as i 
left join
daily_price_new as d on i.stock_code = d.stock_code
where trade_date = '2023-02-01' and (turnover > 2 and pct_chg > 2)
order by turnover desc;

# 3.找出 市盈率 小于20 并且是上涨率大于0 并且不是ST 的股票 要求展示 股票名称 行业 市盈率 涨幅 按照市盈率从小到大排序 
select i.stock_name as '股票名称',
i.industry as '行业',
i.pe_ratio as '市盈率',
d.pct_chg as '涨幅'
from stock_info_new as i 
left join 
daily_price_new as d on i.stock_code = d.stock_code
where i.pe_ratio < 20 and d.pct_chg > 0 and i.is_st = '否'
order by pe_ratio asc;

# 4 统计每个   行业  的股票数量  当天的平均涨幅  展示 行业名称 股票数量 平均涨幅 （保留两位小数 ） 按照平均涨幅从高到低排序 
select i.industry as '行业名称',
count(distinct i.stock_code) as '股票数量',   # distinct 去重复的值
round(avg(pct_chg),2) as '平均涨幅'
from stock_info_new as i 
left join 
daily_price_new as d on i.stock_code = d.stock_code
group by i.industry
order by 平均涨幅 desc;
# 5 查出每个行业成交额最大的股票 展示 行业 股票名称 成交额 （换算成万 保留两位小数）
select * from(
    select i.industry as'行业名称',
    i.stock_name as '股票名称',
    round(d.amount / 10000 ,2) as 'wan',
    rank()over(partition by i.industry order by d.amount desc) as rnk
from stock_info_new as i 
left join 
daily_price_new as d on i.stock_code = d.stock_code
where d.trade_date = '2023-02-01') as t
where rnk = 1
order by wan desc;

select * from real_daily_price;

