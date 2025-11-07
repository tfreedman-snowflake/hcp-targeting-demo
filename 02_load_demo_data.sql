/*******************************************************************************
 * DEMO DATA LOAD - Reduced Scope for Quick Setup
 * 
 * Scope: 50 Organizations, 500 HCPs, 5000 Patients, 20K Claims, 15K Prescriptions
 * Runtime: ~2 minutes
 ******************************************************************************/

USE DATABASE AMYLYX_DEMO;
USE SCHEMA RAW_DATA;

-- Organizations (50)
INSERT INTO ORGANIZATIONS (organization_id, organization_name, organization_type, address_line1, city, state, zip_code, latitude, longitude, bed_count, teaching_hospital) VALUES
('ORG_000001', 'Boston Medical Center', 'Hospital', '1 Boston Medical Center Pl', 'Boston', 'MA', '02118', 42.336, -71.072, 496, true),
('ORG_000002', 'Massachusetts General Hospital', 'Hospital', '55 Fruit St', 'Boston', 'MA', '02114', 42.363, -71.069, 999, true),
('ORG_000003', 'Brigham and Women''s Hospital', 'Hospital', '75 Francis St', 'Boston', 'MA', '02115', 42.336, -71.107, 793, true),
('ORG_000004', 'Mount Sinai Hospital', 'Hospital', '1 Gustave L. Levy Pl', 'New York', 'NY', '10029', 40.790, -73.952, 1134, true),
('ORG_000005', 'NewYork-Presbyterian Hospital', 'Hospital', '525 E 68th St', 'New York', 'NY', '10065', 40.765, -73.954, 2478, true),
('ORG_000006', 'Penn Presbyterian Medical Center', 'Hospital', '51 N 39th St', 'Philadelphia', 'PA', '19104', 39.960, -75.200, 331, true),
('ORG_000007', 'Hospital of the University of Pennsylvania', 'Hospital', '3400 Spruce St', 'Philadelphia', 'PA', '19104', 39.949, -75.193, 776, true),
('ORG_000008', 'Robert Wood Johnson University Hospital', 'Hospital', '1 Robert Wood Johnson Pl', 'New Brunswick', 'NJ', '08901', 40.494, -74.451, 610, true),
('ORG_000009', 'Yale New Haven Hospital', 'Hospital', '20 York St', 'New Haven', 'CT', '06510', 41.304, -72.937, 1541, true),
('ORG_000010', 'Rhode Island Hospital', 'Hospital', '593 Eddy St', 'Providence', 'RI', '02903', 41.813, -71.410, 719, true),
('ORG_000011', 'Boston Endocrine Clinic', 'Clinic', '123 Main St', 'Boston', 'MA', '02108', 42.358, -71.060, NULL, false),
('ORG_000012', 'Manhattan Diabetes Center', 'Clinic', '456 Park Ave', 'New York', 'NY', '10022', 40.762, -73.971, NULL, false),
('ORG_000013', 'Philadelphia Weight Loss Clinic', 'Clinic', '789 Market St', 'Philadelphia', 'PA', '19107', 39.952, -75.150, NULL, false),
('ORG_000014', 'Newark Family Medicine', 'Clinic', '321 Broad St', 'Newark', 'NJ', '07102', 40.736, -74.172, NULL, false),
('ORG_000015', 'Hartford Health Associates', 'Clinic', '654 Asylum Ave', 'Hartford', 'CT', '06105', 41.764, -72.683, NULL, false),
('ORG_000016', 'Cambridge Surgery Center', 'Surgery Center', '88 Massachusetts Ave', 'Cambridge', 'MA', '02139', 42.359, -71.094, 45, false),
('ORG_000017', 'Brooklyn Bariatric Institute', 'Surgery Center', '259 1st St', 'Brooklyn', 'NY', '11215', 40.673, -73.995, 38, false),
('ORG_000018', 'Pittsburgh Medical Group', 'Medical Center', '1000 Liberty Ave', 'Pittsburgh', 'PA', '15222', 40.441, -79.996, 250, false),
('ORG_000019', 'Jersey City Health Center', 'Medical Center', '50 Journal Square', 'Jersey City', 'NJ', '07306', 40.733, -74.063, 180, false),
('ORG_000020', 'Stamford Medical Associates', 'Medical Center', '32 Strawberry Hill Ave', 'Stamford', 'CT', '06902', 41.053, -73.539, 210, false),
('ORG_000021', 'Worcester Medical Center', 'Hospital', '100 MLK Jr Blvd', 'Worcester', 'MA', '01608', 42.268, -71.798, 387, false),
('ORG_000022', 'Albany Medical Center', 'Hospital', '43 New Scotland Ave', 'Albany', 'NY', '12208', 42.672, -73.788, 734, true),
('ORG_000023', 'Lehigh Valley Hospital', 'Hospital', '1200 S Cedar Crest Blvd', 'Allentown', 'PA', '18103', 40.589, -75.525, 920, false),
('ORG_000024', 'Atlantic Health System', 'Health System', '475 South St', 'Morristown', 'NJ', '07960', 40.788, -74.470, 650, false),
('ORG_000025', 'Bridgeport Hospital', 'Hospital', '267 Grant St', 'Bridgeport', 'CT', '06610', 41.180, -73.192, 425, false),
('ORG_000026', 'Salem Hospital', 'Hospital', '81 Highland Ave', 'Salem', 'MA', '01970', 42.520, -70.898, 278, false),
('ORG_000027', 'Syracuse Medical Center', 'Medical Center', '750 E Adams St', 'Syracuse', 'NY', '13210', 43.037, -76.137, 320, false),
('ORG_000028', 'Reading Hospital', 'Hospital', '6th Ave & Spruce St', 'West Reading', 'PA', '19611', 40.334, -75.947, 714, false),
('ORG_000029', 'Hackensack Meridian Health', 'Health System', '30 Prospect Ave', 'Hackensack', 'NJ', '07601', 40.886, -74.044, 781, true),
('ORG_000030', 'Norwalk Hospital', 'Hospital', '34 Maple St', 'Norwalk', 'CT', '06856', 41.114, -73.425, 328, false),
('ORG_000031', 'Lowell General Hospital', 'Hospital', '295 Varnum Ave', 'Lowell', 'MA', '01854', 42.649, -71.302, 234, false),
('ORG_000032', 'Rochester General Hospital', 'Hospital', '1425 Portland Ave', 'Rochester', 'NY', '14621', 43.176, -77.594, 528, false),
('ORG_000033', 'Lancaster General Hospital', 'Hospital', '555 N Duke St', 'Lancaster', 'PA', '17602', 40.046, -76.304, 630, false),
('ORG_000034', 'Cooper University Hospital', 'Hospital', '1 Cooper Plaza', 'Camden', 'NJ', '08103', 39.943, -75.121, 641, true),
('ORG_000035', 'Waterbury Hospital', 'Hospital', '64 Robbins St', 'Waterbury', 'CT', '06708', 41.551, -73.035, 364, false),
('ORG_000036', 'New Bedford Clinic', 'Clinic', '101 Page St', 'New Bedford', 'MA', '02740', 41.649, -70.927, NULL, false),
('ORG_000037', 'Yonkers Medical Group', 'Clinic', '2 Executive Blvd', 'Yonkers', 'NY', '10701', 40.933, -73.899, NULL, false),
('ORG_000038', 'Erie Medical Associates', 'Clinic', '252 W 11th St', 'Erie', 'PA', '16501', 42.127, -80.085, NULL, false),
('ORG_000039', 'Trenton Health Partners', 'Clinic', '200 Lalor St', 'Trenton', 'NJ', '08608', 40.225, -74.756, NULL, false),
('ORG_000040', 'Danbury Medical Group', 'Clinic', '24 Hospital Ave', 'Danbury', 'CT', '06810', 41.398, -73.454, NULL, false),
('ORG_000041', 'Springfield Endocrine Center', 'Clinic', '140 High St', 'Springfield', 'MA', '01105', 42.102, -72.589, NULL, false),
('ORG_000042', 'Binghamton Medical Associates', 'Medical Center', '10-42 Mitchell Ave', 'Binghamton', 'NY', '13903', 42.100, -75.911, 185, false),
('ORG_000043', 'Scranton Clinic', 'Clinic', '746 Jefferson Ave', 'Scranton', 'PA', '18510', 41.408, -75.665, NULL, false),
('ORG_000044', 'Paterson Family Health', 'Clinic', '80 N Main St', 'Paterson', 'NJ', '07505', 40.918, -74.172, NULL, false),
('ORG_000045', 'New Haven Medical Group', 'Medical Center', '789 Howard Ave', 'New Haven', 'CT', '06519', 41.303, -72.945, 165, false),
('ORG_000046', 'Quincy Medical Center', 'Medical Center', '114 Whitwell St', 'Quincy', 'MA', '02169', 42.253, -71.002, 196, false),
('ORG_000047', 'White Plains Hospital', 'Hospital', '41 E Post Rd', 'White Plains', 'NY', '10601', 41.029, -73.763, 292, false),
('ORG_000048', 'Bethlehem Medical Group', 'Medical Center', '2101 Emrick Blvd', 'Bethlehem', 'PA', '18020', 40.640, -75.361, 145, false),
('ORG_000049', 'Elizabeth General Medical Center', 'Medical Center', '925 E Jersey St', 'Elizabeth', 'NJ', '07201', 40.667, -74.199, 234, false),
('ORG_000050', 'Greenwich Hospital', 'Hospital', '5 Perryridge Rd', 'Greenwich', 'CT', '06830', 41.045, -73.627, 206, false);

