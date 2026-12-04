--создание
CREATE DATABASE `my_partners_db`;
USE `my_partners_db`;

--создание таблиц
CREATE TABLE `partner_types` (
    `id_type` INT NOT NULL PRIMARY KEY,
    `type_name` VARCHAR(50) NOT NULL
);




--Добавляем колонку для email в таблицу партнеров//
ALTER TABLE `business_partners` ADD COLUMN `email` VARCHAR(100) NULL AFTER `kpp`


--Обновление записей (UPDATE)//
UPDATE `business_partners` SET `email` = 'info@fason.ru' WHERE `id_partner` = 1000000000;





-- insert
INSERT INTO `business_partners` (`id_partner`, `partner_name`, `tax_id_inn`, `kpp`, `id_type`, `id_account_group`, `is_active`) VALUES
(1000000000, 'ООО "ФАСОН"', '5904329366', '590401001', 2, 1, 1),
(1000000001, 'ООО "КУРСКСПЕЦОДЕЖДА"', '4632008410', '463201001', 2, 1, 1),
(1000000014, 'ООО "ГК "ОЛВИТ"', '7810476129', '781001001', 2, 1, 1),
(1200000000, 'Фофанов Николай Сергеевич', '5908475139', '590801001', 1, 2, 1);


-- delete from
DELETE FROM `partner_roles` WHERE `id_partner` = 1000000001 AND `id_role_type` = 'CUS';




--неявное соединение таблиц с фильтром данных (WHERE) и сортировкой (ORDER BY)//
SELECT 
business_partners.partner_name AS 'Название партнера',
regions.region_name AS 'Регион',
address_data.city AS 'Город'
FROM 
business_partners, 
address_data, 
regions
WHERE 
business_partners.id_partner = address_data.id_partner 
AND address_data.id_region = regions.id_region AND regions.id_region = 59
ORDER BY 
business_partners.partner_name;


-- явное соединение таблиц (JOIN)//
SELECT business_partners.partner_name AS 'Партнер',
bank_accounts.bank_name AS 'Банк',
bank_accounts.account_number AS 'Расчетный счет'
FROM 
business_partners
JOIN 
bank_accounts ON business_partners.id_partner = bank_accounts.id_partner
WHERE 
bank_accounts.bank_name like "%ВТБ%";




--Агрегирующие операции (SUM, AVG, COUNT, MAX, MIN)//
SELECT 
COUNT(customer_data.id_partner) AS 'Всего клиентов',
SUM(customer_data.credit_limit) AS 'Общая сумма лимитов',
AVG(customer_data.credit_limit) AS 'Средний лимит',
MAX(customer_data.credit_limit) AS 'Максимальный лимит',
MIN(customer_data.credit_limit) AS 'Минимальный лимит'
FROM 
customer_data;




--Найти все регионы, в которых зарегистрировано больше одного делового партнера//
SELECT 
regions.region_name AS 'Название региона',
COUNT(address_data.id_partner) AS 'Количество партнеров'
FROM 
regions
JOIN 
address_data ON regions.id_region = address_data.id_region
GROUP BY 
regions.region_name
HAVING 
COUNT(address_data.id_partner) >1;





--запрос в запросе//
SELECT 
business_partners.partner_name AS 'Партнер-поставщик'
FROM 
business_partners
WHERE 
business_partners.id_partner IN (SELECT vendor_data.id_partner FROM vendor_data)
AND business_partners.id_partner NOT IN (SELECT customer_data.id_partner FROM customer_data);




--if case
SELECT 
business_partners.partner_name AS 'Партнер',
customer_data.credit_limit AS 'Лимит',
CASE 
WHEN customer_data.credit_limit > 500000 THEN 'VIP'
ELSE 'Обычный'
END AS 'Класс',
IF(customer_data.credit_limit > 0, 'Да', 'Нет') AS 'Есть лимит?'    
FROM 
business_partners
JOIN 
customer_data ON business_partners.id_partner = customer_data.id_partner;


--create view
CREATE VIEW view_partners_banks AS
SELECT 
business_partners.partner_name AS 'Партнер',
bank_accounts.bank_name AS 'Название банка'
FROM 
business_partners
JOIN 
bank_accounts ON business_partners.id_partner = bank_accounts.id_partner;
SELECT * FROM view_partners_banks;



-- представление WITH
WITH ClientLimits AS (
SELECT 
business_partners.partner_name AS 'Партнер',
customer_data.credit_limit AS 'Лимит'
FROM 
business_partners
JOIN 
customer_data ON business_partners.id_partner = customer_data.id_partner
)
SELECT * FROM ClientLimits WHERE Лимит > 100000;




--CREATE INDEX
EXPLAIN SELECT * FROM business_partners WHERE tax_id_inn = '5904329366';
CREATE INDEX idx_tax_id_inn2 ON business_partners(tax_id_inn);
EXPLAIN SELECT * FROM business_partners WHERE tax_id_inn = '5904329366';



