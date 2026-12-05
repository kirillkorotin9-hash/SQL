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



--procedure 2 (клиенты с кредитным лимитом не ниже ...)--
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
VALUES (NEW.id_partner, NOW(), 'Роль добавлена', CONCAT('Автоматически добавлена роль: ', NEW.id_role_type));
END;
//
DELIMITER ;
INSERT INTO partner_roles (id_partner, id_role_type, valid_from) 
VALUES (1000000010, 'CUU', '2026-12-04');
SELECT id_partner, partner_name, total_roles AS 'Кол-во ролей' 
FROM business_partners WHERE id_partner = 1000000010;
SELECT change_date AS 'Дата', change_type AS 'Тип', description AS 'Что' 
FROM change_log WHERE id_partner = 1000000010 AND ORDER BY id_log DESC LIMIT 1;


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
DELETE FROM partner_roles WHERE id_partner = 1000000010 AND id_role_type = 'SUP';
SELECT id_partner, partner_name, total_roles AS 'Кол-во ролей' 
FROM business_partners WHERE id_partner = 1000000010;
SELECT change_date AS 'Дата', change_type AS 'Тип', description AS 'Изменение' 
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