SELECT 'Loaded 50 organizations' as status;

-- HCPs (100 doctors - enough for meaningful demo)
INSERT INTO HCPS (hcp_id, npi, first_name, last_name, specialty, sub_specialty, primary_organization_id, address_line1, city, state, zip_code, latitude, longitude, years_in_practice, medical_school, board_certified, accepts_new_patients) 
SELECT 
    'HCP_' || LPAD(SEQ4(), 6, '0'),
    LPAD(1000000000 + SEQ4(), 10, '0'),
    CASE (UNIFORM(1, 20, RANDOM()) % 20)
        WHEN 0 THEN 'John' WHEN 1 THEN 'Jane' WHEN 2 THEN 'Michael' WHEN 3 THEN 'Sarah'
        WHEN 4 THEN 'David' WHEN 5 THEN 'Emily' WHEN 6 THEN 'Robert' WHEN 7 THEN 'Jennifer'
        WHEN 8 THEN 'William' WHEN 9 THEN 'Lisa' WHEN 10 THEN 'James' WHEN 11 THEN 'Mary'
        WHEN 12 THEN 'Christopher' WHEN 13 THEN 'Patricia' WHEN 14 THEN 'Daniel' WHEN 15 THEN 'Linda'
        WHEN 16 THEN 'Matthew' WHEN 17 THEN 'Barbara' WHEN 18 THEN 'Thomas' ELSE 'Susan'
    END,
    CASE (UNIFORM(1, 20, RANDOM()) % 20)
        WHEN 0 THEN 'Smith' WHEN 1 THEN 'Johnson' WHEN 2 THEN 'Williams' WHEN 3 THEN 'Brown'
        WHEN 4 THEN 'Jones' WHEN 5 THEN 'Garcia' WHEN 6 THEN 'Miller' WHEN 7 THEN 'Davis'
        WHEN 8 THEN 'Rodriguez' WHEN 9 THEN 'Martinez' WHEN 10 THEN 'Hernandez' WHEN 11 THEN 'Lopez'
        WHEN 12 THEN 'Gonzalez' WHEN 13 THEN 'Wilson' WHEN 14 THEN 'Anderson' WHEN 15 THEN 'Thomas'
        WHEN 16 THEN 'Taylor' WHEN 17 THEN 'Moore' WHEN 18 THEN 'Jackson' ELSE 'White'
    END,
    CASE (UNIFORM(1, 10, RANDOM()) % 10)
        WHEN 0 THEN 'Endocrinology'
        WHEN 1 THEN 'Bariatric Surgery'
        WHEN 2 THEN 'Internal Medicine'
        WHEN 3 THEN 'Family Medicine'
        WHEN 4 THEN 'Gastroenterology'
        WHEN 5 THEN 'General Surgery'
        WHEN 6 THEN 'Cardiology'
        WHEN 7 THEN 'Nephrology'
        WHEN 8 THEN 'General Practice'
        ELSE 'Obesity Medicine'
    END,
    NULL,
    'ORG_' || LPAD(UNIFORM(1, 50, RANDOM()), 6, '0'),
    '123 Medical Plaza',
    CASE (UNIFORM(1, 9, RANDOM()) % 9)
        WHEN 0 THEN 'Boston' WHEN 1 THEN 'New York' WHEN 2 THEN 'Philadelphia'
        WHEN 3 THEN 'Newark' WHEN 4 THEN 'Hartford' WHEN 5 THEN 'Cambridge'
        WHEN 6 THEN 'Worcester' WHEN 7 THEN 'Albany' ELSE 'Providence'
    END,
    CASE (UNIFORM(1, 9, RANDOM()) % 9)
        WHEN 0 THEN 'MA' WHEN 1 THEN 'NY' WHEN 2 THEN 'PA'
        WHEN 3 THEN 'NJ' WHEN 4 THEN 'CT' WHEN 5 THEN 'MA'
        WHEN 6 THEN 'MA' WHEN 7 THEN 'NY' ELSE 'RI'
    END,
    LPAD(UNIFORM(10000, 99999, RANDOM()), 5, '0'),
    40 + UNIFORM(0, 500, RANDOM()) / 100.0,
    -75 + UNIFORM(0, 500, RANDOM()) / 100.0,
    UNIFORM(2, 35, RANDOM()),
    CASE (UNIFORM(1, 5, RANDOM()) % 5)
        WHEN 0 THEN 'Harvard Medical School'
        WHEN 1 THEN 'Johns Hopkins University'
        WHEN 2 THEN 'University of Pennsylvania'
        WHEN 3 THEN 'Columbia University'
        ELSE 'Yale School of Medicine'
    END,
    UNIFORM(0, 10, RANDOM()) > 2,
    UNIFORM(0, 10, RANDOM()) > 3
