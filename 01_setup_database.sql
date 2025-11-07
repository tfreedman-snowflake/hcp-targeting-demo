/*******************************************************************************
 * AMYLYX PHARMACEUTICALS - HCP TARGETING DEMO
 * Database Setup Script
 * 
 * Purpose: Create all database objects needed for the HCP targeting demo
 * 
 * Objects Created:
 * - Database: AMYLYX_DEMO
 * - Schemas: RAW_DATA, ANALYTICS, ML_MODELS
 * - Tables: Patients, HCPs, Organizations, Claims, Prescriptions, etc.
 ******************************************************************************/

-- Create Database
CREATE DATABASE IF NOT EXISTS AMYLYX_DEMO;
USE DATABASE AMYLYX_DEMO;

-- Create Schemas
CREATE SCHEMA IF NOT EXISTS RAW_DATA 
    COMMENT = 'Raw source data - patients, claims, HCPs, organizations';

CREATE SCHEMA IF NOT EXISTS ANALYTICS 
    COMMENT = 'Processed analytics tables and views';

CREATE SCHEMA IF NOT EXISTS ML_MODELS 
    COMMENT = 'ML models and scoring outputs';

/*******************************************************************************
 * RAW DATA SCHEMA - Source Tables
 ******************************************************************************/
USE SCHEMA RAW_DATA;