--START TRANSACTION
START TRANSACTION;

INSERT INTO business_partners (id_partner, partner_name, tax_id_inn, kpp, id_type, id_account_group, is_active) 
VALUES (1000000999, 'ООО "НОВЫЙ ПАРТНЕР"', '1234567890', '123401001', 2, 1, 1);

INSERT INTO address_data (id_partner, id_region, city, street, postal_code) 
VALUES (1000000999, 77, 'МОСКВА', 'УЛИЦА ТВЕРСКАЯ', '101000');

COMMIT; -- Фиксируем изменения (можно заменить на ROLLBACK для отмены)





--PREPARE, EXECUTE, DEALLOCATE
PREPARE search_partner_type FROM 'SELECT partner_name FROM business_partners WHERE id_type = ?';
SET @type_to_find = 2;
EXECUTE search_partner_type USING @type_to_find;




--procedure 1--
DROP TABLE IF EXISTS credit_stats_log;
CREATE TABLE credit_stats_log (
id INT AUTO_INCREMENT PRIMARY KEY,
calc_date DATETIME,
min_limit FLOAT,
max_limit FLOAT,
avg_limit FLOAT,
sum_limit FLOAT
);
DROP PROCEDURE IF EXISTS CreditStats;
DELIMITER //
CREATE PROCEDURE CreditStats()
BEGIN
DECLARE var_min float;
DECLARE var_max float;
DECLARE var_avg float;
DECLARE var_sum float; 
SELECT 
MIN(credit_limit),
MAX(credit_limit),
AVG(credit_limit),
SUM(credit_limit)
INTO 
var_min,
var_max,
var_avg,
var_sum
FROM customer_data;
INSERT INTO credit_stats_log (calc_date, min_limit, max_limit, avg_limit, sum_limit)
VALUES (NOW(), var_min, var_max, var_avg, var_sum);
SELECT 
NOW() AS 'Дата',
var_min AS 'Минимум',
var_max AS 'Максимум',
var_avg AS 'Среднее',
var_sum AS 'Сумма';
END//
DELIMITER ;
CALL CreditStats();

--procedure 2(клиенты с кред лимитом не ниже ...)--
DROP TABLE IF EXISTS search_stats_log;
CREATE TABLE search_stats_log (
id INT AUTO_INCREMENT PRIMARY KEY,
search_date DATETIME,
min_threshold FLOAT,
found_clients_count INT
);
DROP PROCEDURE IF EXISTS FindClientsByLimit;
DELIMITER //
CREATE PROCEDURE FindClientsByLimit(IN p_min_limit FLOAT)
BEGIN
DECLARE var_count INT;
SELECT COUNT(*) 
INTO var_count
FROM customer_data
WHERE credit_limit >= p_min_limit;
INSERT INTO search_stats_log (search_date, min_threshold, found_clients_count)
VALUES (NOW(), p_min_limit, var_count);
SELECT 
id_partner AS 'ID клиента',
sales_org AS 'Сбытовая организация',
credit_limit AS 'Кредитный лимит'
FROM customer_data
WHERE credit_limit >= p_min_limit;
END//
DELIMITER ;
CALL FindClientsByLimit(200000);
SELECT * FROM search_stats_log;


--Функция 1--
USE my_partners_db;
DROP FUNCTION IF EXISTS CountClientsByLimit;
DELIMITER //
CREATE FUNCTION CountClientsByLimit(min_limit INT) 
RETURNS INT                                       
DETERMINISTIC                                    
BEGIN                                           
DECLARE client_count INT;                     
SELECT COUNT(*) INTO client_count             
FROM customer_data 
WHERE credit_limit >= min_limit;
RETURN client_count;                         
END //
DELIMITER ;
SELECT CountClientsByLimit(100000) AS 'Количество клиентов';

--Функция 2--
DROP FUNCTION IF EXISTS GetAvgVendorRating;
DELIMITER //
CREATE FUNCTION GetAvgVendorRating(p_currency VARCHAR(3))
RETURNS DECIMAL(3, 2)
DETERMINISTIC
BEGIN
RETURN (
SELECT AVG(vendor_rating)
FROM vendor_data
WHERE purchase_currency = p_currency);
END//
DELIMITER ;
SELECT GetAvgVendorRating('RUB') AS 'Средний рейтинг';





--перед триггерами--
ALTER TABLE `business_partners` ADD COLUMN IF NOT EXISTS `total_roles` INT DEFAULT 0;



