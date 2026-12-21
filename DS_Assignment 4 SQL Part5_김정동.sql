/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 5. 윈도우 함수를 활용한 영업부서 및 제품별 판매 실적 분석
===============================================================================

[과제 개요 및 실무 시나리오]
개별 거래를 유지하면서 부서 평균과 전체 판매금액 및 거래 비중을 분석합니다.

[과제 목표]
윈도우 함수, CASE WHEN 및 비즈니스 지표 해석

[사용 환경]
- PostgreSQL, DBeaver

[데이터베이스 준비 안내]
Part 0 SQL을 실행하여 관계형 테이블을 준비하세요.
분석 기간: 2025-04-01 이상, 2025-07-01 미만
반품을 제외한 모든 판매 거래를 분석합니다. 결제 상태는 제한하지 않습니다.
할인 등이 반영된 sale_amount를 사용하며 기존 테이블을 수정하거나 삭제하지 않습니다.

[사용 데이터]
- 원본 파일: 제약회사_제품판매_데이터.csv
- 테이블: sales, products, product_groups, customers, sales_departments

[제출 결과물]
- 문제별 SQL 코드, 실행 결과 또는 화면 캡처
- 검증 결과 및 판단 근거, 필수 설명(주석)
- 기존 Part 1~3과 동일한 GitHub 저장소에 제출

[실행 전 확인]
Part 4를 먼저 완료하고 base_sales View가 존재하는지 확인하세요.
===============================================================================
*/
SET search_path TO 제약회사_제품판매_데이터;

-- 확인
SELECT current_database(), current_schema();
SHOW search_path;
SELECT schema_name FROM information_schema.schemata;
-- 해결
ALTER DATABASE postgres SET search_path TO public;
SET search_path TO public;
-- 재확인
SELECT current_schema();
SELECT COUNT(*) FROM sales;

/* ============================================================================
문제 5-1. 윈도우 함수를 활용한 영업부서 및 제품별 판매 실적 분석
===============================================================================
[필수 요구사항]
1. Part 4에서 생성한 base_sales View를 사용하세요.
2. AVG(), SUM() 윈도우 함수로 다음 값을 계산하세요.
   dept_avg_sales: 부서 평균 거래 판매금액
   dept_total_sales: 부서 전체 판매금액
   sales_diff = sale_amount - dept_avg_sales
   sales_ratio = (sale_amount / dept_total_sales) * 100
3. CASE WHEN으로 sales_level을 생성하세요.
   평균 초과: 개별 금액 > 부서 평균
   평균 동일: 개별 금액 = 부서 평균
   평균 미만: 개별 금액 < 부서 평균
4. 다음 10개 컬럼을 출력하세요.
   sale_id, sale_date, sales_dept_name, product_name, sale_amount,
   dept_avg_sales, dept_total_sales, sales_diff, sales_ratio, sales_level
5. 평균, 차이, 비중은 소수점 둘째 자리까지 표시하세요.
   평균 초과 여부는 반올림 전 값으로 판단하세요.
6. sales_dept_id 오름차순, sale_amount 내림차순, sale_id 오름차순으로 정렬하세요.
7. 결과 행 수가 base_sales 행 수와 동일한지 확인하세요.

[유의사항]
정수 나눗셈 및 분모가 0인 경우를 고려하세요.
===============================================================================
*/

-- 5-1. 개별 거래의 영업부서 평균 대비 판매 실적 분석 SQL 작성
SELECT
	sale_id, sale_date, sales_dept_name, product_name, sale_amount,
	ROUND(dept_avg_sales, 2) AS dept_avg_sales,
	dept_total_sales,
	ROUND(sale_amount - dept_avg_sales, 2) AS sales_diff,
	ROUND(sale_amount::numeric / NULLIF(dept_total_sales, 0) * 100, 2) AS sales_ratio,
	CASE 
		WHEN sale_amount > dept_avg_sales THEN '평균 초과'
		WHEN sale_amount = dept_avg_sales THEN '평균 동일'
		ELSE '평균 미만' 
	END AS sales_level
FROM (
	SELECT 	
		sale_id, sale_date,sales_dept_id, sales_dept_name, product_name, sale_amount,
		AVG(sale_amount) OVER(PARTITION BY sales_dept_id) AS dept_avg_sales,
		SUM(sale_amount) OVER(PARTITION BY sales_dept_id) AS dept_total_sales
	FROM base_sales
) AS t
ORDER BY sales_dept_id, sale_amount DESC, sale_id;



