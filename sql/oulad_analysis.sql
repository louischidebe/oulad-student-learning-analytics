CREATE DATABASE oulad;
USE oulad;

CREATE TABLE studentVle (
	code_module VARCHAR(10),
	code_presentation VARCHAR(10),
	id_student INT,
	id_site INT,
	`date` INT,
	sum_click INT
);

TRUNCATE TABLE studentVle;

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/studentVle.csv'
INTO TABLE studentVle
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

SELECT COUNT(*)
FROM studentVle;

CREATE TABLE assessments (
	code_module VARCHAR(10),
	code_presentation VARCHAR(10),
	id_assessment INT,
	assessment_type VARCHAR(10),
	`date` INT NULL,
	weight DECIMAL(5,2) NULL
);

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/assessments.csv'
INTO TABLE assessments
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(code_module, code_presentation, id_assessment, assessment_type, @date, @weight)
SET `date` = NULLIF(@date, ''),
	weight = NULLIF(@weight, '');

SELECT assessment_type,
COUNT(*) AS count,
SUM(date IS NULL) AS missing_dates
FROM assessments
GROUP BY assessment_type;

CREATE TABLE courses (
	code_module VARCHAR(10),
	code_presentation VARCHAR(10),
	module_presentation INT
);

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/courses.csv'
INTO TABLE courses
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

CREATE TABLE studentAssessment (
	id_assessment INT,
	id_student INT,
	date_submitted INT NULL,
	is_banked TINYINT,
	score INT NULL
);

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/studentAssessment.csv'
INTO TABLE studentAssessment
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(id_assessment, id_student, @date_submitted, is_banked, @score)
SET date_submitted = NULLIF(@date_submitted, ''),
	score = NULLIF(@score, '');

CREATE TABLE studentInfo (
	code_module VARCHAR(10),
	code_presentation VARCHAR(10),
	id_student INT,
	gender CHAR(1),
	region VARCHAR(50),
	highest_education VARCHAR(50),
	imd_band VARCHAR(10) NULL,
	age_band VARCHAR(10) NULL,
	num_of_prev_attempts INT,
	studied_credits INT,
	disability CHAR(1),
	final_result VARCHAR(20)
);

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/studentInfo.csv'
INTO TABLE studentInfo
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(code_module, code_presentation, id_student, gender, region, highest_education, @imd_band, @age_band, num_of_prev_attempts, studied_credits, disability, final_result)
SET imd_band = NULLIF(@imd_band, ''),
	age_band = NULLIF(@age_band, '');

CREATE TABLE studentRegistration (
	code_module VARCHAR(10),
	code_presentation VARCHAR(10),
	id_student INT,
	date_registration INT NULL,
	date_unregistration INT NULL
);

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/studentRegistration.csv'
INTO TABLE studentRegistration
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(code_module, code_presentation, id_student, @date_registration, @date_unregistration)
SET date_registration = NULLIF(@date_registration, ''),
	date_unregistration = NULLIF(@date_unregistration, '');

CREATE TABLE vle (
	id_site INT,
	code_module VARCHAR(10),
	code_presentation VARCHAR(10),
	activity_type VARCHAR(30),
	week_from INT NULL,
	week_to INT NULL
);

LOAD DATA LOCAL INFILE 'C:/Users/user/Downloads/Open University Learning Analytics Dataset (OULAD)/vle.csv'
INTO TABLE vle
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(id_site, code_module, code_presentation, activity_type, @week_from, @week_to)
SET week_from = NULLIF(@week_from, ''),
	week_to = NULLIF(@week_to, '');

SELECT 'courses' AS tbl, COUNT(*) AS n FROM courses
UNION ALL SELECT 'assessments', COUNT(*) FROM assessments
UNION ALL SELECT 'studentInfo', COUNT(*) FROM studentInfo
UNION ALL SELECT 'studentRegistration', COUNT(*) FROM studentRegistration
UNION ALL SELECT 'studentAssessment', COUNT(*) FROM studentAssessment
UNION ALL SELECT 'vle', COUNT(*) FROM vle;

ALTER TABLE courses RENAME COLUMN module_presentation TO length_days;
SELECT * FROM courses
LIMIT 5;

ALTER TABLE assessments
ADD PRIMARY KEY (id_assessment);
ALTER TABLE courses
ADD PRIMARY KEY (code_module, code_presentation);
ALTER TABLE studentAssessment
ADD PRIMARY KEY (id_assessment, id_student);
ALTER TABLE studentInfo
ADD PRIMARY KEY (code_module, code_presentation, id_student);
ALTER TABLE studentRegistration
ADD PRIMARY KEY (code_module, code_presentation, id_student);
ALTER TABLE vle
ADD PRIMARY KEY (id_site);

