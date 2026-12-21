-- PART 0
-- PART 0-1. 제약회사 제품판매 csv 데이터 불러오기

-- 0-1-1. 잘못 만든 테이블 삭제
DROP TABLE IF EXISTS public.assignment;
DROP TABLE IF EXISTS public."제약회사_제품판매_데이터";

-- 0-1-2. CSV 헤더와 같은 구조로 원본 테이블 생성
CREATE TABLE public."제약회사_제품판매_데이터" (
    "SaleID" VARCHAR(20) PRIMARY KEY,
    "SaleDate" DATE,
    "ProductGroupID" VARCHAR(20),
    "ProductGroupName" VARCHAR(50),
    "ProductID" VARCHAR(20),
    "ProductName" VARCHAR(100),
    "DosageForm" VARCHAR(30),
    "Indication" VARCHAR(100),
    "StandardUnitPrice" INTEGER,
    "SalesDeptID" VARCHAR(20),
    "SalesDeptName" VARCHAR(50),
    "SalesRegion" VARCHAR(30),
    "ManagerName" VARCHAR(50),
    "CustomerID" VARCHAR(20),
    "CustomerName" VARCHAR(100),
    "CustomerType" VARCHAR(30),
    "CustomerRegion" VARCHAR(30),
    "CreditGrade" VARCHAR(10),
    "SalesType" VARCHAR(30),
    "SalesChannel" VARCHAR(30),
    "Quantity" INTEGER,
    "UnitPrice" INTEGER,
    "DiscountRate" NUMERIC(6, 4),
    "SaleAmount" BIGINT,
    "PaymentMethod" VARCHAR(30),
    "PaymentStatus" VARCHAR(30)
);

COPY public."제약회사_제품판매_데이터"
FROM 'C:\ProgramData\Ddrive\data.csv'
DELIMITER ','
CSV HEADER
ENCODING 'UTF8';

select * from 제약회사_제품판매_데이터;


-- PART 0-2. 관계형 테이블 생성 및 데이터 분리 제공된 PART0.--.sql 파일 실행
-- 0-2-0. 기존 관계형 테이블 삭제
DROP TABLE IF EXISTS product_groups, products, sales_departments, customers, sales CASCADE;

-- 0-2-1. 관계형 테이블 생성
-- 0-2-1-1. 제품군
CREATE TABLE product_groups(
	product_group_id VARCHAR(10) PRIMARY KEY,
	product_group_name VARCHAR(10) NOT NULL
);

-- 0-2-1-2. 제품
CREATE TABLE products(
	product_id VARCHAR(10) PRIMARY KEY,
	product_group_id VARCHAR(10) NOT NULL,
	product_name VARCHAR(150) NOT NULL,
	dosage_form VARCHAR(50),
	indication VARCHAR(150),
	standard_unit_price INTEGER,

	CONSTRAINT fk_products_group
		FOREIGN KEY (product_group_id)
		REFERENCES product_groups(product_group_id)
);

-- 0-2-1-3. 영업 부서
CREATE TABLE sales_departments(
	sales_dept_id VARCHAR(10) PRIMARY KEY,
	sales_dept_name VARCHAR(100) NOT NULL,
	sales_region VARCHAR(50),
	manager_name VARCHAR(50)
);

-- 0-2-1-4. 거래처
CREATE TABLE customers(
	customer_id VARCHAR(10) PRIMARY KEY,
	customer_name VARCHAR(150) NOT NULL, 
	customer_type VARCHAR(50),
	customer_region VARCHAR(50),
	credit_grade VARCHAR(5)
);

-- 0-2-1-5. 판매
CREATE TABLE sales(
	sale_id VARCHAR(20) PRIMARY KEY,
	sale_date DATE NOT NULL,
	product_id VARCHAR(10) NOT NULL,
	sales_dept_id VARCHAR(10) NOT NULL,
	customer_id VARCHAR(10) NOT NULL,
	sales_type VARCHAR(50) NOT NULL,
	sales_channel VARCHAR(50),
	quantity INTEGER,
	unit_price INTEGER,
	discount_rate NUMERIC(6,4),
	sale_amount INTEGER,
	payment_method VARCHAR(50),
	payment_status VARCHAR(50),

	CONSTRAINT fk_sales_product
		FOREIGN KEY (product_id)
		REFERENCES products(product_id),

	CONSTRAINT fk_sales_department
		FOREIGN KEY (sales_dept_id)
		REFERENCES sales_departments(sales_dept_id),

	CONSTRAINT fk_sales_customer
		FOREIGN KEY (customer_id)
		REFERENCES customers(customer_id)
);

-- 0-2-2. 기존 CSV Import 테이블에서 관계형 테이블로 데이터 분리
-- 0-2-2-1. 제품군 
INSERT INTO product_groups(
	product_group_id,
	product_group_name
)
SELECT DISTINCT ON (BTRIM("ProductGroupID"::text))
	BTRIM("ProductGroupID"::text),
	BTRIM("ProductGroupName"::text)