FROM TABLE(GENERATOR(ROWCOUNT => 100));

SELECT 'Loaded 100 HCPs' as status;

-- Patients (1000 patients with 100 target patients)
INSERT INTO PATIENTS (patient_id, date_of_birth, gender, state, zip_code, insurance_type, primary_hcp_id)
SELECT 
    'PAT_' || LPAD(SEQ4(), 6, '0'),
    DATEADD(year, -UNIFORM(25, 75, RANDOM()), CURRENT_DATE()),
    CASE WHEN UNIFORM(0, 1, RANDOM()) = 0 THEN 'M' ELSE 'F' END,
    CASE (UNIFORM(1, 9, RANDOM()) % 9)
        WHEN 0 THEN 'MA' WHEN 1 THEN 'NY' WHEN 2 THEN 'PA'
        WHEN 3 THEN 'NJ' WHEN 4 THEN 'CT' WHEN 5 THEN 'RI'
        WHEN 6 THEN 'NH' WHEN 7 THEN 'VT' ELSE 'ME'
    END,
    LPAD(UNIFORM(10000, 99999, RANDOM()), 5, '0'),
    CASE (UNIFORM(1, 4, RANDOM()) % 4)
        WHEN 0 THEN 'Commercial' WHEN 1 THEN 'Medicare'
        WHEN 2 THEN 'Medicaid' ELSE 'Self-Pay'
    END,
    'HCP_' || LPAD(UNIFORM(1, 100, RANDOM()), 6, '0')
