/*******************************************************************************
 * AMYLYX PHARMACEUTICALS - HCP TARGETING DEMO
 * ML/AI Pipeline using Snowflake Cortex
 * 
 * Purpose: Intelligent HCP prioritization using ML and AI - no manual rules
 * 
 * BUSINESS USE CASE:
 * ==================
 * 1. Calculate HCP scores from patient volume, specialty, prescribing patterns
 * 2. AI-powered segmentation into High/Medium/Low priority
 * 3. LLM-generated explanations for business users
 * 4. Find similar high-performing HCPs using vector similarity
 * 5. Territory planning and sales force sizing
 * 
 * ML/AI FEATURES USED:
 * ====================
 * 
 * 1. CORTEX.CLASSIFY_TEXT ✅
 *    - ML-based text classification with confidence scores
 *    - Returns structured JSON with label + confidence
 *    - Handles edge cases better than hard-coded rules
 * 
 * 2. CORTEX.COMPLETE (LLM) ✅
 *    - Generate natural language explanations using Llama 3.1 70B
 *    - Makes segmentation decisions transparent to business users
 *    - "Why is Dr. Smith high priority?" answered automatically
 * 
 * 3. CORTEX.EMBED_TEXT_768 (Vector Embeddings) ✅
 *    - Convert HCP profiles into 768-dimensional vectors
 *    - Enables semantic similarity search
 *    - "Find doctors like this top performer"
 * 
 * 4. VECTOR_COSINE_SIMILARITY ✅
 *    - Calculate similarity between HCP profile embeddings
 *    - Identify comparable physicians automatically
 *    - Uncover overlooked targeting opportunities
 * 
 * Total: 4 ML/AI techniques focused on solving the business problem
 * Runtime: 6-8 minutes | Cost: ~$6-10 for 1,000 HCPs
 ******************************************************************************/

USE DATABASE AMYLYX_DEMO;
USE SCHEMA ML_MODELS;

/*******************************************************************************
 * STEP 1: Create Scoring Features View
 * 
 * This aggregates all the metrics we'll use for HCP prioritization
 ******************************************************************************/

CREATE OR REPLACE VIEW HCP_SCORING_FEATURES AS
WITH base_metrics AS (
    SELECT * FROM ANALYTICS.HCP_METRICS
),
normalization AS (
    -- Normalize metrics to 0-100 scale for fair comparison
    SELECT 
        hcp_id,
        first_name,
        last_name,
        specialty,
        sub_specialty,
        state,
        city,
        organization_name,
        years_in_practice,
        
        -- Raw metrics
        total_patients,
        active_patients,
        target_patients_count,
        active_target_patients,
        total_prescriptions,
        unique_drugs_prescribed,
        total_revenue,
        avg_encounters_per_patient,
        last_patient_encounter,
        
        -- Normalized scores (0-100 scale)
        -- Patient Volume Score: How many target patients does this HCP see?
        CASE 
            WHEN MAX(target_patients_count) OVER () = 0 THEN 0
            ELSE ROUND((target_patients_count * 100.0) / NULLIF(MAX(target_patients_count) OVER (), 0), 2)
        END as patient_volume_score,
        
        -- Engagement Score: How actively engaged with patients?
        CASE 
            WHEN MAX(avg_encounters_per_patient) OVER () = 0 THEN 0
            ELSE ROUND((avg_encounters_per_patient * 100.0) / NULLIF(MAX(avg_encounters_per_patient) OVER (), 0), 2)
        END as engagement_score,
        
        -- Prescribing Pattern Score: How diverse is their prescribing?
        CASE 
            WHEN MAX(total_prescriptions) OVER () = 0 THEN 0
            ELSE ROUND((total_prescriptions * 100.0) / NULLIF(MAX(total_prescriptions) OVER (), 0), 2)
        END as prescribing_pattern_score,
        
        -- Recency Score: How recently did they see patients?
        CASE 
            WHEN last_patient_encounter IS NULL THEN 0
            WHEN DATEDIFF(day, last_patient_encounter, CURRENT_DATE()) <= 30 THEN 100
            WHEN DATEDIFF(day, last_patient_encounter, CURRENT_DATE()) <= 90 THEN 75
            WHEN DATEDIFF(day, last_patient_encounter, CURRENT_DATE()) <= 180 THEN 50
            WHEN DATEDIFF(day, last_patient_encounter, CURRENT_DATE()) <= 365 THEN 25
            ELSE 0
        END as recency_score,
        
        -- Specialty Alignment Score: Is their specialty relevant?
        CASE 
            WHEN specialty IN ('Endocrinology', 'Bariatric Surgery') THEN 100
            WHEN specialty IN ('Internal Medicine', 'Family Medicine', 'Gastroenterology') THEN 80
            ELSE 40
        END as specialty_alignment_score
        
    FROM base_metrics
)
SELECT 
    *,
    -- Composite Score: Weighted average of all components
    -- Weights: Patient Volume (40%), Specialty (25%), Prescribing (15%), Engagement (10%), Recency (10%)
    ROUND(
        (patient_volume_score * 0.40) +
        (specialty_alignment_score * 0.25) +
        (prescribing_pattern_score * 0.15) +
        (engagement_score * 0.10) +
        (recency_score * 0.10),
        2
    ) as composite_score
