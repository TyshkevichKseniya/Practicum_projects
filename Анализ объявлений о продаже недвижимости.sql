--Задача 1. Время активности объявлений.
-- Определим аномальные значения (выбросы) по значению перцентилей:
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
-- Найдём id объявлений, которые не содержат выбросы:
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    )  
    SELECT 
     CASE WHEN c.city = 'Санкт-Петербург' THEN 'Санкт-Петербург' 
    WHEN c.city <> 'Санкт-Петербург' THEN 'Ленобл' END AS city_name,
 CASE WHEN a.days_exposition >= 1 AND a.days_exposition <= 30 THEN 'месяц'
    WHEN a.days_exposition >=31 AND a.days_exposition <=90 THEN 'квартал'
    WHEN a.days_exposition >= 91 AND a.days_exposition <= 180 THEN 'полгода'
    WHEN a.days_exposition >= 180 THEN 'больше полугода' END AS period_adv,
    count (a.id) AS adv_count,
    avg(a.last_price/f.total_area) AS avg_price,
    PERCENTILE_DISC(0.50) WITHIN GROUP (ORDER BY f.total_area) AS med_area,
    PERCENTILE_DISC(0.50) WITHIN GROUP (ORDER BY f.rooms) AS med_rooms,
    PERCENTILE_DISC(0.50) WITHIN GROUP (ORDER BY f.balcony) AS med_balcony,
    PERCENTILE_DISC(0.50) WITHIN GROUP (ORDER BY f.floors_total) AS med_floors
    FROM real_estate.city AS c 
    LEFT JOIN real_estate.flats AS f ON c.city_id = f.city_id
    LEFT JOIN real_estate.advertisement AS a ON f.id = a.id
    LEFT JOIN real_estate.TYPE AS t ON f.type_id = t.type_id
    WHERE t.TYPE = 'город' AND a.id IN (SELECT id FROM filtered_id) AND a.days_exposition IS NOT NULL 
    GROUP BY city_name, period_adv;
--Задача 2. Часть 1. Сезонность по публикации объявлений.
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
-- Найдём id объявлений, которые не содержат выбросы:
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    )  
    SELECT 
  COUNT(a.id),
  EXTRACT (MONTH FROM first_day_exposition) AS public_month,
  avg(a.last_price/f.total_area) AS avg_cost,
  avg(f.total_area)
FROM real_estate.advertisement AS a 
LEFT JOIN real_estate.flats AS f ON a.id = f.id
LEFT JOIN real_estate.type AS t ON f.type_id = t.type_id
WHERE first_day_exposition IS NOT NULL AND days_exposition IS NOT NULL AND t.TYPE = 'город'
GROUP BY public_month
ORDER BY COUNT(a.id) DESC;
--Задача 2. Часть 2. Сезонность по снятию объявлений с продажи
-- Определим аномальные значения (выбросы) по значению перцентилей:
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
-- Найдём id объявлений, которые не содержат выбросы:
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    )  
    SELECT 
  COUNT(a.id),
  EXTRACT (MONTH FROM (a.first_day_exposition + a.days_exposition * INTERVAL '1 day')) AS sale_month,
  avg(a.last_price/f.total_area) AS avg_cost,
  avg(f.total_area)
FROM real_estate.advertisement AS a 
LEFT JOIN real_estate.flats AS f ON a.id = f.id
LEFT JOIN real_estate.type AS t ON f.type_id = t.type_id
WHERE first_day_exposition IS NOT NULL AND days_exposition IS NOT NULL AND a.id IN (SELECT id FROM filtered_id) AND t.TYPE = 'город'
GROUP BY sale_month
ORDER BY COUNT(a.id) DESC;
--Задача 3. Анализ рынка недвижимости Ленобласти.
-- Определим аномальные значения (выбросы) по значению перцентилей:
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
-- Найдём id объявлений, которые не содержат выбросы:
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    )  
    SELECT 
    c.city,
count(a.id) AS adv_count,
count(a.id) FILTER (WHERE a.days_exposition IS NOT null) AS saled_count,
avg(a.days_exposition) AS days_before_sale,
avg(a.last_price/f.total_area) AS avg_cost,
((count(a.id) FILTER (WHERE a.days_exposition IS NOT NULL)::real)/count(a.id)::REAL)*100,
avg(f.total_area) AS avg_area
FROM real_estate.advertisement AS a 
LEFT JOIN real_estate.flats AS f ON a.id = f.id
LEFT JOIN real_estate.city AS c ON f.city_id = c.city_id
WHERE c.city <> 'Санкт-Петербург' AND a.id IN (SELECT id FROM filtered_id) 
GROUP BY c.city 
ORDER BY count(a.id) DESC LIMIT 15;