FROM public."제약회사_제품판매_데이터"
WHERE NULLIF(BTRIM("ProductGroupID"::text),'') IS NOT NULL
ORDER BY
	BTRIM("ProductGroupID"::text),
	BTRIM("ProductGroupName"::text);

-- 0-2-2-2. 제품 
INSERT INTO products(
	product_id,
	product_group_id,
	product_name,
	dosage_form,
	indication,
	standard_unit_price
)
SELECT DISTINCT ON (BTRIM("ProductID"::text))
	BTRIM("ProductID"::text),
	BTRIM("ProductGroupID"::text),
	BTRIM("ProductName"::text),
	NULLIF(BTRIM("DosageForm"::text),''),
	NULLIF(BTRIM("Indication"::text),''),
	NULLIF(BTRIM("StandardUnitPrice"::text),'')::INTEGER
FROM public."제약회사_제품판매_데이터"
WHERE NULLIF(BTRIM("ProductID"::text),'') IS NOT NULL
ORDER BY 
	BTRIM("ProductID"::text),
	BTRIM("ProductName"::text);
	
-- 0-2-2-3. 영업 부서 
INSERT INTO sales_departments(
	sales_dept_id,
	sales_dept_name,
	sales_region,
	manager_name
)
SELECT DISTINCT ON (BTRIM("SalesDeptID"::text))
	BTRIM("SalesDeptID"::text),
	BTRIM("SalesDeptName"::text),
	NULLIF(BTRIM("SalesRegion"::text), ''),
	NULLIF(BTRIM("ManagerName"::text),'')
FROM public."제약회사_제품판매_데이터"
WHERE NULLIF(BTRIM("SalesDeptID"::text),'') IS NOT NULL
ORDER BY 
	BTRIM("SalesDeptID"::text),
	BTRIM("SalesDeptName"::text);

-- 0-2-2-4. 거래처 
INSERT INTO customers(
	customer_id,
	customer_name,
	customer_type,
	customer_region,
	credit_grade
)
SELECT DISTINCT ON (BTRIM("CustomerID"::text))
	BTRIM("CustomerID"::text),
	BTRIM("CustomerName"::text),
	NULLIF(BTRIM("CustomerType"::text),''),
	NULLIF(BTRIM("CustomerRegion"::text),''),
	NULLIF(BTRIM("CreditGrade"::text),'')
FROM public."제약회사_제품판매_데이터"
WHERE NULLIF(BTRIM("CustomerID"::text),'') IS NOT NULL
ORDER BY
	BTRIM("CustomerID"::text),
	BTRIM("CustomerName"::text);

-- 0-2-2-5. 판매 
INSERT INTO sales(
	sale_id,
	sale_date,
	product_id,
	sales_dept_id,
	customer_id,
	sales_type,
	sales_channel,
	quantity,
	unit_price,
	discount_rate,
	sale_amount,
	payment_method,
	payment_status
)
SELECT
	BTRIM("SaleID"::text),
	NULLIF(BTRIM("SaleDate"::text),'')::DATE,
	BTRIM("ProductID"::text),
	BTRIM("SalesDeptID"::text),
	BTRIM("CustomerID"::text),
	BTRIM("SalesType"::text),
	NULLIF(BTRIM("SalesChannel"::text),''),
	NULLIF(BTRIM("Quantity"::text),'')::INTEGER,
	NULLIF(BTRIM("UnitPrice"::text),'')::INTEGER,
	NULLIF(BTRIM("DiscountRate"::text),'')::NUMERIC(6,4),
	NULLIF(BTRIM("SaleAmount"::text),'')::INTEGER,
	NULLIF(BTRIM("PaymentMethod"::text),''),
	NULLIF(BTRIM("PaymentStatus"::text),'')
FROM public."제약회사_제품판매_데이터"
WHERE NULLIF(BTRIM("SaleID"::text),'')IS NOT NULL;


-- 0-3. 준비 결과 확인
-- 0-3-1. 제품군
SELECT *
FROM product_groups;

-- 0-3-2. 제품
SELECT *
FROM products;

-- 0-3-3. 영업 부서
SELECT *
FROM sales_departments;

-- 0-3-4. 거래처
SELECT *
FROM customers;

-- 0-3-5. 판매
SELECT *
FROM sales;


-- 0-4. 준비 결과 확인
SELECT '원본_제약회사_제품판매_데이터' AS table_name, COUNT(*) AS row_count
FROM public."제약회사_제품판매_데이터"

UNION ALL

SELECT 'product_groups', COUNT(*)
FROM product_groups

UNION ALL

SELECT 'products', COUNT(*)
FROM products

UNION ALL

SELECT 'sales_departments', COUNT(*)
FROM sales_departments

UNION ALL

SELECT 'customers', COUNT(*)
FROM customers

UNION ALL

SELECT 'sales', COUNT(*)
FROM sales

ORDER BY table_name;