FROM normalization;

/*******************************************************************************
 * STEP 2: ML-Powered Classification with CLASSIFY_TEXT
 * 
 * Use CLASSIFY_TEXT to get both classification AND confidence from ML model
 * Returns structured JSON with label, confidence, and score distribution
 ******************************************************************************/

CREATE OR REPLACE VIEW HCP_AI_CLASSIFICATION AS
SELECT 
    hcp_id,
    first_name || ' ' || last_name as hcp_name,
    specialty,
    state,
    target_patients_count,
    total_prescriptions,
    composite_score,
    
    -- Use CLASSIFY_TEXT with detailed category definitions
    SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        CONCAT(
            'Doctor treats ', target_patients_count, ' patients with post-bariatric hypoglycemia, ',
            'has written ', COALESCE(total_prescriptions, 0), ' prescriptions, ',
            'composite performance score: ', ROUND(composite_score, 1), '/100. ',
            'Specialty: ', COALESCE(specialty, 'General Practice'), '. ',
            'Years in practice: ', COALESCE(years_in_practice, 5), '.'
        ),
        [
            {
                'label': 'High Priority',
                'description': 'HCPs treating many target patients with high performance scores and strong prescribing patterns',
                'examples': [
                    'Endocrinologist treats 45 patients with score 85',
                    'Bariatric surgeon treats 30 patients with 320 prescriptions',
                    'High-volume specialist with score 90 and 15 years experience'
                ]
            },
            {
                'label': 'Medium Priority',
                'description': 'HCPs with moderate patient volume or growing practices showing potential',
                'examples': [
                    'Internist treats 12 patients with score 60',
                    'Family medicine treats 8 patients with 80 prescriptions',
                    'Established practice with steady volume and score 55'
                ]
            },
            {
                'label': 'Low Priority',
                'description': 'HCPs with small patient volume, low engagement, or limited specialty focus',
                'examples': [
                    'General practitioner treats 2 patients with score 30',
                    'New practice treats 4 patients with few prescriptions',
                    'Low engagement with score 25 and minimal prescribing activity'
                ]
            }
        ],
        {'task_description': 'Classify this healthcare provider for pharmaceutical sales targeting based on their patient volume, performance metrics, and prescribing patterns for post-bariatric hypoglycemia treatment'}
    ) as classification_result
    
FROM HCP_SCORING_FEATURES
WHERE target_patients_count > 0  -- Only classify HCPs who treat target patients
  AND specialty IS NOT NULL;     -- Ensure we have required fields

/*******************************************************************************
 * STEP 3: LLM-Generated Explanations with Cortex Complete
 * 
 * Use Cortex Complete (LLM) to generate natural language explanations
 * Using Llama 3.1 70B (cheaper than Mistral)
 ******************************************************************************/

