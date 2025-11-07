import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from snowflake.snowpark.context import get_active_session
import json

##################
### INIT START ###
##################
# Page configuration
st.set_page_config(
    page_title="Amylyx - HCP Targeting Platform",
    layout="wide",
    initial_sidebar_state="expanded"
)

# Custom CSS for better styling
st.markdown("""
    <style>
    .main-header {
        font-size: 2.5rem;
        font-weight: bold;
        color: #1f77b4;
        margin-bottom: 0.5rem;
    }
    .sub-header {
        font-size: 1.2rem;
        color: #666;
        margin-bottom: 2rem;
    }
    .metric-card {
        background-color: #f0f2f6;
        padding: 1rem;
        border-radius: 0.5rem;
        border-left: 4px solid #1f77b4;
    }
    .stTabs [data-baseweb="tab-list"] {
        gap: 2rem;
    }
    </style>
""", unsafe_allow_html=True)

@st.cache_resource
def get_snowflake_session():
    """Get active Snowflake session (for Snowflake Streamlit)"""
    return get_active_session()

@st.cache_data(ttl=600)
def load_summary_stats():
    """Load dashboard summary statistics"""
    session = get_snowflake_session()
    df = session.sql("SELECT * FROM ML_MODELS.DASHBOARD_SUMMARY_STATS").to_pandas()
    return df.iloc[0].to_dict()

@st.cache_data(ttl=600)
def load_hcp_scores(_session, state_filter=None, priority_filter=None):
    """Load HCP scores with optional filters"""
    query = """
        SELECT 
            h.hcp_id,
            h.first_name || ' ' || h.last_name as hcp_name,
            h.specialty,
            h.state,
            h.city,
            h.organization_name,
            h.target_patients_count,
            s.composite_score,
            s.priority_segment,
            s.patient_volume_score,
            s.specialty_alignment_score,
            s.prescribing_pattern_score,
            s.engagement_score,
            s.score_explanation
        FROM ANALYTICS.HCP_METRICS h
        INNER JOIN ML_MODELS.HCP_SCORES s ON h.hcp_id = s.hcp_id
        WHERE 1=1
    """
    
    if state_filter and len(state_filter) > 0:
        states = "', '".join(state_filter)
        query += f" AND h.state IN ('{states}')"
    
    if priority_filter and len(priority_filter) > 0:
        priorities = "', '".join(priority_filter)
        query += f" AND s.priority_segment IN ('{priorities}')"
    
    query += " ORDER BY s.composite_score DESC LIMIT 1000"
    
    df = _session.sql(query).to_pandas()
    return df

@st.cache_data(ttl=600)
def load_geographic_summary(_session):
    """Load geographic summary data"""
    df = _session.sql("SELECT * FROM ANALYTICS.GEOGRAPHIC_SUMMARY ORDER BY total_target_patients DESC").to_pandas()
    return df

@st.cache_data(ttl=600)
def load_territory_assignments(_session):
    """Load territory assignments"""
    df = _session.sql("SELECT * FROM ML_MODELS.TERRITORY_ASSIGNMENTS ORDER BY total_target_patients DESC").to_pandas()
    return df

@st.cache_data(ttl=600)
def load_sales_force_sizing(_session):
    """Load sales force sizing recommendations"""
    df = _session.sql("SELECT * FROM ML_MODELS.SALES_FORCE_SIZING").to_pandas()
    return df

@st.cache_data(ttl=600)
def load_top_hcps_by_state(_session, top_n=10):
    """Load top HCPs by state"""
    df = _session.sql(f"""
        SELECT * FROM ML_MODELS.TOP_HCPS_BY_STATE 
        WHERE state_rank <= {top_n}
        ORDER BY state, state_rank
    """).to_pandas()
    return df

##################
###  INIT END  ###
##################

