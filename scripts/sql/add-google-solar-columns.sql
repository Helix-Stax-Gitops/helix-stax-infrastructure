-- ============================================================
-- Script: add-google-solar-columns.sql
-- Description: Add Google Solar API financial/physical columns to
--              solar.leads that were not present in the original
--              001-init.sql migration.
--
-- Background: Session 2026-04-13 established that 11 Google Solar
--   columns were needed. 3 of 11 were applied directly to the live
--   DB. This script adds all 11 idempotently so it is safe to run
--   regardless of which subset already exists.
--
-- Schema: solar
-- Target: helix-pg (CloudNativePG), database: solar_leads
-- Author: Soren Lindqvist (stax-database-engineer)
-- Date: 2026-04-13
--
-- Run as: postgres (superuser) — app user lacks ALTER TABLE privilege
-- Command:
--   kubectl exec -n database helix-pg-1 -- \
--     env PGPASSWORD='<pw>' psql -h helix-pg-rw.database.svc.cluster.local \
--     -U postgres -d solar_leads -f /run/add-google-solar-columns.sql
--
-- Idempotency: Uses DO $$ blocks with pg_catalog.pg_attribute checks
--   so that already-existing columns are silently skipped.
--   Safe to run multiple times.
-- ============================================================

-- ============================================================
-- UP: Add Google Solar API columns
-- ============================================================