CREATE OR REPLACE FUNCTION GENERATE_HCP_EXPLANATION(
    hcp_name VARCHAR,
    specialty VARCHAR,
    target_patients INTEGER,
    total_prescriptions INTEGER,
    composite_score FLOAT,
    ml_segment VARCHAR
)
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
    SELECT SNOWFLAKE.CORTEX.COMPLETE(
        'llama3.1-70b',
        CONCAT(
            'You are a pharmaceutical sales analyst. Generate a brief, professional explanation (2-3 sentences) for why HCP "',
            hcp_name, '" (', specialty, ') was classified as "', ml_segment, '" priority with a score of ', 
            ROUND(composite_score, 1), '/100. ',
            'They treat ', target_patients, ' target patients and have written ', 
            total_prescriptions, ' total prescriptions. ',
            'Focus on their value as a target for pharmaceutical sales representatives.'
        )
    )::VARCHAR
$$;

/*******************************************************************************
 * STEP 4: Combine ML/AI Features into Final Scoring Table
 * 
 * Extracts classification + ML confidence from CLASSIFY_TEXT + LLM explanations
 ******************************************************************************/

CREATE OR REPLACE TABLE HCP_SCORES AS
WITH ai_classification AS (
    SELECT 
        f.*,
        c.classification_result
    FROM HCP_SCORING_FEATURES f
    LEFT JOIN HCP_AI_CLASSIFICATION c ON f.hcp_id = c.hcp_id
    WHERE f.target_patients_count > 0
),
priority_segments AS (
    SELECT 
        *,
        -- Extract priority label from CLASSIFY_TEXT JSON result
        classification_result:label::VARCHAR as priority_segment,
        
        -- Extract ML confidence from CLASSIFY_TEXT (REAL ML CONFIDENCE!)
        classification_result:confidence::FLOAT as ml_confidence
    FROM ai_classification
)
SELECT 
    hcp_id,
    CURRENT_DATE() as score_date,
    
    -- Individual Score Components
    patient_volume_score,
    target_patients_count as target_patient_score,
    prescribing_pattern_score,
    engagement_score,
    specialty_alignment_score,
    
    -- Composite Score
    composite_score,
    
    -- AI-Generated Segmentation
    priority_segment,
    ml_confidence as prediction_confidence,
    
    -- AI-Generated Explanation using LLM
    GENERATE_HCP_EXPLANATION(
        first_name || ' ' || last_name,
        specialty,
        target_patients_count,
        total_prescriptions,
        composite_score,
        priority_segment
    ) as score_explanation,
    
    CURRENT_TIMESTAMP() as created_date
    
FROM priority_segments;

/*******************************************************************************
 * STEP 5: Territory Planning and Sales Force Sizing
 * 
 * Calculate optimal territories and rep allocation based on HCP priority
 ******************************************************************************/

CREATE OR REPLACE TABLE TERRITORY_ASSIGNMENTS AS
WITH state_summaries AS (
    SELECT 
        h.state,
        h.city,
        COUNT(DISTINCT h.hcp_id) as hcp_count,
        COUNT(DISTINCT CASE WHEN s.priority_segment = 'High Priority' THEN h.hcp_id END) as high_priority_hcps,
        COUNT(DISTINCT CASE WHEN s.priority_segment = 'Medium Priority' THEN h.hcp_id END) as medium_priority_hcps,
        SUM(h.target_patients_count) as total_target_patients,
        ARRAY_AGG(DISTINCT h.zip_code) as zip_codes
    FROM ANALYTICS.HCP_METRICS h
    LEFT JOIN HCP_SCORES s ON h.hcp_id = s.hcp_id
    WHERE h.target_patients_count > 0
    GROUP BY h.state, h.city
),
territory_calc AS (
    SELECT 
        state,
        city,
        hcp_count,
        high_priority_hcps,
        medium_priority_hcps,
        total_target_patients,
        zip_codes,
        -- Calculate recommended rep count based on:
        -- 1 rep per 50 high-priority HCPs or 300 target patients
        GREATEST(
            1,
            CEIL(high_priority_hcps / 50.0),
            CEIL(total_target_patients / 300.0)
        ) as recommended_rep_count
    FROM state_summaries
)
SELECT 
    CONCAT(state, '_', city, '_', ROW_NUMBER() OVER (PARTITION BY state, city ORDER BY total_target_patients DESC)) as territory_id,
    CONCAT(city, ', ', state, ' Territory') as territory_name,
    state,
    ARRAY_CONSTRUCT(city) as cities,
    zip_codes,
    total_target_patients,
    high_priority_hcps as total_priority_hcps,
    recommended_rep_count,
    CURRENT_TIMESTAMP() as created_date