-- 분석 결과와 base_sales의 행 수 비교 SQL 작성
WITH dept_analysis AS (
	SELECT
		sale_id,
		AVG(sale_amount) OVER (PARTITION BY sales_dept_id) AS dept_avg_sales,
		SUM(sale_amount) OVER (PARTITION BY sales_dept_id) AS dept_total_sales
	FROM base_sales
)
SELECT
	(SELECT COUNT(*) FROM base_sales) AS base_sales_count,
	(SELECT COUNT(*) FROM dept_analysis) AS analysis_count,
	(SELECT COUNT(DISTINCT sale_id) FROM dept_analysis) AS analysis_distinct_sale_id;
	
-- 분석 결과와 base_sales의 행 수는 140개로 동일하다.


-- 해석에 필요한 추가 확인 SQL 작성 (필요한 경우)
-- 1. 부서별 거래 건수, 평균, 총액 비교
SELECT 
	sales_dept_id,
	sales_dept_name,
	ROUND(AVG(sale_amount), 2) AS avg_sale_amount,
	SUM(sale_amount) AS total_sale_amount,
	COUNT(*) AS transaction_count
FROM base_sales
GROUP BY sales_dept_id, sales_dept_name
ORDER BY avg_sale_amount DESC;


--2. 부서별 판매 비중 1위 거래
SELECT 
	sales_dept_id, sales_dept_name, product_name, 
	sale_amount, sales_ratio
FROM (
	SELECT 
		sales_dept_id, sales_dept_name, product_name, sale_amount,
		ROUND(sale_amount::numeric/NULLIF(SUM(sale_amount) OVER(PARTITION BY sales_dept_id), 0) * 100, 2) AS sales_ratio,
		ROW_NUMBER() OVER(PARTITION BY sales_dept_id ORDER BY sale_amount DESC, sale_id) AS rn
	FROM base_sales
) AS t
WHERE rn = 1
ORDER BY sales_dept_id;
/* ============================================================================
[필수 설명 및 결과 해석]
1. 평균 거래 판매금액이 가장 높은 부서와 낮은 부서 및 각각의 평균을 제시하세요.
답변: 충청영업팀(약 1,560,650원) / 강원영업팀 (약 618,447원)

2. 한 부서를 선택하여 판매 비중이 가장 높은 거래의 비중과 의미를 설명하세요.
답변: 충청영업팀에서 판매 비중이 가장 높은 거래는 인펙트주 (4,074,000원)로, 
부서 전체 판매금액인 23,409,752원의 약 17.4%를 차지한다. 
15건 중 1건이 15% 이상 차지하므로 충청영업팀의 실적은 소수의 고액 거래에 크게 의존하고 있다.

3. 평균 거래 판매금액 1위 부서가 전체 판매금액도 1위인지 거래 건수와 관련지어 설명하세요.
답변: 평균 거래 판매금액 1위 부서인 충청영업팀의 전체 판매금액은 23,409,752원으로 전체부서 중 5위이다.
전체 판매금액 1위는 34,490,967원의 호남영업팀이다. 
호남영업팀의 평균 거래 판매금액은 1,326,575원으로 충청영업팀보다 낮지만,
거래건수가 26건으로 충청영업팀의 15건을 크게 앞섰다.

4. 평균 및 전체 판매금액만으로 업무 성과를 평가할 때의 한계를 설명하세요.
답변: 두 지표는 판매금액만 보여 주기 때문에 할인율, 결제 상태, 반품, 지역 요인등을 반영하지 못한다.
또한, 평균은 일부 큰 값들에 크게 영향을 받을 수 있다.
25년 2분기만을 대상으로 한 지표이므로 성과를 판단하기에는 한계가 있다.
수익성, 전분기 대비 성장률 등 역시 고려가 필요하다.

===============================================================================
*/

/*
[제출 전 확인]
[ ] AVG와 SUM을 윈도우 함수로 사용했다.
[ ] PARTITION BY 기준은 영업부서 ID이다.
[ ] 개별 거래 행을 유지하고 결과 행 수를 검증했다.
[ ] 판매 비중의 분모는 부서 전체 판매금액이다.
[ ] 차이, 분류, 반올림 및 정렬 조건을 충족했다.
[ ] 실제 수치로 지표와 성과 평가의 한계를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