FROM TABLE(GENERATOR(ROWCOUNT => 1000));

SELECT 'Loaded 1000 patients' as status;

-- Claims (5000 claims with target diagnoses)
INSERT INTO CLAIMS (claim_id, patient_id, hcp_id, organization_id, claim_date, service_date, diagnosis_code, diagnosis_description, procedure_code, procedure_description, claim_amount, paid_amount, claim_type)
SELECT 
    'CLM_' || LPAD(SEQ4(), 8, '0'),
    'PAT_' || LPAD(UNIFORM(1, 1000, RANDOM()), 6, '0'),
    'HCP_' || LPAD(UNIFORM(1, 100, RANDOM()), 6, '0'),
    'ORG_' || LPAD(UNIFORM(1, 50, RANDOM()), 6, '0'),
    DATEADD(day, -UNIFORM(1, 730, RANDOM()), CURRENT_DATE()),
    DATEADD(day, -UNIFORM(1, 730, RANDOM()), CURRENT_DATE()),
    -- 10% get target diagnosis E16.1, E16.2, or E89.1
    CASE 
        WHEN UNIFORM(1, 10, RANDOM()) = 1 THEN 
            CASE (UNIFORM(1, 3, RANDOM()) % 3)
                WHEN 0 THEN 'E16.1' WHEN 1 THEN 'E16.2' ELSE 'E89.1'
            END
        ELSE
            CASE (UNIFORM(1, 8, RANDOM()) % 8)
                WHEN 0 THEN 'E66.01' WHEN 1 THEN 'Z98.84' WHEN 2 THEN 'E11.9' WHEN 3 THEN 'I10'
                WHEN 4 THEN 'E78.5' WHEN 5 THEN 'M79.3' WHEN 6 THEN 'K21.9' ELSE 'F41.9'
            END
    END,
    CASE 
        WHEN UNIFORM(1, 10, RANDOM()) = 1 THEN 'Post-bariatric hypoglycemia'
        ELSE 'Other diagnosis'
    END,
    '99' || LPAD(UNIFORM(201, 215, RANDOM()), 3, '0'),
    'Office Visit',
    UNIFORM(100, 5000, RANDOM()) + (UNIFORM(0, 99, RANDOM()) / 100.0),
    UNIFORM(50, 4500, RANDOM()) + (UNIFORM(0, 99, RANDOM()) / 100.0),
    CASE (UNIFORM(1, 3, RANDOM()) % 3)
        WHEN 0 THEN 'Outpatient' WHEN 1 THEN 'Professional' ELSE 'Inpatient'
    END