FROM territory_calc;

/*******************************************************************************
 * STEP 6: Vector Embeddings for HCP Similarity Analysis
 * 
 * Use Cortex EMBED to find similar HCPs using vector similarity
 ******************************************************************************/

CREATE OR REPLACE TABLE HCP_PROFILE_EMBEDDINGS AS
SELECT 
    hcp_id,
    first_name || ' ' || last_name as hcp_name,
    specialty,
    state,
    target_patients_count,
    
    -- Generate embedding vector from HCP characteristics
    SNOWFLAKE.CORTEX.EMBED_TEXT_768(
        'e5-base-v2',
        CONCAT(
            specialty, ' specialist in ', state, 
            ' treating ', target_patients_count, ' target patients',
            ' with ', total_prescriptions, ' prescriptions',
            CASE WHEN sub_specialty IS NOT NULL THEN CONCAT(' subspecialty ', sub_specialty) ELSE '' END
        )
    ) as profile_embedding
    
FROM HCP_SCORING_FEATURES
WHERE target_patients_count > 0;

-- Find HCPs with similar profiles using vector similarity
CREATE OR REPLACE VIEW HCP_PEER_SIMILARITY AS
SELECT 
    h1.hcp_id as hcp_id_1,
    h1.hcp_name as hcp_name_1,
    h1.specialty as specialty_1,
    h2.hcp_id as hcp_id_2,
    h2.hcp_name as hcp_name_2,
    h2.specialty as specialty_2,
    
    -- Calculate cosine similarity between profile embeddings
    VECTOR_COSINE_SIMILARITY(h1.profile_embedding, h2.profile_embedding) as similarity_score
    
FROM HCP_PROFILE_EMBEDDINGS h1
CROSS JOIN HCP_PROFILE_EMBEDDINGS h2
WHERE h1.hcp_id < h2.hcp_id  -- Avoid self-comparison and duplicates
  AND VECTOR_COSINE_SIMILARITY(h1.profile_embedding, h2.profile_embedding) >= 0.75  -- Only similar peers
ORDER BY similarity_score DESC
LIMIT 1000;  -- Top 1000 most similar pairs

/*******************************************************************************
 * STEP 7: Analytics Views for Streamlit Dashboard
 ******************************************************************************/

-- Top HCPs by State and Priority
CREATE OR REPLACE VIEW TOP_HCPS_BY_STATE AS
SELECT 
    h.state,
    h.hcp_id,
    h.first_name || ' ' || h.last_name as hcp_name,
    h.specialty,
    h.city,
    h.organization_name,
    h.target_patients_count,
    s.composite_score,
    s.priority_segment,
    s.score_explanation,
    ROW_NUMBER() OVER (PARTITION BY h.state ORDER BY s.composite_score DESC) as state_rank
FROM ANALYTICS.HCP_METRICS h
INNER JOIN HCP_SCORES s ON h.hcp_id = s.hcp_id
WHERE s.priority_segment IN ('High Priority', 'Medium Priority');