SELECT table_name, constraint_name, constraint_type
FROM information_schema.table_constraints
WHERE table_schema = 'oulad';

CREATE INDEX idx_studentvle_student ON studentVle (code_module, code_presentation, id_student);
CREATE INDEX idx_studentvle_site ON studentVle (id_site);

SHOW INDEX FROM studentVle;

SELECT code_module, COUNT(final_result) AS n
FROM studentInfo
GROUP BY code_module
ORDER BY n DESC;

SELECT highest_education, final_result, COUNT(final_result)
FROM studentInfo
WHERE final_result = 'Withdrawn'
GROUP BY final_result, highest_education;

SELECT si.final_result,
SUM(sr.date_unregistration IS NULL) AS no_unreg_date,
SUM(sr.date_unregistration IS NOT NULL) AS has_unreg_date
FROM studentInfo si JOIN studentRegistration sr USING (code_module, code_presentation, id_student)
GROUP BY si.final_result;

SELECT code_module, code_presentation,
COUNT(*) AS registrations,
SUM(final_result = 'Withdrawn') AS withdrawals,
ROUND(100 * SUM(final_result = 'Withdrawn') / COUNT(*), 2) AS withdrawal_rate
FROM studentInfo
GROUP BY code_module, code_presentation
ORDER BY withdrawal_rate DESC;

SELECT code_module, code_presentation,
CONCAT(code_module, '-', code_presentation) AS course_key,
length_days
FROM courses;

SELECT sr.code_module, sr.code_presentation,
CONCAT(sr.code_module, '-', sr.code_presentation) AS course_key,
FLOOR(sr.date_unregistration / 7) AS unreg_week,
COUNT(*) AS withdrawals
FROM studentRegistration sr
JOIN studentInfo si USING (code_module, code_presentation, id_student)
WHERE si.final_result = 'Withdrawn' AND sr.date_unregistration IS NOT NULL
GROUP BY code_module, code_presentation, unreg_week
ORDER BY unreg_week;

WITH early AS (
SELECT si.code_module, si.code_presentation, si.id_student, si.final_result,
COALESCE(SUM(sv.sum_click), 0) AS early_clicks
FROM studentInfo si JOIN studentRegistration sr
ON si.code_module = sr.code_module
AND si.code_presentation = sr.code_presentation
AND si.id_student = sr.id_student
LEFT JOIN studentVle sv
ON si.code_module = sv.code_module
AND si.code_presentation = sv.code_presentation
AND si.id_student = sv.id_student
AND sv.`date` BETWEEN 0 AND 27
WHERE sr.date_unregistration IS NULL OR sr.date_unregistration >= 28
GROUP BY si.code_module, si.code_presentation, si.id_student, si.final_result
)
SELECT code_module, code_presentation,
CONCAT(code_module, '-', code_presentation) AS course_key,
CASE
	WHEN early_clicks = 0 THEN '01. None'
	WHEN early_clicks < 50 THEN '02. 1 - 49'
	WHEN early_clicks < 100 THEN '03. 50 - 99'
	WHEN early_clicks < 150 THEN '04. 100 - 149'
	WHEN early_clicks < 200 THEN '05. 150 - 199'
	WHEN early_clicks < 250 THEN '06. 200 - 249'
	WHEN early_clicks < 300 THEN '07. 250 - 299'
	WHEN early_clicks < 350 THEN '08. 300 - 349'
	WHEN early_clicks < 400 THEN '09. 350 - 399'
	WHEN early_clicks < 450 THEN '10. 400 - 449'
	WHEN early_clicks < 500 THEN '11. 450 - 499'
	ELSE '12. 500+' END AS early_engagement,
	COUNT(*) AS students,
	SUM(final_result = 'Withdrawn') AS withdrawn,
	ROUND(100 * SUM(final_result = 'Withdrawn') / COUNT(*), 2) AS withdrawal_rate
	FROM early
	GROUP BY code_module, code_presentation, early_engagement
	ORDER BY code_module, code_presentation, early_engagement;

