-- создание таблицы--
DROP TABLE IF EXISTS `raw_supplier_prices`;
CREATE TABLE `raw_supplier_prices` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `supplier_name` VARCHAR(100),
    `load_date` VARCHAR(20),
    `price_str` VARCHAR(50),
    `rating_str` VARCHAR(10)
);


--загрузка данных--
LOAD DATA LOCAL INFILE 'C:/Users/sb17ws12/Desktop/supplier_data.csv'
INTO TABLE raw_supplier_prices
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';' 
LINES TERMINATED BY '\r\n' 
IGNORE 1 ROWS
(supplier_name, load_date, price_str, rating_str);


--ищем пропуски--
SELECT id, supplier_name, price_str, rating_str
FROM raw_supplier_prices
WHERE price_str IS NULL OR price_str = '' 
OR rating_str IS NULL OR rating_str = '';


--замена пропусков на текст--
SELECT 
    supplier_name AS 'Поставщик',
    COALESCE(NULLIF(price_str, ''), 'Нет данных') AS 'Цена',
    COALESCE(NULLIF(rating_str, ''), '0.0') AS 'Рейтинг'
FROM raw_supplier_prices;


--ищем дубликаты--
SELECT 
supplier_name AS 'Поставщик', 
load_date AS 'Дата', 
COUNT(*) AS 'Сколько раз повторяется'
FROM raw_supplier_prices
GROUP BY supplier_name, load_date
HAVING COUNT(*) > 1;


--удаляем дубликаты--
DELETE FROM raw_supplier_prices
WHERE id NOT IN (
SELECT MIN(id)
FROM raw_supplier_prices
GROUP BY supplier_name, load_date);


-- Ищем выбросы--
SELECT 
id, 
supplier_name AS 'Поставщик', 
price_str AS 'Цена'
FROM raw_supplier_prices
WHERE price_str < 0 OR price_str > 100000;



--описательная статистика--
SELECT 
AVG(price_str) AS 'Среднее значение',
STDDEV(price_str) AS 'Стандартное отклонение',
MIN(price_str) AS 'Минимум',
MAX(price_str) AS 'Максимум'
FROM raw_supplier_prices
WHERE price_str > 0; -- Берем только нормальные цены


SELECT 
price_str AS 'Мода (частая цена)', 
COUNT(*) AS 'Сколько раз встретилась'
FROM raw_supplier_prices
GROUP BY price_str
ORDER BY COUNT(*) DESC
LIMIT 1;


WITH Quartiles AS (
SELECT 
price_str, 
NTILE(4) OVER (ORDER BY price_str) AS quartile_num
FROM raw_supplier_prices
WHERE price_str > 0
)
SELECT 
MAX(CASE WHEN quartile_num = 1 THEN price_str END) AS 'Q1',
MAX(CASE WHEN quartile_num = 2 THEN price_str END) AS 'Медиана',
MAX(CASE WHEN quartile_num = 3 THEN price_str END) AS 'Q3'
FROM Quartiles;


--ранжирование--
 SELECT 
    supplier_name AS 'Поставщик',
    price_str AS 'Цена',
    DENSE_RANK() OVER (ORDER BY price_str DESC) AS 'Место по цене'
FROM 
    raw_supplier_prices
WHERE 
    price_str > 0 -- Исключаем выбросы для чистоты эксперимента
ORDER BY 
    price_str DESC;