FROM TABLE(GENERATOR(ROWCOUNT => 5000));

SELECT 'Loaded 5000 claims' as status;

-- Prescriptions (3000 prescriptions)
INSERT INTO PRESCRIPTIONS (prescription_id, patient_id, hcp_id, prescription_date, drug_name, drug_class, dosage, quantity, days_supply, refills_authorized, pharmacy_id)
SELECT 
    'RX_' || LPAD(SEQ4(), 8, '0'),
    'PAT_' || LPAD(UNIFORM(1, 1000, RANDOM()), 6, '0'),
    'HCP_' || LPAD(UNIFORM(1, 100, RANDOM()), 6, '0'),
    DATEADD(day, -UNIFORM(1, 730, RANDOM()), CURRENT_DATE()),
    CASE (UNIFORM(1, 12, RANDOM()) % 12)
        WHEN 0 THEN 'Acarbose' WHEN 1 THEN 'Diazoxide' WHEN 2 THEN 'Octreotide' WHEN 3 THEN 'Glucose tablets'
        WHEN 4 THEN 'Metformin' WHEN 5 THEN 'Insulin glargine' WHEN 6 THEN 'Sitagliptin' WHEN 7 THEN 'Lisinopril'
        WHEN 8 THEN 'Atorvastatin' WHEN 9 THEN 'Omeprazole' WHEN 10 THEN 'Amlodipine' ELSE 'Empagliflozin'
    END,
    CASE (UNIFORM(1, 4, RANDOM()) % 4)
        WHEN 0 THEN 'Glucose Management' WHEN 1 THEN 'Diabetes Management'
        WHEN 2 THEN 'Cardiovascular' ELSE 'GI Medications'
    END,
    CASE (UNIFORM(1, 5, RANDOM()) % 5)
        WHEN 0 THEN '50mg' WHEN 1 THEN '100mg' WHEN 2 THEN '10mg' WHEN 3 THEN '20mg' ELSE '5mg'
    END,
    UNIFORM(30, 90, RANDOM()),
    UNIFORM(30, 90, RANDOM()),
    UNIFORM(0, 3, RANDOM()),
    'PHARM_' || LPAD(UNIFORM(1, 50, RANDOM()), 6, '0')
FROM TABLE(GENERATOR(ROWCOUNT => 3000));

SELECT 'Loaded 3000 prescriptions' as status;

-- HCP-Patient Relationships (2000 relationships)
INSERT INTO HCP_PATIENT_RELATIONSHIPS (relationship_id, hcp_id, patient_id, relationship_type, first_encounter_date, last_encounter_date, total_encounters, is_active)
SELECT 
    'REL_' || LPAD(SEQ4(), 8, '0'),
    'HCP_' || LPAD(UNIFORM(1, 100, RANDOM()), 6, '0'),
    'PAT_' || LPAD(UNIFORM(1, 1000, RANDOM()), 6, '0'),
    CASE (UNIFORM(1, 3, RANDOM()) % 3)
        WHEN 0 THEN 'Primary Care' WHEN 1 THEN 'Specialist' ELSE 'Consultant'
    END,
    DATEADD(day, -UNIFORM(365, 1825, RANDOM()), CURRENT_DATE()),
    DATEADD(day, -UNIFORM(1, 365, RANDOM()), CURRENT_DATE()),
    UNIFORM(1, 25, RANDOM()),
    UNIFORM(0, 10, RANDOM()) > 3
FROM TABLE(GENERATOR(ROWCOUNT => 2000));

SELECT 'Loaded 2000 HCP-patient relationships' as status;

-- Commit all changes
COMMIT;

SELECT '
================================================================================
✓ DEMO DATA LOADED SUCCESSFULLY
================================================================================
Organizations:  50
HCPs:           100
Patients:       1,000
Claims:         5,000 (approx 500 with target diagnosis)
Prescriptions:  3,000
Relationships:  2,000

NEXT STEP: Run @03_ml_pipeline.sql
================================================================================
' as summary;