-- Healthcare Organizations (Hospitals, Clinics, etc.)
CREATE OR REPLACE TABLE ORGANIZATIONS (
    organization_id VARCHAR(50) PRIMARY KEY,
    organization_name VARCHAR(200),
    organization_type VARCHAR(50),  -- Hospital, Clinic, Surgery Center, etc.
    address_line1 VARCHAR(200),
    city VARCHAR(100),
    state VARCHAR(2),
    zip_code VARCHAR(10),
    latitude FLOAT,
    longitude FLOAT,
    bed_count INTEGER,
    teaching_hospital BOOLEAN,
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Healthcare Providers (HCPs/Doctors)
CREATE OR REPLACE TABLE HCPS (
    hcp_id VARCHAR(50) PRIMARY KEY,
    npi VARCHAR(10),  -- National Provider Identifier
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    specialty VARCHAR(100),
    sub_specialty VARCHAR(100),
    primary_organization_id VARCHAR(50),
    address_line1 VARCHAR(200),
    city VARCHAR(100),
    state VARCHAR(2),
    zip_code VARCHAR(10),
    latitude FLOAT,
    longitude FLOAT,
    years_in_practice INTEGER,
    medical_school VARCHAR(200),
    board_certified BOOLEAN,
    accepts_new_patients BOOLEAN,
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (primary_organization_id) REFERENCES ORGANIZATIONS(organization_id)
);

-- Patients
CREATE OR REPLACE TABLE PATIENTS (
    patient_id VARCHAR(50) PRIMARY KEY,
    date_of_birth DATE,
    gender VARCHAR(10),
    state VARCHAR(2),
    zip_code VARCHAR(10),
    insurance_type VARCHAR(50),  -- Commercial, Medicare, Medicaid, etc.
    primary_hcp_id VARCHAR(50),
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (primary_hcp_id) REFERENCES HCPS(hcp_id)
);

-- Medical Claims (Insurance Claims)
CREATE OR REPLACE TABLE CLAIMS (
    claim_id VARCHAR(50) PRIMARY KEY,
    patient_id VARCHAR(50),
    hcp_id VARCHAR(50),
    organization_id VARCHAR(50),
    claim_date DATE,
    service_date DATE,
    diagnosis_code VARCHAR(20),  -- ICD-10 code
    diagnosis_description VARCHAR(500),
    procedure_code VARCHAR(20),  -- CPT code
    procedure_description VARCHAR(500),
    claim_amount DECIMAL(10,2),
    paid_amount DECIMAL(10,2),
    claim_type VARCHAR(50),  -- Inpatient, Outpatient, Professional, etc.
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (patient_id) REFERENCES PATIENTS(patient_id),
    FOREIGN KEY (hcp_id) REFERENCES HCPS(hcp_id),
    FOREIGN KEY (organization_id) REFERENCES ORGANIZATIONS(organization_id)
);

-- Prescriptions
CREATE OR REPLACE TABLE PRESCRIPTIONS (
    prescription_id VARCHAR(50) PRIMARY KEY,
    patient_id VARCHAR(50),
    hcp_id VARCHAR(50),
    prescription_date DATE,
    drug_name VARCHAR(200),
    drug_class VARCHAR(100),
    dosage VARCHAR(100),
    quantity INTEGER,
    days_supply INTEGER,
    refills_authorized INTEGER,
    pharmacy_id VARCHAR(50),
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (patient_id) REFERENCES PATIENTS(patient_id),
    FOREIGN KEY (hcp_id) REFERENCES HCPS(hcp_id)
);

-- HCP-Patient Relationships (Who treats whom)
CREATE OR REPLACE TABLE HCP_PATIENT_RELATIONSHIPS (
    relationship_id VARCHAR(50) PRIMARY KEY,
    hcp_id VARCHAR(50),
    patient_id VARCHAR(50),
    first_encounter_date DATE,
    last_encounter_date DATE,
    total_encounters INTEGER,
    relationship_type VARCHAR(50),  -- Primary, Specialist, Consulting, etc.
    is_active BOOLEAN,
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (hcp_id) REFERENCES HCPS(hcp_id),
    FOREIGN KEY (patient_id) REFERENCES PATIENTS(patient_id)
);

-- Diagnosis Reference Table (ICD-10 codes)
CREATE OR REPLACE TABLE DIAGNOSIS_REFERENCE (
    icd10_code VARCHAR(20) PRIMARY KEY,
    diagnosis_name VARCHAR(500),
    category VARCHAR(100),
    severity VARCHAR(50)
);

/*******************************************************************************
 * ANALYTICS SCHEMA - Processed Views and Tables
 ******************************************************************************/
USE SCHEMA ANALYTICS;

-- Target Patient Population View
-- This identifies patients who meet criteria for the drug
CREATE OR REPLACE VIEW TARGET_PATIENTS AS
SELECT 
    p.patient_id,
    p.date_of_birth,
    p.gender,
    p.state,
    p.zip_code,
    p.insurance_type,
    p.primary_hcp_id,
    c.diagnosis_code,
    c.diagnosis_description,
    COUNT(DISTINCT c.claim_id) as total_claims,
    MIN(c.service_date) as first_diagnosis_date,
    MAX(c.service_date) as last_diagnosis_date,
    DATEDIFF(day, MIN(c.service_date), MAX(c.service_date)) as days_since_diagnosis
FROM RAW_DATA.PATIENTS p
INNER JOIN RAW_DATA.CLAIMS c ON p.patient_id = c.patient_id
WHERE c.diagnosis_code IN (
    'E16.1',  -- Post-bariatric hypoglycemia
    'E16.2',  -- Hypoglycemia, unspecified
    'E89.1'   -- Postprocedural hypoinsulinemia
)
GROUP BY 1,2,3,4,5,6,7,8,9;

-- HCP Performance Metrics
CREATE OR REPLACE VIEW HCP_METRICS AS
SELECT 
    h.hcp_id,
    h.first_name,
    h.last_name,
    h.specialty,
    h.sub_specialty,
    h.state,
    h.city,
    h.zip_code,
    h.years_in_practice,
    o.organization_name,
    o.organization_type,
    
    -- Patient Volume Metrics
    COUNT(DISTINCT r.patient_id) as total_patients,
    COUNT(DISTINCT CASE WHEN r.is_active THEN r.patient_id END) as active_patients,
    COUNT(DISTINCT r.relationship_id) as total_relationships,
    
    -- Target Patient Metrics
    COUNT(DISTINCT CASE WHEN tp.patient_id IS NOT NULL THEN r.patient_id END) as target_patients_count,
    COUNT(DISTINCT CASE WHEN tp.patient_id IS NOT NULL AND r.is_active THEN r.patient_id END) as active_target_patients,
    
    -- Prescribing Metrics
    COUNT(DISTINCT pr.prescription_id) as total_prescriptions,
    COUNT(DISTINCT pr.drug_name) as unique_drugs_prescribed,
    
    -- Financial Metrics
    SUM(c.paid_amount) as total_revenue,
    AVG(c.paid_amount) as avg_claim_amount,
    
    -- Engagement Metrics
    AVG(r.total_encounters) as avg_encounters_per_patient,
    MAX(r.last_encounter_date) as last_patient_encounter
    
FROM RAW_DATA.HCPS h
LEFT JOIN RAW_DATA.ORGANIZATIONS o ON h.primary_organization_id = o.organization_id
LEFT JOIN RAW_DATA.HCP_PATIENT_RELATIONSHIPS r ON h.hcp_id = r.hcp_id
LEFT JOIN TARGET_PATIENTS tp ON r.patient_id = tp.patient_id
LEFT JOIN RAW_DATA.PRESCRIPTIONS pr ON h.hcp_id = pr.hcp_id
LEFT JOIN RAW_DATA.CLAIMS c ON h.hcp_id = c.hcp_id
GROUP BY 1,2,3,4,5,6,7,8,9,10,11;

-- Geographic Summary (State Level)
CREATE OR REPLACE VIEW GEOGRAPHIC_SUMMARY AS
SELECT 
    state,
    COUNT(DISTINCT hcp_id) as total_hcps,
    SUM(target_patients_count) as total_target_patients,
    SUM(active_target_patients) as active_target_patients,
    AVG(target_patients_count) as avg_target_patients_per_hcp,
    ROUND(SUM(target_patients_count) * 1.0 / NULLIF(COUNT(DISTINCT hcp_id), 0), 2) as patients_per_hcp_ratio
FROM HCP_METRICS
WHERE target_patients_count > 0
GROUP BY state;

/*******************************************************************************
 * ML_MODELS SCHEMA - Machine Learning Outputs
 ******************************************************************************/
USE SCHEMA ML_MODELS;

-- HCP Scoring Table (will be populated by ML pipeline)
CREATE OR REPLACE TABLE HCP_SCORES (
    hcp_id VARCHAR(50),
    score_date DATE,
    
    -- Individual Score Components
    patient_volume_score FLOAT,
    target_patient_score FLOAT,
    prescribing_pattern_score FLOAT,
    engagement_score FLOAT,
    specialty_alignment_score FLOAT,
    
    -- Composite Score
    composite_score FLOAT,
    
    -- Segmentation
    priority_segment VARCHAR(20),  -- High, Medium, Low
    
    -- Reasoning (from ML model)
    score_explanation VARCHAR(5000),
    
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    PRIMARY KEY (hcp_id, score_date)
);

-- Territory Assignments
CREATE OR REPLACE TABLE TERRITORY_ASSIGNMENTS (
    territory_id VARCHAR(50),
    territory_name VARCHAR(200),
    state VARCHAR(2),
    cities ARRAY,
    zip_codes ARRAY,
    total_target_patients INTEGER,
    total_priority_hcps INTEGER,
    recommended_rep_count INTEGER,
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    PRIMARY KEY (territory_id)
);

-- Sales Rep Allocations (for planning)
CREATE OR REPLACE TABLE SALES_REP_ALLOCATIONS (
    allocation_id VARCHAR(50) PRIMARY KEY,
    territory_id VARCHAR(50),
    rep_name VARCHAR(200),
    assigned_hcps ARRAY,
    total_target_patients INTEGER,
    monthly_visit_target INTEGER,
    created_date TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (territory_id) REFERENCES TERRITORY_ASSIGNMENTS(territory_id)
);

/*******************************************************************************
 * Grant Permissions (adjust as needed for your environment)
 ******************************************************************************/
-- GRANT USAGE ON DATABASE AMYLYX_DEMO TO ROLE YOUR_ROLE;
-- GRANT USAGE ON ALL SCHEMAS IN DATABASE AMYLYX_DEMO TO ROLE YOUR_ROLE;
-- GRANT SELECT ON ALL TABLES IN DATABASE AMYLYX_DEMO TO ROLE YOUR_ROLE;
-- GRANT SELECT ON ALL VIEWS IN DATABASE AMYLYX_DEMO TO ROLE YOUR_ROLE;

/*******************************************************************************
 * Indexes for Performance (optional - Snowflake auto-optimizes, but can help)
 ******************************************************************************/
-- Snowflake automatically clusters data, but you can add search optimization
-- ALTER TABLE RAW_DATA.CLAIMS ADD SEARCH OPTIMIZATION;
-- ALTER TABLE RAW_DATA.PRESCRIPTIONS ADD SEARCH OPTIMIZATION;

SELECT 'Database setup complete! Ready for data loading.' as status;