def main():
    """Main application"""
    
    ######################
    ###  HEADER START  ###
    ######################
    st.markdown('<div class="main-header">Amylyx HCP Targeting Platform</div>', unsafe_allow_html=True)
    st.markdown('<div class="sub-header">Strategic HCP Identification for Post-Bariatric Hypoglycemia Treatment</div>', unsafe_allow_html=True)
    
    # Initialize Snowflake session (automatically connected in Snowflake Streamlit)
    try:
        session = get_snowflake_session()
    except Exception as e:
        st.error(f"Failed to get Snowflake session: {str(e)}")
        st.stop()
    
    # Load summary stats
    try:
        stats = load_summary_stats()
    except Exception as e:
        st.error(f"Error loading data: {str(e)}")
        st.stop()
    
    # Top-level metrics
    col1, col2, col3, col4, col5 = st.columns(5)
    
    with col1:
        st.metric(
            "Total HCPs Scored",
            f"{stats['TOTAL_HCPS_SCORED']:,}",
            help="Healthcare providers treating target patient population"
        )
    
    with col2:
        st.metric(
            "High Priority HCPs",
            f"{stats['HIGH_PRIORITY_COUNT']:,}",
            delta=f"{stats['HIGH_PRIORITY_COUNT']/stats['TOTAL_HCPS_SCORED']*100:.1f}%",
            help="HCPs with composite score ≥70 and ≥10 target patients"
        )
    
    with col3:
        st.metric(
            "Medium Priority HCPs",
            f"{stats['MEDIUM_PRIORITY_COUNT']:,}",
            delta=f"{stats['MEDIUM_PRIORITY_COUNT']/stats['TOTAL_HCPS_SCORED']*100:.1f}%",
            help="HCPs with composite score ≥50 or ≥5 target patients"
        )
    
    with col4:
        st.metric(
            "Target Patients",
            f"{int(stats['TOTAL_TARGET_PATIENTS_COVERED']):,}",
            help="Patients with post-bariatric hypoglycemia"
        )
    
    with col5:
        st.metric(
            "Avg HCP Score",
            f"{stats['AVG_COMPOSITE_SCORE']:.1f}",
            help="Average composite priority score (0-100)"
        )
    
    st.divider()
    
    # Main tabs
    tab1, tab2, tab3, tab4, tab5, tab6 = st.tabs([
        "HCP Targeting",
        "Geographic Analysis",
        "Territory Planning",
        "Sales Force Sizing",
        "HCP Search",
        "Find Similar HCPs"
    ])
    ######################
    ###  HEADER END    ###
    ######################
    
    #####################
    ###  TAB 1 START  ###
    #####################
    with tab1:
        st.header("HCP Targeting & Prioritization")
        
        # Filters
        col1, col2 = st.columns([1, 1])
        
        with col1:
            state_filter = st.multiselect(
                "Filter by State",
                options=['MA', 'NY', 'PA', 'NJ', 'CT', 'RI', 'NH', 'VT', 'ME'],
                default=[],
                help="Select one or more states"
            )
        
        with col2:
            priority_filter = st.multiselect(
                "Filter by Priority",
                options=['High Priority', 'Medium Priority', 'Low Priority'],
                default=['High Priority', 'Medium Priority'],
                help="Select priority segments"
            )
        
        # Load filtered data
        hcp_df = load_hcp_scores(session, state_filter, priority_filter)
        
        if len(hcp_df) == 0:
            st.warning("No HCPs match the selected filters.")
        else:
            # Priority distribution
            col1, col2 = st.columns([2, 1])
            
            with col1:
                # Score distribution by priority segment
                fig = px.box(
                    hcp_df,
                    x='PRIORITY_SEGMENT',
                    y='COMPOSITE_SCORE',
                    color='PRIORITY_SEGMENT',
                    title='Score Distribution by Priority Segment',
                    labels={'COMPOSITE_SCORE': 'Composite Score', 'PRIORITY_SEGMENT': 'Priority Segment'},
                    color_discrete_map={'High Priority': '#2ecc71', 'Medium Priority': '#f39c12', 'Low Priority': '#e74c3c'}
                )
                fig.update_layout(showlegend=False)
                st.plotly_chart(fig, use_container_width=True)
            
            with col2:
                # Priority segment pie chart
                priority_counts = hcp_df['PRIORITY_SEGMENT'].value_counts().reset_index()
                priority_counts.columns = ['Priority', 'Count']
                
                fig = px.pie(
                    priority_counts,
                    names='Priority',
                    values='Count',
                    title='HCP Distribution',
                    color='Priority',
                    color_discrete_map={'High Priority': '#2ecc71', 'Medium Priority': '#f39c12', 'Low Priority': '#e74c3c'}
                )
                st.plotly_chart(fig, use_container_width=True)
            
            # Specialty analysis
            st.subheader("HCPs by Specialty")
            specialty_df = hcp_df.groupby(['SPECIALTY', 'PRIORITY_SEGMENT']).size().reset_index(name='count')
            
            fig = px.bar(
                specialty_df,
                x='SPECIALTY',
                y='count',
                color='PRIORITY_SEGMENT',
                title='HCP Count by Specialty and Priority',
                labels={'count': 'Number of HCPs', 'SPECIALTY': 'Specialty'},
                color_discrete_map={'High Priority': '#2ecc71', 'Medium Priority': '#f39c12', 'Low Priority': '#e74c3c'}
            )
            fig.update_layout(xaxis_tickangle=-45)
            st.plotly_chart(fig, use_container_width=True)
            
            # Top HCPs table
            st.subheader(f"Top {min(50, len(hcp_df))} HCPs")
            
            display_df = hcp_df[['HCP_NAME', 'SPECIALTY', 'CITY', 'STATE', 'TARGET_PATIENTS_COUNT', 
                                   'COMPOSITE_SCORE', 'PRIORITY_SEGMENT']].head(50)
            display_df.columns = ['HCP Name', 'Specialty', 'City', 'State', 'Target Patients', 
                                   'Score', 'Priority']
            
            # Apply styling
            def highlight_priority(row):
                if row['Priority'] == 'High Priority':
                    return ['background-color: #d4edda'] * len(row)
                elif row['Priority'] == 'Medium Priority':
                    return ['background-color: #fff3cd'] * len(row)
                else:
                    return [''] * len(row)
            
            st.dataframe(
                display_df.style.apply(highlight_priority, axis=1),
                use_container_width=True,
                height=400
            )
    #####################
    ###  TAB 1 END    ###
    #####################
    
    #####################
    ###  TAB 2 START  ###
    #####################
    with tab2:
        st.header("Geographic Distribution")
        
        geo_df = load_geographic_summary(session)
        
        col1, col2 = st.columns([1, 1])
        
        with col1:
            # Target patients by state
            fig = px.bar(
                geo_df,
                x='STATE',
                y='TOTAL_TARGET_PATIENTS',
                title='Target Patients by State',
                labels={'TOTAL_TARGET_PATIENTS': 'Number of Patients', 'STATE': 'State'},
                color='TOTAL_TARGET_PATIENTS',
                color_continuous_scale='Blues'
            )
            st.plotly_chart(fig, use_container_width=True)
        
        with col2:
            # HCPs by state
            fig = px.bar(
                geo_df,
                x='STATE',
                y='TOTAL_HCPS',
                title='HCPs Treating Target Patients by State',
                labels={'TOTAL_HCPS': 'Number of HCPs', 'STATE': 'State'},
                color='TOTAL_HCPS',
                color_continuous_scale='Greens'
            )
            st.plotly_chart(fig, use_container_width=True)
        
        # Patients per HCP ratio
        st.subheader("HCP Coverage Metrics by State")
        fig = px.scatter(
            geo_df,
            x='TOTAL_HCPS',
            y='TOTAL_TARGET_PATIENTS',
            size='ACTIVE_TARGET_PATIENTS',
            hover_data=['STATE', 'AVG_TARGET_PATIENTS_PER_HCP'],
            title='HCP vs Patient Distribution (size = active patients)',
            labels={
                'TOTAL_HCPS': 'Total HCPs',
                'TOTAL_TARGET_PATIENTS': 'Total Target Patients'
            },
            text='STATE'
        )
        fig.update_traces(textposition='top center')
        st.plotly_chart(fig, use_container_width=True)
        
        # State summary table
        st.subheader("State-Level Summary")
        display_geo = geo_df.copy()
        display_geo.columns = ['State', 'Total HCPs', 'Total Target Patients', 
                               'Active Target Patients', 'Avg Patients per HCP', 'Patient/HCP Ratio']
        st.dataframe(display_geo, use_container_width=True)
    #####################
    ###  TAB 2 END    ###
    #####################
    
    #####################
    ###  TAB 3 START  ###
    #####################
    with tab3:
        st.header("Territory Planning & Optimization")
        
        territory_df = load_territory_assignments(session)
        
        # Overall territory summary
        col1, col2, col3 = st.columns(3)
        
        with col1:
            st.metric("Total Territories", len(territory_df))
        
        with col2:
            st.metric("Recommended Sales Reps", int(territory_df['RECOMMENDED_REP_COUNT'].sum()))
        
        with col3:
            avg_patients_per_rep = territory_df['TOTAL_TARGET_PATIENTS'].sum() / territory_df['RECOMMENDED_REP_COUNT'].sum()
            st.metric("Avg Patients per Rep", f"{avg_patients_per_rep:.0f}")
        
        # Territory details
        col1, col2 = st.columns([1, 1])
        
        with col1:
            # Territories by state
            state_territories = territory_df.groupby('STATE').agg({
                'TERRITORY_ID': 'count',
                'RECOMMENDED_REP_COUNT': 'sum',
                'TOTAL_TARGET_PATIENTS': 'sum'
            }).reset_index()
            state_territories.columns = ['State', 'Territories', 'Reps Needed', 'Target Patients']
            
            fig = px.bar(
                state_territories,
                x='State',
                y='Reps Needed',
                title='Recommended Sales Reps by State',
                labels={'Reps Needed': 'Number of Sales Reps'},
                color='Reps Needed',
                color_continuous_scale='Viridis'
            )
            st.plotly_chart(fig, use_container_width=True)
        
        with col2:
            # Target patients per territory
            fig = px.histogram(
                territory_df,
                x='TOTAL_TARGET_PATIENTS',
                nbins=20,
                title='Distribution of Target Patients per Territory',
                labels={'TOTAL_TARGET_PATIENTS': 'Target Patients per Territory'}
            )
            st.plotly_chart(fig, use_container_width=True)
        
        # Territory list
        st.subheader("Territory Details")
        
        # State filter for territories
        selected_state = st.selectbox(
            "Select State to View Territories",
            options=['All'] + sorted(territory_df['STATE'].unique().tolist())
        )
        
        if selected_state != 'All':
            territory_display = territory_df[territory_df['STATE'] == selected_state]
        else:
            territory_display = territory_df
        
        display_territories = territory_display[['TERRITORY_NAME', 'STATE', 'TOTAL_TARGET_PATIENTS', 
                                                   'TOTAL_PRIORITY_HCPS', 'RECOMMENDED_REP_COUNT']].copy()
        display_territories.columns = ['Territory', 'State', 'Target Patients', 'Priority HCPs', 'Reps Needed']
        
        st.dataframe(display_territories, use_container_width=True, height=400)
    #####################
    ###  TAB 3 END    ###
    #####################
    
    #####################
    ###  TAB 4 START  ###
    #####################
    with tab4:
        st.header("Sales Force Sizing Calculator")
        
        sales_force_df = load_sales_force_sizing(session)
        
        # Summary metrics
        total_reps = int(sales_force_df['RECOMMENDED_REPS'].sum())
        total_hcps = int(sales_force_df['TOTAL_PRIORITY_HCPS'].sum())
        total_patients = int(sales_force_df['TOTAL_TARGET_PATIENTS'].sum())
        
        col1, col2, col3, col4 = st.columns(4)
        
        with col1:
            st.metric("Recommended Total Reps", total_reps)
        
        with col2:
            st.metric("Total Priority HCPs", f"{total_hcps:,}")
        
        with col3:
            st.metric("HCPs per Rep", f"{total_hcps/total_reps:.1f}")
        
        with col4:
            st.metric("Patients per Rep", f"{total_patients/total_reps:.0f}")
        
        # State breakdown
        st.subheader("Sales Force Allocation by State")
        
        fig = go.Figure()
        
        fig.add_trace(go.Bar(
            name='Priority HCPs',
            x=sales_force_df['STATE'],
            y=sales_force_df['TOTAL_PRIORITY_HCPS'],
            yaxis='y',
            offsetgroup=1
        ))
        
        fig.add_trace(go.Bar(
            name='Recommended Reps',
            x=sales_force_df['STATE'],
            y=sales_force_df['RECOMMENDED_REPS'],
            yaxis='y2',
            offsetgroup=2
        ))
        
        fig.update_layout(
            title='HCPs vs Recommended Reps by State',
            xaxis=dict(title='State'),
            yaxis=dict(title='Priority HCPs', side='left'),
            yaxis2=dict(title='Recommended Reps', overlaying='y', side='right'),
            barmode='group',
            hovermode='x unified'
        )
        
        st.plotly_chart(fig, use_container_width=True)
        
        # Interactive calculator
        st.subheader("Custom Sizing Calculator")
        
        col1, col2 = st.columns(2)
        
        with col1:
            hcps_per_rep_target = st.slider(
                "Target HCPs per Rep",
                min_value=10,
                max_value=100,
                value=50,
                step=5,
                help="Adjust the number of priority HCPs each rep should cover"
            )
        
        with col2:
            patients_per_rep_target = st.slider(
                "Target Patients per Rep",
                min_value=50,
                max_value=500,
                value=300,
                step=25,
                help="Adjust the number of target patients each rep should cover"
            )
        
        # Calculate custom sizing
        custom_reps_by_hcps = total_hcps / hcps_per_rep_target
        custom_reps_by_patients = total_patients / patients_per_rep_target
        custom_reps_recommended = max(custom_reps_by_hcps, custom_reps_by_patients)
        
        col1, col2, col3 = st.columns(3)
        
        with col1:
            st.metric("Reps (by HCP coverage)", f"{custom_reps_by_hcps:.0f}")
        
        with col2:
            st.metric("Reps (by Patient coverage)", f"{custom_reps_by_patients:.0f}")
        
        with col3:
            st.metric("Recommended Total", f"{custom_reps_recommended:.0f}", 
                     delta=f"{custom_reps_recommended - total_reps:+.0f} vs model")
        
        # Detailed state table
        st.subheader("State-Level Sales Force Recommendations")
        display_sf = sales_force_df.copy()
        display_sf.columns = ['State', 'Priority HCPs', 'Target Patients', 'Recommended Reps', 
                              'Territories', 'Patients/Rep', 'HCPs/Rep']
        st.dataframe(display_sf, use_container_width=True)
    #####################
    ###  TAB 4 END    ###
    #####################
    
    #####################
    ###  TAB 5 START  ###
    #####################
    with tab5:
        st.header("HCP Search & Discovery")
        
        st.info("Search for specific HCPs by name, specialty, location, or characteristics")
        
        # Search filters
        col1, col2, col3 = st.columns(3)
        
        with col1:
            search_name = st.text_input("HCP Name", placeholder="e.g., Smith")
        
        with col2:
            search_specialty = st.selectbox(
                "Specialty",
                options=['All'] + sorted(['Endocrinology', 'Bariatric Surgery', 'Internal Medicine', 
                                         'Family Medicine', 'Gastroenterology'])
            )
        
        with col3:
            search_state = st.selectbox(
                "State",
                options=['All'] + ['MA', 'NY', 'PA', 'NJ', 'CT', 'RI', 'NH', 'VT', 'ME']
            )
        
        col1, col2 = st.columns(2)
        
        with col1:
            min_patients = st.number_input("Min Target Patients", min_value=0, value=5, step=1)
        
        with col2:
            min_score = st.slider("Min Composite Score", min_value=0, max_value=100, value=50)
        
        if st.button("Search HCPs", type="primary"):
            # Build search query
            query = f"""
                SELECT 
                    h.hcp_id,
                    h.first_name || ' ' || h.last_name as hcp_name,
                    h.specialty,
                    h.city,
                    h.state,
                    h.organization_name,
                    h.target_patients_count,
                    s.composite_score,
                    s.priority_segment,
                    s.score_explanation
                FROM ANALYTICS.HCP_METRICS h
                INNER JOIN ML_MODELS.HCP_SCORES s ON h.hcp_id = s.hcp_id
                WHERE h.target_patients_count >= {min_patients}
                AND s.composite_score >= {min_score}
            """
            
            if search_name:
                query += f" AND LOWER(h.first_name || ' ' || h.last_name) LIKE LOWER('%{search_name}%')"
            
            if search_specialty != 'All':
                query += f" AND h.specialty = '{search_specialty}'"
            
            if search_state != 'All':
                query += f" AND h.state = '{search_state}'"
            
            query += " ORDER BY s.composite_score DESC LIMIT 100"
            
            # Execute search
            search_results = session.sql(query).to_pandas()
            
            if len(search_results) == 0:
                st.warning("No HCPs found matching your search criteria.")
            else:
                st.success(f"Found {len(search_results)} HCPs matching your criteria")
                
                # Display results
                for idx, row in search_results.iterrows():
                    with st.expander(f"Dr. {row['HCP_NAME']} - {row['SPECIALTY']} ({row['PRIORITY_SEGMENT']} Priority)"):
                        col1, col2 = st.columns([2, 1])
                        
                        with col1:
                            st.write(f"**Location:** {row['CITY']}, {row['STATE']}")
                            st.write(f"**Organization:** {row['ORGANIZATION_NAME']}")
                            st.write(f"**Target Patients:** {row['TARGET_PATIENTS_COUNT']}")
                            st.write(f"**Composite Score:** {row['COMPOSITE_SCORE']:.1f}/100")
                            
                            if row['SCORE_EXPLANATION']:
                                st.write("**AI Analysis:**")
                                st.write(row['SCORE_EXPLANATION'])
                        
                        with col2:
                            # Priority badge
                            priority_color = {
                                'High Priority': '#2ecc71',
                                'Medium Priority': '#f39c12',
                                'Low Priority': '#e74c3c'
                            }
                            st.markdown(
                                f'<div style="background-color: {priority_color[row["PRIORITY_SEGMENT"]]}; '
                                f'color: white; padding: 10px; border-radius: 5px; text-align: center; '
                                f'font-weight: bold; font-size: 1.2rem;">{row["PRIORITY_SEGMENT"]}</div>',
                                unsafe_allow_html=True
                            )
    #####################
    ###  TAB 5 END    ###
    #####################
    
    #####################
    ###  TAB 6 START  ###
    #####################
    with tab6:
        st.header("Find Similar HCPs Using AI Vector Search")
        
        st.info("""
            **Use Case:** "This HCP is a top performer - find me more doctors like them!"
            
            Uses **Snowflake Cortex Vector Embeddings** to find semantically similar HCPs based on:
            - Specialty and practice characteristics
            - Patient volume and prescribing patterns
            - Geographic and organizational factors
        """)
        
        # Select a reference HCP
        col1, col2 = st.columns([2, 1])
        
        with col1:
            # Load top HCPs for selection
            top_hcps = load_hcp_scores(session, state_filter=None, priority_filter=['High Priority'])
            
            if len(top_hcps) == 0:
                st.warning("No high-priority HCPs available for similarity search.")
            else:
                # Create selection dropdown
                hcp_options = {
                    f"Dr. {row['HCP_NAME']} - {row['SPECIALTY']} ({row['CITY']}, {row['STATE']}) - Score: {row['COMPOSITE_SCORE']:.1f}": row['HCP_ID']
                    for _, row in top_hcps.head(50).iterrows()
                }
                
                selected_hcp_display = st.selectbox(
                    "Select a high-performing HCP to find similar doctors:",
                    options=list(hcp_options.keys()),
                    help="Choose an HCP to use as the reference for similarity search"
                )
                
                selected_hcp_id = hcp_options[selected_hcp_display]
        
        with col2:
            num_similar = st.slider(
                "Number of similar HCPs to find",
                min_value=5,
                max_value=20,
                value=10,
                step=1
            )
        
        if st.button("Find Similar HCPs", type="primary"):
            with st.spinner("Searching for similar HCPs using vector embeddings..."):
                # Query for similar HCPs using vector cosine similarity
                similar_query = f"""
                    WITH reference_hcp AS (
                        SELECT 
                            hcp_id,
                            hcp_name,
                            specialty,
                            state,
                            target_patients_count,
                            profile_embedding
                        FROM ML_MODELS.HCP_PROFILE_EMBEDDINGS
                        WHERE hcp_id = '{selected_hcp_id}'
                    )
                    SELECT 
                        e.hcp_id,
                        e.hcp_name,
                        e.specialty,
                        e.state,
                        e.target_patients_count,
                        h.city,
                        h.organization_name,
                        s.composite_score,
                        s.priority_segment,
                        VECTOR_COSINE_SIMILARITY(e.profile_embedding, r.profile_embedding) as similarity_score
                    FROM ML_MODELS.HCP_PROFILE_EMBEDDINGS e
                    CROSS JOIN reference_hcp r
                    LEFT JOIN ANALYTICS.HCP_METRICS h ON e.hcp_id = h.hcp_id
                    LEFT JOIN ML_MODELS.HCP_SCORES s ON e.hcp_id = s.hcp_id
                    WHERE e.hcp_id != '{selected_hcp_id}'
                    ORDER BY similarity_score DESC
                    LIMIT {num_similar}
                """
                
                similar_hcps = session.sql(similar_query).to_pandas()
                
                if len(similar_hcps) == 0:
                    st.warning("No similar HCPs found.")
                else:
                    # Get reference HCP details
                    ref_hcp = top_hcps[top_hcps['HCP_ID'] == selected_hcp_id].iloc[0]
                    
                    # Reference HCP summary
                    st.subheader("Reference HCP")
                    col1, col2, col3, col4 = st.columns(4)
                    
                    with col1:
                        st.metric("Name", f"Dr. {ref_hcp['HCP_NAME']}")
                    with col2:
                        st.metric("Specialty", ref_hcp['SPECIALTY'])
                    with col3:
                        st.metric("Target Patients", int(ref_hcp['TARGET_PATIENTS_COUNT']))
                    with col4:
                        st.metric("Score", f"{ref_hcp['COMPOSITE_SCORE']:.1f}")
                    
                    st.divider()
                    
                    # Similar HCPs results
                    st.subheader(f"Top {len(similar_hcps)} Similar HCPs")
                    
                    # Similarity score distribution
                    fig = px.bar(
                        similar_hcps,
                        x='HCP_NAME',
                        y='SIMILARITY_SCORE',
                        color='PRIORITY_SEGMENT',
                        title='Vector Similarity Scores (Higher = More Similar)',
                        labels={'SIMILARITY_SCORE': 'Similarity Score', 'HCP_NAME': 'HCP Name'},
                        color_discrete_map={'High Priority': '#2ecc71', 'Medium Priority': '#f39c12', 'Low Priority': '#e74c3c'}
                    )
                    fig.update_layout(xaxis_tickangle=-45, showlegend=True)
                    st.plotly_chart(fig, use_container_width=True)
                    
                    # Detailed results table
                    st.markdown("### Detailed Similarity Results")
                    
                    for idx, row in similar_hcps.iterrows():
                        with st.expander(
                            f"#{idx+1} - Dr. {row['HCP_NAME']} "
                            f"(Similarity: {row['SIMILARITY_SCORE']:.3f}) - "
                            f"{row['PRIORITY_SEGMENT']}"
                        ):
                            col1, col2 = st.columns([2, 1])
                            
                            with col1:
                                st.write(f"**Specialty:** {row['SPECIALTY']}")
                                st.write(f"**Location:** {row['CITY']}, {row['STATE']}")
                                st.write(f"**Organization:** {row['ORGANIZATION_NAME']}")
                                st.write(f"**Target Patients:** {int(row['TARGET_PATIENTS_COUNT'])}")
                                st.write(f"**Composite Score:** {row['COMPOSITE_SCORE']:.1f}/100")
                                
                                # Comparison to reference
                                st.markdown("**Comparison to Reference HCP:**")
                                if row['SPECIALTY'] == ref_hcp['SPECIALTY']:
                                    st.write("Same specialty")
                                else:
                                    st.write(f"Different specialty: {row['SPECIALTY']} vs {ref_hcp['SPECIALTY']}")
                                
                                if row['STATE'] == ref_hcp['STATE']:
                                    st.write("Same state")
                                else:
                                    st.write(f"Different state: {row['STATE']} vs {ref_hcp['STATE']}")
                                
                                patient_diff = int(row['TARGET_PATIENTS_COUNT']) - int(ref_hcp['TARGET_PATIENTS_COUNT'])
                                if abs(patient_diff) <= 5:
                                    st.write(f"Similar patient volume ({patient_diff:+d} difference)")
                                else:
                                    st.write(f"Patient volume difference: {patient_diff:+d}")
                            
                            with col2:
                                # Similarity score gauge
                                similarity_pct = row['SIMILARITY_SCORE'] * 100
                                st.metric(
                                    "Similarity Score",
                                    f"{similarity_pct:.1f}%",
                                    help="Cosine similarity between vector embeddings"
                                )
                                
                                # Priority badge
                                priority_color = {
                                    'High Priority': '#2ecc71',
                                    'Medium Priority': '#f39c12',
                                    'Low Priority': '#e74c3c'
                                }
                                st.markdown(
                                    f'<div style="background-color: {priority_color[row["PRIORITY_SEGMENT"]]}; '
                                    f'color: white; padding: 10px; border-radius: 5px; text-align: center; '
                                    f'font-weight: bold;">{row["PRIORITY_SEGMENT"]}</div>',
                                    unsafe_allow_html=True
                                )
                    
                    # Download similar HCPs list
                    st.divider()
                    download_df = similar_hcps[['HCP_NAME', 'SPECIALTY', 'CITY', 'STATE', 
                                                  'TARGET_PATIENTS_COUNT', 'COMPOSITE_SCORE', 
                                                  'PRIORITY_SEGMENT', 'SIMILARITY_SCORE']].copy()
                    download_df.columns = ['HCP Name', 'Specialty', 'City', 'State', 
                                           'Target Patients', 'Score', 'Priority', 'Similarity']
                    
                    csv = download_df.to_csv(index=False)
                    st.download_button(
                        label="Download Similar HCPs (CSV)",
                        data=csv,
                        file_name=f"similar_hcps_to_{selected_hcp_id}.csv",
                        mime="text/csv"
                    )
        
        # Use case explanation
        st.divider()
        st.markdown("""
            ### How Vector Similarity Works
            
            This feature uses **Snowflake Cortex EMBED_TEXT_768** to create numerical representations (vectors) 
            of each HCP's profile including:
            - Medical specialty and subspecialty
            - Patient volume and treatment patterns
            - Prescribing behavior
            - Geographic location
            
            The **VECTOR_COSINE_SIMILARITY** function then measures how "close" these vectors are in 
            768-dimensional space. Similar vectors = similar HCP profiles.
            
            **Business Value:**
            - **Territory Expansion:** Found a star performer? Find similar HCPs in adjacent territories
            - **Overlooked Opportunities:** Discover high-potential HCPs you might have missed
            - **Peer Benchmarking:** Compare HCPs with similar characteristics
            - **Smart Targeting:** Focus on HCPs similar to your best performers
        """)
    #####################
    ###  TAB 6 END    ###
    #####################
    
    #####################
    ###    FOOTER     ###
    #####################
    st.divider()
    st.markdown("""
        <div style='text-align: center; color: #666; padding: 1rem;'>
            <p>Amylyx Pharmaceuticals - HCP Targeting Platform</p>
            <p style='font-size: 0.8rem;'>Powered by Snowflake Cortex AI | Demo Version</p>
        </div>
    """, unsafe_allow_html=True)

if __name__ == "__main__":
    main()

