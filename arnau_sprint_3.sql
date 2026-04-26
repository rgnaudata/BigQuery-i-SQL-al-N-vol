          -- NIVELL 1 --

-- Exercici 1: Dataset Físic sprint3_silver → Capa Lògica Silver (Dades Netes)
CREATE SCHEMA `sprint3-analytics-arnau-rg.sprint3_silver`
OPTIONS (
  location = 'EU',
  description = 'Capa Lògica Silver (Dades Netes)'
);

SELECT id FROM sprint3_bronze.transactions_raw;


-- Exercici 2: Ingesta en Capa Bronze (Connexió DDL)

CREATE EXTERNAL TABLE `sprint3-analytics-arnau-rg.sprint3_bronze.transactions_raw`
OPTIONS (
      format = 'csv',
      uris = ['gs://bootcamp-data-analytics-public/ERP/transactions.csv'],
      field_delimiter = ';'
);


CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-arnau-rg.sprint3_bronze.c      companies_raw` (
        company_id STRING,
        compansy_name STRING,
        phone STRING,
        email STRING,
        country STRING)
        OPTIONS (
                format='csv',
                uris= ['gs://bootcamp-data-analytics-public/ERP/companies.csv'],
                skip_leading_rows=1
        );


CREATE EXTERNAL TABLE `sprint3-analytics-arnau-rg.sprint3_bronze.americans_users_raw`
OPTIONS (
      format = 'csv',
      uris = ['gs://bootcamp-data-analytics-public/CRM/american_users.csv']
);


CREATE EXTERNAL TABLE `sprint3-analytics-arnau-rg.sprint3_bronze.european_users_raw`
OPTIONS (
      format = 'csv',
      uris = ['gs://bootcamp-data-analytics-public/CRM/european_users.csv']
);


CREATE EXTERNAL TABLE `sprint3-analytics-arnau-rg.sprint3_bronze.credits_cards_raw`
OPTIONS (
      format = 'csv',
      uris = ['gs://bootcamp-data-analytics-public/CRM/credit_cards.csv']
);


-- Exercici 4: Arquitectura i Rendiment. Materialització de Dades (Assistit per IA)
-- A) Materialització de Dades (Assistit per IA)

CREATE OR REPLACE TABLE `sprint3-analytics-arnau-rg.sprint3_bronze.transactions_raw_native`
AS 
SELECT * FROM `sprint3-analytics-arnau-rg.sprint3_bronze.transactions_raw`;

-- B) Auditoria de Costos

SELECT id FROM `sprint3_bronze.transactions_raw`;
SELECT id FROM `sprint3_bronze.transactions_raw_native`;

-- C) El perill del LIMIT
SELECT * FROM `sprint3_bronze.transactions_raw_native` LIMIT 10;
SELECT * FROM `sprint3_bronze.transactions_raw_native`;



-- Exercici 5: Adaptació de Sintaxi (Reporting)

SELECT date(`timestamp`) AS dia, ROUND(sum(amount),2) AS ingresos
FROM sprint3_bronze.transactions_raw
WHERE EXTRACT(year FROM `timestamp`)= 2021
GROUP BY dia
ORDER BY sum(amount) DESC
LIMIT 5;


-- Exercici 6: Consultes Complexes (Federated Query)

SELECT c.compansy_name, c.country, t.`timestamp`, amount
FROM sprint3_bronze.companies_raw AS c
JOIN `sprint3_bronze.transactions_raw` AS t
ON c.company_id = t.business_id
WHERE 
	(amount BETWEEN 100 AND 200)
AND 
	date(`timestamp`) = PARSE_DATE('%d-%m-%Y','29-04-2015') OR 
	date(`timestamp`) = PARSE_DATE('%d-%m-%Y','20-07-2018') OR 
	date(`timestamp`) = PARSE_DATE('%d-%m-%Y','13-03-2024')
  ORDER BY amount DESC;



          
          -- NIVELL 2 --
          
-- Exercici 1: Neteja de Productes (Data Quality)

  CREATE OR REPLACE TABLE `sprint3-analytics-arnau-rg.sprint3_silver.products_clean` AS
SELECT 
  id AS product_id,
  product_name AS name,
  CAST(REPLACE(CAST(price AS STRING), '%', '') AS FLOAT64) AS price,
  colour,
  weight,
  CAST(REGEXP_REPLACE(warehouse_id, r'[^0-9]', '') AS INT64) AS warehouse_id
  
FROM `sprint3-analytics-arnau-rg.sprint3_bronze.products_raw`;


SELECT * FROM sprint3_silver.products_clean;




-- Exercici 2: Creació de Transaccions Netes (Capa Silver)

CREATE OR REPLACE TABLE `sprint3-analytics-arnau-rg.sprint3_silver.transactions_clean`
AS
SELECT
  id AS transaction_id,
  card_id,
  business_id,
  CAST(timestamp AS TIMESTAMP) AS timestamp,
  IFNULL(SAFE_CAST(amount AS FLOAT64), 0) AS amount,
  declined,
  product_ids,
  user_id,
  SAFE_CAST(lat AS FLOAT64) AS lat,
  SAFE_CAST(longitude AS FLOAT64) AS longitude
FROM `sprint3-analytics-arnau-rg.sprint3_bronze.transactions_raw`;

SELECT * FROM sprint3_silver.transactions_clean;




-- Ex.3. Unificació d'Usuaris (UNION)

CREATE OR REPLACE TABLE `sprint3-analytics-arnau-rg.sprint3_silver.users_combined`
AS
SELECT
  id AS user_id,
  name,
  surname,
  phone,
  email,
  birth_date,
  country,
  city,
  postal_code,
  address,
  'america' AS origin
FROM `sprint3-analytics-arnau-rg.sprint3_bronze.american_users_raw`
UNION ALL
SELECT
  id AS user_id,
  name,
  surname,
  phone,
  email,
  birth_date,
  country,
  city,
  postal_code,
  address,
  'europe' AS origin
FROM `sprint3-analytics-arnau-rg.sprint3_bronze.european_users_raw`;


SELECT * FROM sprint3_silver.users_combined;



-- Exercici 4: Materialització de Companyies i Targetes de Crèdit

 CREATE OR REPLACE TABLE `sprint3-analytics-arnau-rg.sprint3_silver.companies_clean` AS
SELECT 
  company_id,
  compansy_name AS company_name, 
  phone,
  email,
  country,
  website
FROM `sprint3-analytics-arnau-rg.sprint3_bronze.companies_raw`;



CREATE OR REPLACE TABLE `sprint3-analytics-arnau-rg.sprint3_silver.credit_cards_clean` AS
SELECT 
  id AS credit_card_id, 
  user_id,
  iban,
  pan,
  pin,
  cvv,
  track1,
  track2,
  expiring_date
FROM `sprint3-analytics-arnau-rg.sprint3_bronze.credit_cards_raw`;




          -- NIVELL 3 --

-- Exercici 1: La Vista de Màrqueting (Lògica de Negoci)

CREATE VIEW sprint3_gold.v_marketing_kpis
AS

  SELECT c.company_name, 
          c.phone, 
          c.country, 
          ROUND(AVG(t.amount),2) AS media_compras, 
          CASE 
            WHEN AVG(t.amount) > 260 THEN 'Premium'
            ELSE 'Standard'
            END AS client_tier
  FROM `sprint3-analytics-arnau-rg.sprint3_silver.companies_clean` AS c
  JOIN `sprint3-analytics-arnau-rg.sprint3_silver.transactions_clean` AS t
  ON c.company_id = t.business_id
  GROUP BY c.company_name, c.phone, c.country;



SELECT * 
FROM `sprint3-analytics-arnau-rg.sprint3_gold.v_marketing_kpis`
ORDER BY client_tier ASC, media_compras DESC;


-- Exercici 2: Exercici 2: Rànquing de Productes (La Potència dels Arrays)

CREATE TABLE `sprint3-analytics-arnau-rg.sprint3_gold.product_sales_ranking`
AS
  WITH np AS
          (SELECT SAFE_CAST(product AS INT64) AS product, 
                  count(*) AS num_vendas
          FROM `sprint3-analytics-arnau-rg.sprint3_silver.transactions_clean`,
          UNNEST(SPLIT(product_ids, ', ')) AS product
          GROUP BY product),

  pc AS    (SELECT 
            product_id, 
            name, 
            price, 
            colour
          FROM `sprint3-analytics-arnau-rg.sprint3_silver.products_clean`)
          
  SELECT  pc.product_id,
          pc.name,
          pc.price,
          pc.colour,
          np.num_vendas
  FROM pc LEFT JOIN np 
  ON np.product = pc.product_id;  



-- Exercici 3: Exportació de Resultats

SELECT * FROM `sprint3_gold.product_sales_ranking` 
ORDER BY num_vendas DESC;