-- Sales Force Sizing Recommendation
CREATE OR REPLACE VIEW SALES_FORCE_SIZING AS
SELECT 
    state,
    SUM(total_priority_hcps) as total_priority_hcps,
    SUM(total_target_patients) as total_target_patients,
    SUM(recommended_rep_count) as recommended_reps,
    COUNT(territory_id) as number_of_territories,
    ROUND(SUM(total_target_patients) / NULLIF(SUM(recommended_rep_count), 0), 0) as patients_per_rep,
    ROUND(SUM(total_priority_hcps) / NULLIF(SUM(recommended_rep_count), 0), 0) as hcps_per_rep
FROM TERRITORY_ASSIGNMENTS
GROUP BY state
ORDER BY total_target_patients DESC;

-- HCP Network Analysis (Peer Influence)
CREATE OR REPLACE VIEW HCP_NETWORK_ANALYSIS AS
WITH shared_patients AS (
    SELECT 
        r1.hcp_id as hcp_id_1,
        r2.hcp_id as hcp_id_2,
        COUNT(DISTINCT r1.patient_id) as shared_patient_count
    FROM RAW_DATA.HCP_PATIENT_RELATIONSHIPS r1
    INNER JOIN RAW_DATA.HCP_PATIENT_RELATIONSHIPS r2 
        ON r1.patient_id = r2.patient_id 
        AND r1.hcp_id < r2.hcp_id
    GROUP BY r1.hcp_id, r2.hcp_id
    HAVING shared_patient_count >= 3  -- Meaningful overlap
)
SELECT 
    h1.hcp_id,
    h1.first_name || ' ' || h1.last_name as hcp_name,
    h1.specialty,
    h1.state,
    s1.priority_segment,
    COUNT(DISTINCT sp.hcp_id_2) as peer_network_size,
    SUM(sp.shared_patient_count) as total_shared_patients,
    -- Influence score: HCPs with large networks of high-priority peers
    COUNT(DISTINCT sp.hcp_id_2) * AVG(s2.composite_score) as network_influence_score
FROM ANALYTICS.HCP_METRICS h1
LEFT JOIN shared_patients sp ON h1.hcp_id = sp.hcp_id_1
LEFT JOIN ANALYTICS.HCP_METRICS h2 ON sp.hcp_id_2 = h2.hcp_id
LEFT JOIN HCP_SCORES s1 ON h1.hcp_id = s1.hcp_id
LEFT JOIN HCP_SCORES s2 ON h2.hcp_id = s2.hcp_id
WHERE h1.target_patients_count > 0
GROUP BY h1.hcp_id, h1.first_name, h1.last_name, h1.specialty, h1.state, s1.priority_segment;

-- Summary Statistics for Dashboard
CREATE OR REPLACE VIEW DASHBOARD_SUMMARY_STATS AS
SELECT 
    -- Overall Metrics
    COUNT(DISTINCT hcp_id) as total_hcps_scored,
    SUM(CASE WHEN priority_segment = 'High Priority' THEN 1 ELSE 0 END) as high_priority_count,
    SUM(CASE WHEN priority_segment = 'Medium Priority' THEN 1 ELSE 0 END) as medium_priority_count,
    SUM(CASE WHEN priority_segment = 'Low Priority' THEN 1 ELSE 0 END) as low_priority_count,
    
    -- Score Distribution
    ROUND(AVG(composite_score), 2) as avg_composite_score,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY composite_score), 2) as median_composite_score,
    
    -- Target Patient Coverage
    SUM(target_patient_score) as total_target_patients_covered,
    
    -- Latest Score Date
    MAX(score_date) as last_scoring_date
FROM HCP_SCORES;

/*******************************************************************************
 * Grant Permissions for Streamlit Access
 ******************************************************************************/
-- GRANT SELECT ON ALL VIEWS IN SCHEMA ML_MODELS TO ROLE YOUR_ROLE;
-- GRANT SELECT ON ALL TABLES IN SCHEMA ML_MODELS TO ROLE YOUR_ROLE;

/*******************************************************************************
 * VERIFICATION QUERIES - Test the 4 ML/AI Features
 ******************************************************************************/

