DROP TABLE IF EXISTS violations;
DROP TABLE IF EXISTS inspections;
DROP TABLE IF EXISTS establishments;
DROP TABLE IF EXISTS violation_codes;

CREATE TABLE violation_codes (
    violation_code VARCHAR(12) PRIMARY KEY, description VARCHAR(200) NOT NULL,
    category VARCHAR(100) NOT NULL, is_critical INTEGER CHECK (is_critical IN (0,1)),
    points DOUBLE CHECK (points >= 0)
);

CREATE TABLE establishments (
    est_id VARCHAR(20) PRIMARY KEY, name VARCHAR(200) NOT NULL, borough VARCHAR(60) NOT NULL,
    zip_code CHAR(5), cuisine VARCHAR(100) NOT NULL, group_outlets DOUBLE, size VARCHAR(25) NOT NULL
);

CREATE TABLE inspections (
    inspection_id VARCHAR(20) PRIMARY KEY, est_id VARCHAR(20) NOT NULL,
    inspection_date DATE NOT NULL, visit_day INTEGER NOT NULL, year INTEGER NOT NULL,
    month INTEGER NOT NULL CHECK (month BETWEEN 1 AND 12), inspection_type VARCHAR(60) NOT NULL,
    action VARCHAR(100) NOT NULL, score DOUBLE CHECK (score >= 0), grade CHAR(1),
    initial INTEGER NOT NULL CHECK (initial IN (0,1)), closed INTEGER NOT NULL CHECK (closed IN (0,1)),
    band CHAR(1), FOREIGN KEY (est_id) REFERENCES establishments(est_id)
);

CREATE TABLE violations (
    violation_id VARCHAR(20) PRIMARY KEY, inspection_id VARCHAR(20) NOT NULL,
    violation_code VARCHAR(12) NOT NULL, critical INTEGER NOT NULL CHECK (critical IN (0,1)),
    FOREIGN KEY (inspection_id) REFERENCES inspections(inspection_id),
    FOREIGN KEY (violation_code) REFERENCES violation_codes(violation_code)
);
CREATE INDEX inspections_est ON inspections(est_id);
CREATE INDEX violations_visit ON violations(inspection_id);
CREATE INDEX violations_code ON violations(violation_code);