DO $$
BEGIN

    -- ----------------------------------------------------------
    -- 1. yearly_kwh
    -- Annual energy production estimate from Google Solar API
    -- (BuildingInsights.solarPotential.maxArrayAnnualEnergyKwh).
    -- Distinct from annual_production_kwh (roof_suitability model);
    -- this value comes directly from Google's energy model output.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'yearly_kwh'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN yearly_kwh NUMERIC(10,2)
            CHECK (yearly_kwh IS NULL OR yearly_kwh >= 0);
        COMMENT ON COLUMN solar.leads.yearly_kwh IS
            'Annual kWh production estimate from Google Solar API '
            '(BuildingInsights.solarPotential.maxArrayAnnualEnergyKwh). '
            'Separate from annual_production_kwh which comes from the '
            'roof-suitability scoring model.';
    END IF;

    -- ----------------------------------------------------------
    -- 2. panel_watts
    -- Nameplate wattage of each panel in the recommended array.
    -- Sourced from Google Solar API panelCapacityWatts field.
    -- Typical residential panels range 350–450 W.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'panel_watts'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN panel_watts INTEGER
            CHECK (panel_watts IS NULL OR panel_watts > 0);
        COMMENT ON COLUMN solar.leads.panel_watts IS
            'Wattage per panel from Google Solar API '
            '(BuildingInsights.solarPotential.panelCapacityWatts). '
            'Typical residential range: 350–450 W.';
    END IF;

    -- ----------------------------------------------------------
    -- 3. roof_area_m2
    -- Total usable roof area reported by Google Solar API
    -- (BuildingInsights.solarPotential.wholeRoofStats.areaMeters2).
    -- Used with panel_count_estimate to cross-check density.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'roof_area_m2'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN roof_area_m2 NUMERIC(8,2)
            CHECK (roof_area_m2 IS NULL OR roof_area_m2 > 0);
        COMMENT ON COLUMN solar.leads.roof_area_m2 IS
            'Total usable roof area in square metres from Google Solar API '
            '(BuildingInsights.solarPotential.wholeRoofStats.areaMeters2). '
            'Cross-check: roof_area_m2 / panel_count_estimate ≈ 1.7 m² per panel.';
    END IF;

    -- ----------------------------------------------------------
    -- 4. carbon_offset
    -- Annual CO₂ offset in metric tonnes if the recommended array
    -- is installed. From Google Solar API carbonOffsetFactorKgPerMwh
    -- multiplied by yearly_kwh / 1000. Useful for marketing copy.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'carbon_offset'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN carbon_offset NUMERIC(8,2)
            CHECK (carbon_offset IS NULL OR carbon_offset >= 0);
        COMMENT ON COLUMN solar.leads.carbon_offset IS
            'Estimated annual CO₂ offset in metric tonnes if recommended array '
            'is installed. Derived from Google Solar API carbonOffsetFactorKgPerMwh '
            '× (yearly_kwh / 1000). Used in outreach messaging.';
    END IF;

    -- ----------------------------------------------------------
    -- 5. monthly_bill_est
    -- Estimated current monthly electricity bill for this property,
    -- based on Google Solar API energyCostPerKwh × monthly consumption.
    -- Distinct from avg_electric_bill (zip-level average from EIA data).
    -- Property-level estimate is more accurate for personalised outreach.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'monthly_bill_est'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN monthly_bill_est NUMERIC(8,2)
            CHECK (monthly_bill_est IS NULL OR monthly_bill_est >= 0);
        COMMENT ON COLUMN solar.leads.monthly_bill_est IS
            'Estimated current monthly electricity bill for this specific property '
            '(Google Solar API: energyCostPerKwh × monthly kWh). '
            'More precise than avg_electric_bill which is a zip-level EIA average. '
            'Used in personalised savings pitch.';
    END IF;

    -- ----------------------------------------------------------
    -- 6. savings_year1
    -- Projected first-year dollar savings if the recommended solar
    -- array is installed. From Google Solar financialAnalyses.
    -- Key headline number for outreach; influences lead_score.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'savings_year1'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN savings_year1 NUMERIC(10,2)
            CHECK (savings_year1 IS NULL OR savings_year1 >= 0);
        COMMENT ON COLUMN solar.leads.savings_year1 IS
            'Projected first-year electricity cost savings in USD if recommended '
            'solar array is installed. Source: Google Solar API financialAnalyses '
            'yearlyEnergyDcKwh × energyCostPerKwh. Primary headline for outreach.';
    END IF;

    -- ----------------------------------------------------------
    -- 7. savings_year20
    -- Cumulative 20-year dollar savings from solar installation.
    -- Accounts for utility rate escalation (typically 2-4% annually).
    -- Shows lifetime ROI context in outreach conversations.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'savings_year20'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN savings_year20 NUMERIC(12,2)
            CHECK (savings_year20 IS NULL OR savings_year20 >= 0);
        COMMENT ON COLUMN solar.leads.savings_year20 IS
            'Cumulative 20-year electricity cost savings in USD. '
            'Source: Google Solar API financialAnalyses with utility rate escalation. '
            'Used to show lifetime ROI during sales conversations.';
    END IF;

    -- ----------------------------------------------------------
    -- 8. system_cost
    -- Total installed system cost in USD from Google Solar API
    -- (installationCostPerWatt × system_size_kw × 1000).
    -- NOTE: system_cost_estimate already exists in this table as a
    -- separate column from the scoring model. This column stores
    -- the Google Solar API's own cost estimate for direct comparison.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'system_cost'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN system_cost NUMERIC(12,2)
            CHECK (system_cost IS NULL OR system_cost >= 0);
        COMMENT ON COLUMN solar.leads.system_cost IS
            'Total installed system cost in USD from Google Solar API '
            '(installationCostPerWatt × system size). '
            'Distinct from system_cost_estimate which comes from the internal '
            'lead-scoring model. Use this value when Google data is available.';
    END IF;

    -- ----------------------------------------------------------
    -- 9. payback_years
    -- Simple payback period: system_cost / savings_year1.
    -- Stored as computed column to avoid recalculation in every query.
    -- Values < 8 years indicate highly attractive ROI (hot leads).
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'payback_years'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN payback_years NUMERIC(5,1)
            CHECK (payback_years IS NULL OR payback_years >= 0);
        COMMENT ON COLUMN solar.leads.payback_years IS
            'Simple payback period in years (system_cost / savings_year1). '
            'Pre-computed to avoid recalculation on every query. '
            'Thresholds: < 8 = highly attractive, 8-12 = moderate, > 12 = poor. '
            'Influences lead_score and lead_grade assignment.';
    END IF;

    -- ----------------------------------------------------------
    -- 10. imagery_quality
    -- Google Solar API imagery quality tier for this building.
    -- Possible values: HIGH, MEDIUM, LOW (enum from API response).
    -- LOW quality means solar potential estimates are less reliable;
    -- worth flagging in outreach workflows.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'imagery_quality'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN imagery_quality VARCHAR(50);
        COMMENT ON COLUMN solar.leads.imagery_quality IS
            'Google Solar API imagery quality tier for this building. '
            'Values: HIGH, MEDIUM, LOW (from BuildingInsights.imageryQuality). '
            'LOW quality = less reliable solar potential estimates; '
            'n8n workflows should flag these for manual review.';
    END IF;

    -- ----------------------------------------------------------
    -- 11. imagery_date
    -- Date of the satellite/aerial imagery used by Google Solar API
    -- for this building analysis. Older imagery (> 3 years) may miss
    -- roof changes. Stored as DATE (no time component needed).
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'imagery_date'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN imagery_date DATE;
        COMMENT ON COLUMN solar.leads.imagery_date IS
            'Date of satellite/aerial imagery used by Google Solar API for this '
            'building (BuildingInsights.imageryDate). '
            'Imagery older than 3 years may not reflect current roof condition. '
            'n8n workflows can use this to flag stale-imagery leads.';
    END IF;

    -- ----------------------------------------------------------
    -- 12. max_sunshine_hours
    -- Peak annual solar insolation hours from Google Solar API
    -- (maxSunshineHoursPerYear). Used to derive roof_score and
    -- ghi_annual; building-specific, more precise than NREL grid GHI.
    -- ----------------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_attribute a
        JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'solar'
          AND c.relname = 'leads'
          AND a.attname = 'max_sunshine_hours'
          AND a.attnum > 0
          AND NOT a.attisdropped
    ) THEN
        ALTER TABLE solar.leads ADD COLUMN max_sunshine_hours NUMERIC(8,2)
            CHECK (max_sunshine_hours IS NULL OR max_sunshine_hours >= 0);
        COMMENT ON COLUMN solar.leads.max_sunshine_hours IS
            'Peak annual solar insolation hours from Google Solar API (maxSunshineHoursPerYear). '
            'Used to derive roof_score and ghi_annual. Building-specific, more '
            'precise than NREL grid-level GHI estimates.';
    END IF;

