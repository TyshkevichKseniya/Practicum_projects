/* Проект «Секреты Тёмнолесья»
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты «райские лепестки», а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: Ксения Тышкевич
 * Дата: 19.06.2025
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков

-- 1.1. Доля платящих пользователей по всем данным:
-- Напишите ваш запрос здесь
SELECT 
COUNT (u.id) AS all_players, -- общее количество игроков
SUM(u.payer) AS pay_users, -- количество платящих игроков
SUM(u.payer)/(COUNT (u.id))::real AS payed_percent -- доля игроков, которые платят
FROM fantasy.users AS u;

-- 1.2. Доля платящих пользователей в разрезе расы персонажа:
-- Напишите ваш запрос здесь
SELECT 
r.race AS race, 
SUM(u.payer) AS pay_users,
COUNT (u.id) AS all_players,
SUM(u.payer)/(COUNT (u.id))::real AS payed_percent
FROM fantasy.users AS u 
JOIN fantasy.race AS r ON u.race_id = r.race_id
GROUP BY r.race
ORDER BY SUM(u.payer)/(COUNT (u.id))::real;

-- Задача 2. Исследование внутриигровых покупок
-- 2.1. Статистические показатели по полю amount:
-- Напишите ваш запрос здесь
SELECT 
COUNT(*) AS all_buying, -- общее количество покупок
SUM(e.amount) AS sum_buying, -- сумма всех покупок
MAX(e.amount) AS max_buying, -- самая дорогая покупка
MIN(e.amount) FILTER(WHERE e.amount > 0) AS min_buying, -- минимальная покупка
AVG(e.amount) AS avg_buying, -- средняя стоимость покупок
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY e.amount) AS med_buying, -- медиана
STDDEV(e.amount) AS stand_dev -- стандартное отклонение
FROM fantasy.events AS e;

-- 2.2: Аномальные нулевые покупки:
-- Напишите ваш запрос здесь
SELECT 
COUNT(e.transaction_id) AS all_buying, -- все покупки
COUNT(e.amount) FILTER (WHERE e.amount = 0) AS null_buying, -- покупки с нулевой стоимостью
(COUNT(e.amount) FILTER (WHERE e.amount = 0))/COUNT(*)::real AS null_persent, -- список предметов с нулевой стоимостью
COUNT(DISTINCT e.item_code) FILTER (WHERE e.amount = 0) AS items_with_zero_cost, -- количество предметов с нулевой стоимостью
(SELECT i.game_items
FROM fantasy.events AS l JOIN fantasy.items AS i ON l.item_code = i.item_code
WHERE l.amount = 0
GROUP BY i.game_items) AS zero_cost_item
FROM fantasy.events AS e;
-- 2.3: Сравнительный анализ активности платящих и неплатящих игроков:
-- Напишите ваш запрос здесь
WITH bying_players AS (
SELECT
CASE WHEN u.payer = 0 THEN 'free_user' WHEN u.payer = 1 THEN 'pay_user' END AS which_user,-- платит или не платит игрок
COUNT(DISTINCT u.id) AS players_count, -- общее количество игроков
SUM(e.amount) FILTER (WHERE e.amount > 0) AS bying_sum, -- общая сумма покупок
COUNT(e.transaction_id) AS bying_count -- общее количество покупок 
FROM fantasy.users AS u
LEFT JOIN fantasy.events AS e ON u.id = e.id
GROUP BY u.payer)
SELECT 
which_user,
players_count,
AVG(bying_sum)/players_count  AS avg_bying_sum,
AVG(bying_count)/players_count  AS avg_bying_count
FROM bying_players 
GROUP BY which_user, players_count
-- 2.4: Популярные эпические предметы:
-- Напишите ваш запрос здесь
WITH tt AS (
    SELECT
        i.game_items AS item_name,
        COUNT(e.transaction_id) FILTER (WHERE e.amount > 0) AS count_bying, -- общее количество покупок
        COUNT(DISTINCT e.id) FILTER (WHERE e.amount > 0) AS users_items -- количество игроков, купивших предмет
    FROM fantasy.events AS e
    LEFT JOIN fantasy.items AS i ON e.item_code = i.item_code
    GROUP BY i.game_items
),
total_sales AS (
    SELECT SUM(count_bying) AS total_count_bying
    FROM tt
)
SELECT
    tt.item_name,
    tt.count_bying AS absolute_sales,
    (tt.count_bying::numeric / total_sales.total_count_bying) * 100 AS relative_sales_percent,
    (users_items::numeric / (SELECT COUNT(DISTINCT id) FROM fantasy.events AS e WHERE e.amount > 0)) * 100 AS player_percentage
FROM tt, total_sales
ORDER BY player_percentage DESC;
-- Часть 2. Решение ad hoc-задач
-- Задача 1. Зависимость активности игроков от расы персонажа:
-- Напишите ваш запрос здесь
WITH rr AS (
SELECT 
r.race AS race_name,
COUNT(DISTINCT u.id) AS users_by_race -- общее количество игроков для каждой расы
FROM fantasy.users AS u 
LEFT JOIN fantasy.race AS r ON u.race_id = r.race_id
GROUP BY r.race),
pp AS (
SELECT 
r.race AS race_name,
COUNT(DISTINCT u.id) FILTER (WHERE e.transaction_id IS NOT NULL AND e.amount > 0) AS bying_users, -- пользователи, совершившие покупку
(COUNT(DISTINCT u.id) FILTER (WHERE e.transaction_id IS NOT NULL AND u.payer = 1 AND e.amount > 0)) AS pay_byuing_users -- платящие пользователи, совершившие покупку
FROM fantasy.users AS u
LEFT JOIN fantasy.events AS e ON u.id = e.id
LEFT JOIN fantasy.race AS r ON u.race_id = r.race_id
GROUP BY r.race),
aa AS (
SELECT 
r.race AS race_name,
(COUNT(e.transaction_id) FILTER (WHERE e.amount > 0)/COUNT(DISTINCT u.id)) AS biyng_by_users,-- количество покупок на одного игрока
(SUM(e.amount)FILTER (WHERE e.amount > 0)/COUNT(DISTINCT u.id)) AS amount_by_users, -- сумма покупок на одного игрока
(SUM(e.amount) FILTER (WHERE e.amount > 0)) / COUNT(DISTINCT e.transaction_id) AS average_purchase_cost -- средняя стоимость одной покупки
FROM fantasy.users AS u
LEFT JOIN fantasy.events AS e ON u.id = e.id
LEFT JOIN fantasy.race AS r ON u.race_id = r.race_id
GROUP BY r.race)
SELECT 
  rr.race_name,
  users_by_race,
  bying_users,
  (bying_users::numeric / users_by_race) * 100 AS buying_users_percentage,
  (pay_byuing_users::numeric / bying_users) * 100 AS pay_buying_users_percentage,
  biyng_by_users,
  average_purchase_cost,
  amount_by_users
FROM rr
JOIN pp ON rr.race_name = pp.race_name
JOIN aa ON rr.race_name = aa.race_name;

-- Задача 2: Частота покупок
-- Напишите ваш запрос здесь