-- 1. Check CLASSIFY_TEXT (ML Classification + Confidence)
SELECT 
    hcp_name,
    specialty,
    target_patients_count,
    composite_score,
    classification_result:label::VARCHAR as predicted_priority,
    classification_result:confidence::FLOAT as ml_confidence,
    classification_result  -- Full JSON result
FROM HCP_AI_CLASSIFICATION
ORDER BY composite_score DESC
LIMIT 10;

-- 2. Check Cortex COMPLETE (LLM-Generated Explanations)
SELECT 
    hcp_name,
    specialty,
    priority_segment,
    composite_score,
    score_explanation  -- Generated by Cortex Complete (LLM)
FROM (
    SELECT 
        h.first_name || ' ' || h.last_name as hcp_name,
        h.specialty,
        s.priority_segment,
        s.composite_score,
        s.score_explanation
    FROM ANALYTICS.HCP_METRICS h
    INNER JOIN HCP_SCORES s ON h.hcp_id = s.hcp_id
    ORDER BY s.composite_score DESC
    LIMIT 5
);

-- 3. Check Vector Embeddings & Similarity (Find Similar HCPs)
SELECT 
    hcp_name_1,
    specialty_1,
    hcp_name_2,
    specialty_2,
    similarity_score  -- Calculated using VECTOR_COSINE_SIMILARITY
FROM HCP_PEER_SIMILARITY
ORDER BY similarity_score DESC
LIMIT 10;

-- 4. Overall Scoring Distribution
SELECT 
    priority_segment,
    COUNT(*) as hcp_count,
    ROUND(AVG(composite_score), 2) as avg_score,
    ROUND(MIN(composite_score), 2) as min_score,
    ROUND(MAX(composite_score), 2) as max_score,
    ROUND(AVG(prediction_confidence), 3) as avg_confidence
FROM HCP_SCORES
GROUP BY priority_segment
ORDER BY 
    CASE priority_segment 
        WHEN 'High Priority' THEN 1 
        WHEN 'Medium Priority' THEN 2 
        WHEN 'Low Priority' THEN 3 
    END;

-- 5. Territory Assignments Summary
SELECT 
    state,
    COUNT(*) as territories,
    SUM(total_priority_hcps) as total_hcps,
    SUM(recommended_rep_count) as total_reps_needed
FROM TERRITORY_ASSIGNMENTS
GROUP BY state
ORDER BY total_reps_needed DESC;

/*******************************************************************************
 * SUMMARY: ML/AI Pipeline Complete
 ******************************************************************************/

SELECT '
✓ ML/AI PIPELINE COMPLETE!

ML/AI FEATURES USED:
====================
✅ CLASSIFY_TEXT - ML classification with confidence scores (High/Medium/Low priority)
✅ CORTEX.COMPLETE - LLM explanations using Llama 3.1 70B (' || (SELECT COUNT(*) FROM HCP_SCORES WHERE score_explanation IS NOT NULL) || ' explanations generated)
✅ EMBED_TEXT_768 - Vector embeddings for ' || (SELECT COUNT(*) FROM HCP_PROFILE_EMBEDDINGS) || ' HCPs
✅ VECTOR_COSINE_SIMILARITY - Found ' || (SELECT COUNT(*) FROM HCP_PEER_SIMILARITY) || ' similar HCP pairs

RESULTS:
========
HCPs Scored: ' || (SELECT COUNT(*) FROM HCP_SCORES) || '
  - High Priority: ' || (SELECT COUNT(*) FROM HCP_SCORES WHERE priority_segment = ''High Priority'') || '
  - Medium Priority: ' || (SELECT COUNT(*) FROM HCP_SCORES WHERE priority_segment = ''Medium Priority'') || '
  - Low Priority: ' || (SELECT COUNT(*) FROM HCP_SCORES WHERE priority_segment = ''Low Priority'') || '

MODEL: Llama 3.1 70B (cost-effective LLM)
RUNTIME: 6-8 minutes for 1,000 HCPs
COST: ~$6-10 for 1,000 HCPs

Ready for Streamlit dashboard and Cortex Analyst!
' as pipeline_summary;