END $$;

-- ============================================================
-- VERIFICATION QUERY
-- Lists all columns in solar.leads ordered by ordinal position.
-- Expected additions (if not already present):
--   yearly_kwh, panel_watts, roof_area_m2, carbon_offset,
--   monthly_bill_est, savings_year1, savings_year20, system_cost,
--   payback_years, imagery_quality, imagery_date
-- ============================================================
SELECT
    ordinal_position                                      AS "#",
    column_name,
    data_type
        || CASE
            WHEN character_maximum_length IS NOT NULL
            THEN '(' || character_maximum_length || ')'
            WHEN numeric_precision IS NOT NULL AND numeric_scale IS NOT NULL
            THEN '(' || numeric_precision || ',' || numeric_scale || ')'
            ELSE ''
           END                                            AS full_type,
    is_nullable,
    column_default
FROM information_schema.columns
WHERE table_schema = 'solar'
  AND table_name   = 'leads'
ORDER BY ordinal_position;

-- ============================================================
-- SPOT-CHECK: confirm the 11 target columns exist
-- ============================================================
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'solar'
  AND table_name   = 'leads'
  AND column_name  IN (
      'yearly_kwh', 'panel_watts', 'roof_area_m2', 'carbon_offset',
      'monthly_bill_est', 'savings_year1', 'savings_year20', 'system_cost',
      'payback_years', 'imagery_quality', 'imagery_date'
  )
ORDER BY column_name;
-- Expected: 11 rows

-- ============================================================
-- DOWN MIGRATION (manual — run only to revert)
-- ============================================================
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS imagery_date;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS imagery_quality;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS payback_years;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS system_cost;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS savings_year20;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS savings_year1;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS monthly_bill_est;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS carbon_offset;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS roof_area_m2;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS panel_watts;
-- ALTER TABLE solar.leads DROP COLUMN IF EXISTS yearly_kwh;