WITH due AS (
SELECT si.code_module, si.code_presentation, si.id_student, si.final_result, a.id_assessment
FROM studentInfo si JOIN studentRegistration sr
ON si.code_module = sr.code_module
AND si.code_presentation = sr.code_presentation
AND si.id_student = sr.id_student
JOIN assessments a
ON a.code_module = si.code_module
AND a.code_presentation = si.code_presentation
WHERE a.assessment_type <> 'Exam' AND (a.`date` <= sr.date_unregistration OR sr.date_unregistration IS NULL)
),
per_student AS (
SELECT d.final_result, d.code_module, d.code_presentation, d.id_student,
COUNT(sa.id_student) AS submitted,
COUNT(*) AS due_assessments,
SUM(sa.score) AS sum_score,
COUNT(sa.score) AS scored_submissions
FROM due d
LEFT JOIN studentAssessment sa
ON d.id_assessment = sa.id_assessment
AND d.id_student = sa.id_student
GROUP BY d.final_result, d.code_module, d.code_presentation, d.id_student
)
SELECT final_result, code_module, code_presentation,
CONCAT(code_module, '-', code_presentation) AS course_key,
COUNT(*) AS registrations,
SUM(submitted) AS submitted, SUM(due_assessments) AS due_assessments,
SUM(sum_score) AS sum_score, SUM(scored_submissions) AS scored_submissions,
ROUND(100 * SUM(submitted) / SUM(due_assessments), 2) AS submission_percentage
FROM per_student
GROUP BY code_module, code_presentation, final_result
ORDER BY submission_percentage;

WITH base AS (
SELECT *, final_result IN ('Withdrawn', 'Fail') AS struggling
FROM studentInfo
),
overall AS (
SELECT AVG(struggling) AS overall_rate
FROM base
),
segments AS (
  SELECT 'Age band' AS dimension, age_band AS grp, struggling FROM base
  UNION ALL SELECT 'Region', region, struggling FROM base
  UNION ALL SELECT 'Highest education',
         CASE highest_education WHEN 'No Formal quals' THEN 'No formal qualifications'
              ELSE highest_education END, struggling FROM base
  UNION ALL SELECT 'Deprivation band (IMD)',
         CASE WHEN imd_band IS NULL THEN 'Unknown'
              ELSE CONCAT(REPLACE(imd_band, '%', ''), '%') END, struggling FROM base
  UNION ALL SELECT 'Gender',
         CASE gender WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' ELSE gender END, struggling FROM base
  UNION ALL SELECT 'Disability',
         CASE disability WHEN 'Y' THEN 'Declared a disability'
              WHEN 'N' THEN 'No declared disability' ELSE disability END, struggling FROM base
  UNION ALL SELECT 'Previous attempts',
         CASE WHEN num_of_prev_attempts = 1 THEN '1 previous attempt'
              ELSE CONCAT(num_of_prev_attempts, ' previous attempts') END, struggling FROM base
  UNION ALL SELECT 'Module', CONCAT('Module ', code_module), struggling FROM base
)
SELECT s.dimension, s.grp,
COUNT(*) AS registrations,
ROUND(100 * AVG(s.struggling), 2) AS struggling_percentage,
ROUND(100 * (AVG(s.struggling) - o.overall_rate), 2) AS struggling_gap,
ROUND((AVG(s.struggling) - o.overall_rate) * COUNT(*), 2) AS extra_struggling
FROM segments s CROSS JOIN overall o
GROUP BY s.dimension, s.grp, o.overall_rate
HAVING COUNT(*) >= 200
ORDER BY extra_struggling DESC;


WITH weekly AS (
SELECT code_module, code_presentation, id_student,
FLOOR(`date` / 7) AS course_week,
SUM(sum_click) AS clicks
FROM studentVle
GROUP BY code_module, code_presentation, id_student, course_week
)
SELECT w.code_module, w.code_presentation,
CONCAT(code_module, '-', code_presentation) AS course_key,
w.course_week, si.final_result,
COUNT(*) AS active_students,
SUM(w.clicks) AS total_clicks
FROM weekly w JOIN studentInfo si USING (code_module, code_presentation, id_student)
GROUP BY w.code_module, w.code_presentation, w.course_week, si.final_result
ORDER BY w.code_module, w.code_presentation, w.course_week, si.final_result;

SELECT code_module, code_presentation,
CONCAT(code_module, '-', code_presentation) AS course_key,
final_result,
COUNT(*) AS registrations
FROM studentInfo
GROUP BY code_module, code_presentation, final_result;

SELECT code_module, code_presentation,
CONCAT(code_module, '-', code_presentation) AS course_key,
region, age_band, highest_education,
COUNT(*) AS registrations
FROM studentInfo
GROUP BY code_module, code_presentation, region, age_band, highest_education
ORDER BY registrations;

SELECT DISTINCT region
FROM studentInfo
ORDER BY region;


SELECT sv.code_module, sv.code_presentation,
CONCAT(sv.code_module, '-', sv.code_presentation) AS course_key,
si.final_result,
(SELECT AVERAGE(sv.sum_click) FROM studentVle sv GROUP BY sv.id_student)
FROM studentVle sv LEFT JOIN studentInfo si USING (code_module, code_presentation, id_student)
GROUP BY code_module, code_presentation, final_result;