--триггер 1-- 
DROP TRIGGER IF EXISTS `trg_after_insert_role`;
DELIMITER //
CREATE TRIGGER `trg_after_insert_role`
AFTER INSERT ON `partner_roles`
FOR EACH ROW
BEGIN
UPDATE `business_partners` 
SET `total_roles` = `total_roles` + 1 
WHERE `id_partner` = NEW.id_partner;
INSERT INTO `change_log` (`id_partner`, `change_date`, `change_type`, `initiator`, `description`)
VALUES (NEW.id_partner, NOW(), 'Роль добавлена', 'TRIGGER_SYSTEM', CONCAT('Автоматически добавлена роль: ', NEW.id_role_type));
END;
//
DELIMITER ;
SELECT '--- ДО ДОБАВЛЕНИЯ ---' AS 'Статус';
SELECT id_partner, partner_name, total_roles AS 'Кол-во ролей' 
FROM business_partners WHERE id_partner = 1000000010;
INSERT INTO partner_roles (id_partner, id_role_type, valid_from) 
VALUES (1000000010, 'CUS', '2026-12-04');
SELECT '--- ПОСЛЕ ДОБАВЛЕНИЯ ---' AS 'Статус';
SELECT id_partner, partner_name, total_roles AS 'Кол-во ролей' 
FROM business_partners WHERE id_partner = 1000000010;
SELECT '--- ЗАПИСЬ В ЖУРНАЛЕ ---' AS 'Статус';
SELECT change_date AS 'Дата', change_type AS 'Тип', initiator AS 'Кто', description AS 'Что' 
FROM change_log WHERE id_partner = 1000000010 AND initiator = 'TRIGGER_SYSTEM' ORDER BY id_log DESC LIMIT 1;




--триггер 2-- 
DROP TRIGGER IF EXISTS `trg_after_delete_role`;
DELIMITER //
CREATE TRIGGER `trg_after_delete_role`
AFTER DELETE ON `partner_roles`
FOR EACH ROW
BEGIN
UPDATE `business_partners` 
SET `total_roles` = IF(`total_roles` > 0, `total_roles` - 1, 0) 
WHERE `id_partner` = OLD.id_partner;
INSERT INTO `change_log` (`id_partner`, `change_date`, `change_type`, `initiator`, `description`)
VALUES (OLD.id_partner, NOW(), 'Роль удалена', 'TRIGGER_SYSTEM', CONCAT('Автоматически удалена роль: ', OLD.id_role_type));
END;
//
DELIMITER ;
SELECT '--- ДО УДАЛЕНИЯ ---' AS 'Статус';
SELECT id_partner, partner_name, total_roles AS 'Кол-во ролей' 
FROM business_partners WHERE id_partner = 1000000010;
DELETE FROM partner_roles WHERE id_partner = 1000000010 AND id_role_type = 'CUS';
SELECT '--- ПОСЛЕ УДАЛЕНИЯ ---' AS 'Статус';
SELECT id_partner, partner_name, total_roles AS 'Кол-во ролей' 
FROM business_partners WHERE id_partner = 1000000010;
SELECT '--- ЗАПИСЬ В ЖУРНАЛЕ ---' AS 'Статус';
SELECT change_date AS 'Дата', change_type AS 'Тип', initiator AS 'Кто', description AS 'Что' 
FROM change_log WHERE id_partner = 1000000010 AND initiator = 'TRIGGER_SYSTEM' ORDER BY id_log DESC LIMIT 1;




--курсор 1--
CREATE TABLE IF NOT EXISTS `backup_partners` (`id_partner` INT, `partner_name` VARCHAR(255));
DROP PROCEDURE IF EXISTS `make_backup`;
DELIMITER //
CREATE PROCEDURE `make_backup`()
BEGIN
DECLARE v_id INT;
DECLARE v_name VARCHAR(255);
DECLARE finish INT DEFAULT 0;
DECLARE my_cursor CURSOR FOR SELECT id_partner, partner_name FROM business_partners;
DECLARE CONTINUE HANDLER FOR NOT FOUND SET finish = 1;
OPEN my_cursor;
my_loop: LOOP
FETCH my_cursor INTO v_id, v_name;
IF finish = 1 THEN
LEAVE my_loop;
END IF;
INSERT INTO backup_partners (id_partner, partner_name) VALUES (v_id, v_name);
END LOOP;
CLOSE my_cursor;
END;
//
DELIMITER ;
CALL make_backup();
SELECT * FROM backup_partners;



--курсор 2--
DROP PROCEDURE IF EXISTS `check_ooo`;
DELIMITER //
CREATE PROCEDURE `check_ooo`()
BEGIN
DECLARE v_id INT;
DECLARE v_name VARCHAR(255);
DECLARE finish INT DEFAULT 0;
DECLARE my_cursor CURSOR FOR SELECT id_partner, partner_name FROM business_partners;
DECLARE CONTINUE HANDLER FOR NOT FOUND SET finish = 1;
OPEN my_cursor;
my_loop: LOOP
FETCH my_cursor INTO v_id, v_name;
IF finish = 1 THEN
LEAVE my_loop;
END IF;
IF v_name LIKE '%ООО%' THEN
UPDATE business_partners SET is_active = 0 WHERE id_partner = v_id;
END IF;
END LOOP;
CLOSE my_cursor;
END;
//
DELIMITER ;
CALL check_ooo();
SELECT partner_name, is_active FROM business_partners WHERE partner_name LIKE '%ООО%';
