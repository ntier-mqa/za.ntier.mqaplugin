package za.co.ntier.wsp_atr.report.process;

import java.sql.PreparedStatement;
import java.sql.ResultSet;

import org.compiere.util.DB;

import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_ATR_Detail;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Biodata_Detail;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Report;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Summ_Of_Emp_Training_Inter_Rep;
import za.ntier.models.MZZWSPATRSubmitted;

/**
 * Section 4.2 - Summary of employee training interventions for the prior fiscal year
 *
 * In this section individual training interventions are counted against the number
 * of beneficiaries in each of them.
 *
 * Input:  ZZ_WSP_ATR_ATR_Detail (filtered by ZZ_WSP_ATR_Submitted_ID)
 * Link :  ZZ_WSP_ATR_Biodata_Detail via ZZ_WSP_Employees_ID (same submitted id)
 * Output: ZZ_WSP_ATR_Summ_Of_Emp_Training_Inter_Rep (linked to ZZ_WSP_ATR_Report_ID)
 *
 * Notes:
 * - No zz_wsp_employees join (per instruction).
 * - Counts are DISTINCT employees per (Qualification_Type_ID, Learning_Programme_Detail_ID),
 *   except Short Course, where every attendance (ATR row) is counted (MQA-470).
 * - Race/Gender/Disabled/SA Citizen derived via reference table Name (ILIKE checks),
 *   same approach as section 2.2.
 * - Age groups computed from Birth_Year_TRUE using ATR year (fiscal year - 1).
 * - Totals/Grand Totals are handled in JRXML (this builder inserts detail rows only).
 */
public class SummEmpTrainingInterventionsSection42Builder extends AbstractReportSectionBuilder {

    private static final String SECTION = "4.2";
    private static final String TARGET_TABLE = "ZZ_WSP_ATR_Summ_Of_Emp_Training_Inter_Rep";
    @Override
    public String getName() {
        return "Summary of employee training interventions";
    }

    @Override
    public String getSectionCode() {
        return SECTION;
    }

    @Override
    public ReportBuildResult build(X_ZZ_WSP_ATR_Report report, MZZWSPATRSubmitted submitted,boolean consolidatedSubmission,
    		boolean onlySubLevyOrgs, String trxName) throws Exception {

        // rerun behaviour: delete all rows for this report+section
        deleteExistingByReportAndSection(TARGET_TABLE, report.getZZ_WSP_ATR_Report_ID(), SECTION, trxName);
        int atrYear = resolveAtrYearOrPrevious(submitted, trxName);

        int inserted = 0;

        /*
         * Build one row per (qualification_type_id, learning_programme_detail_id).
         * Count DISTINCT employees in each intervention (dedup by zz_wsp_employees_id).
         * MQA-470: Short Course counts every attendance, so its rows are not deduplicated.
         *
         * Demographics come from Biodata:
         * - Race_ID -> ZZ_Equity_Ref.Name
         * - Gender_ID -> ZZ_Gender_Ref.Name
         * - Disabled_ID / SA_Citizen_ID -> ZZ_No_Yes_Ref.Name
         * - Birth_Year_TRUE -> age bands based on ATR year (fiscal year - 1)
         */
        final String sql =
                "WITH base AS ( \n"
              + "  SELECT \n"
              + "    d.Qualification_Type_ID        AS qualification_type_id, \n"
              + "    d.Learning_Programme_Detail_ID  AS learning_programme_detail_id, \n"
              + "    d.ZZ_WSP_Employees_ID           AS zz_wsp_employees_id, \n"
              // MQA-470: Short Course counts every attendance, so keep the ATR row id to stop the
              // dedup below from collapsing repeat attendances by the same employee.
              + "    CASE WHEN EXISTS (SELECT 1 FROM zz_learning_programme_ref lps \n"
              + "        WHERE lps.zz_learning_programme_ref_id = d.Qualification_Type_ID \n"
              + "          AND UPPER(regexp_replace(COALESCE(lps.name,''), '[^A-Za-z]', '', 'g')) IN ('SHORTCOURSE','SHORTCOURSES')) \n"
              + "      THEN d.ZZ_WSP_ATR_ATR_Detail_ID END AS attendance_id \n"
              + "  FROM " + X_ZZ_WSP_ATR_ATR_Detail.Table_Name + " d \n"
              + "  WHERE d.IsActive='Y' \n"
              + "    AND d.ZZ_WSP_ATR_Submitted_ID in " 
              + getParentAndChildSubmittedIdsInClause(report.getCtx(),submitted.getZZ_WSP_ATR_Submitted_ID(),consolidatedSubmission,onlySubLevyOrgs,trxName)
              + "    AND d.ZZ_WSP_Employees_ID IS NOT NULL \n"
              + "    AND d.Qualification_Type_ID IS NOT NULL \n"
              // Rows without a Learning Programme detail are kept (e.g. Operator Licence/Renewal has no
              // detail list in the template); they group under the programme type with a blank detail.
              // Induction / Ex-leave / Refresher are reported in 4.4, so exclude them here as 4.1 and 4.3 do.
              + "    AND NOT EXISTS (SELECT 1 FROM zz_learning_programme_ref lpx \n"
              + "        WHERE lpx.zz_learning_programme_ref_id = d.Qualification_Type_ID \n"
              + "          AND UPPER(regexp_replace(COALESCE(lpx.name,''), '[^A-Za-z]', '', 'g')) IN ("
              + "'INDUCTION','INDUCTIONTRAINING','EXLEAVE','EXLEAVETRAINING','REFRESHER','REFRESHERTRAINING')) \n"
              + "), dedup AS ( \n"
              + "  SELECT DISTINCT qualification_type_id, learning_programme_detail_id, zz_wsp_employees_id, attendance_id \n"
              + "  FROM base \n"
              + "), demo AS ( \n"
              + "  SELECT \n"
              + "    dd.qualification_type_id, \n"
              + "    dd.learning_programme_detail_id, \n"
              + "    dd.zz_wsp_employees_id, \n"
              + "    COALESCE(eq.Name,  '') AS race_txt, \n"
              + "    COALESCE(g.Name,   '') AS gender_txt, \n"
              + "    COALESCE(dis.Name, '') AS disabled_txt, \n"
              + "    COALESCE(sa.Name,  '') AS sa_txt, \n"
              + "    CASE \n"
              + "      WHEN NULLIF(regexp_replace(COALESCE(bd.Birth_Year_TRUE,''), '[^0-9]', '', 'g'), '') IS NULL THEN NULL \n"
              + "      ELSE (" + atrYear + " - NULLIF(regexp_replace(bd.Birth_Year_TRUE, '[^0-9]', '', 'g'), '')::int) \n"
              + "    END AS age_years \n"
              + "  FROM dedup dd \n"
              + "  LEFT JOIN " + X_ZZ_WSP_ATR_Biodata_Detail.Table_Name + " bd \n"
              + "         ON bd.ZZ_WSP_Employees_ID = dd.zz_wsp_employees_id \n"
              + "        AND bd.ZZ_WSP_ATR_Submitted_ID in " 
              + getParentAndChildSubmittedIdsInClause(report.getCtx(),submitted.getZZ_WSP_ATR_Submitted_ID(),consolidatedSubmission,onlySubLevyOrgs,trxName)
              + "        AND bd.IsActive='Y' \n"
              + "  LEFT JOIN ZZ_Equity_Ref  eq   ON eq.ZZ_Equity_Ref_ID  = bd.Race_ID \n"
              + "  LEFT JOIN ZZ_Gender_Ref  g    ON g.ZZ_Gender_Ref_ID   = bd.Gender_ID \n"
              + "  LEFT JOIN ZZ_No_Yes_Ref  dis  ON dis.ZZ_No_Yes_Ref_ID = bd.Disabled_ID \n"
              + "  LEFT JOIN ZZ_No_Yes_Ref  sa   ON sa.ZZ_No_Yes_Ref_ID  = bd.SA_Citizen_ID \n"
              + ") \n"
              + "SELECT \n"
              + "  d.qualification_type_id, \n"
              + "  d.learning_programme_detail_id, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%afric%'  AND LOWER(TRIM(d.gender_txt)) = 'male'   THEN 1 ELSE 0 END) AS african_male_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%afric%'  AND LOWER(TRIM(d.gender_txt)) = 'female' THEN 1 ELSE 0 END) AS african_female_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%colour%' AND LOWER(TRIM(d.gender_txt)) = 'male'   THEN 1 ELSE 0 END) AS coloured_male_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%colour%' AND LOWER(TRIM(d.gender_txt)) = 'female' THEN 1 ELSE 0 END) AS coloured_female_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%indian%' AND LOWER(TRIM(d.gender_txt)) = 'male'   THEN 1 ELSE 0 END) AS indian_male_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%indian%' AND LOWER(TRIM(d.gender_txt)) = 'female' THEN 1 ELSE 0 END) AS indian_female_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%white%'  AND LOWER(TRIM(d.gender_txt)) = 'male'   THEN 1 ELSE 0 END) AS white_male_cnt, \n"
              + "  SUM(CASE WHEN d.race_txt ILIKE '%white%'  AND LOWER(TRIM(d.gender_txt)) = 'female' THEN 1 ELSE 0 END) AS white_female_cnt, \n"
              + "  SUM(CASE WHEN d.sa_txt ~* '^\\s*no\\y' THEN 1 ELSE 0 END) AS nonsa_cnt, \n"
              + "  SUM(CASE WHEN d.disabled_txt ~* '^\\s*yes\\y' THEN 1 ELSE 0 END) AS disabled_cnt, \n"
              + "  SUM(CASE WHEN d.age_years IS NOT NULL AND d.age_years < 35 THEN 1 ELSE 0 END) AS age_u35_cnt, \n"
              + "  SUM(CASE WHEN d.age_years IS NOT NULL AND d.age_years BETWEEN 35 AND 55 THEN 1 ELSE 0 END) AS age_35_55_cnt, \n"
              + "  SUM(CASE WHEN d.age_years IS NOT NULL AND d.age_years > 55 THEN 1 ELSE 0 END) AS age_o55_cnt, \n"
              + "  SUM(CASE WHEN LOWER(TRIM(d.gender_txt)) = 'male'   THEN 1 ELSE 0 END) AS total_male_cnt, \n"
              + "  SUM(CASE WHEN LOWER(TRIM(d.gender_txt)) = 'female' THEN 1 ELSE 0 END) AS total_female_cnt \n"
              + "FROM demo d \n"
              + "GROUP BY d.qualification_type_id, d.learning_programme_detail_id \n"
              + "ORDER BY d.qualification_type_id, d.learning_programme_detail_id \n";

        try (PreparedStatement pstmt = DB.prepareStatement(sql, trxName)) {
            //pstmt.setInt(1, submitted.getZZ_WSP_ATR_Submitted_ID());
            //pstmt.setInt(2, submitted.getZZ_WSP_ATR_Submitted_ID());

            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {

                    X_ZZ_WSP_ATR_Summ_Of_Emp_Training_Inter_Rep row =
                            new X_ZZ_WSP_ATR_Summ_Of_Emp_Training_Inter_Rep(report.getCtx(), 0, trxName);

                    row.setZZ_WSP_ATR_Report_ID(report.getZZ_WSP_ATR_Report_ID());
                    row.set_ValueOfColumn("ZZ_Report_Section", SECTION);

                    row.setQualification_Type_ID(rs.getInt("qualification_type_id"));
                    row.setLearning_Programme_Detail_ID(rs.getInt("learning_programme_detail_id"));

                    row.setZZ_African_Male_Cnt(rs.getInt("african_male_cnt"));
                    row.setZZ_African_Female_Cnt(rs.getInt("african_female_cnt"));
                    row.setZZ_Coloured_Male_Cnt(rs.getInt("coloured_male_cnt"));
                    row.setZZ_Coloured_Female_Cnt(rs.getInt("coloured_female_cnt"));
                    row.setZZ_Indian_Male_Cnt(rs.getInt("indian_male_cnt"));
                    row.setZZ_Indian_Female_Cnt(rs.getInt("indian_female_cnt"));
                    row.setZZ_White_Male_Cnt(rs.getInt("white_male_cnt"));
                    row.setZZ_White_Female_Cnt(rs.getInt("white_female_cnt"));

                    row.setZZ_Total_Male_Cnt(rs.getInt("total_male_cnt"));
                    row.setZZ_Total_Female_Cnt(rs.getInt("total_female_cnt"));

                    row.setZZ_Disabled_Cnt(rs.getInt("disabled_cnt"));
                    row.setZZ_NonSA_Cnt(rs.getInt("nonsa_cnt"));

                    row.setZZ_Age_U35_Cnt(rs.getInt("age_u35_cnt"));
                    row.setZZ_Age_35_55_Cnt(rs.getInt("age_35_55_cnt"));
                    row.setZZ_Age_O55_Cnt(rs.getInt("age_o55_cnt"));

                    if (!row.save()) {
                        throw new IllegalStateException("Failed inserting " + TARGET_TABLE + ": "); // + row.getProcessMsg());
                    }

                    inserted++;
                }
            }
        }

        return new ReportBuildResult(inserted);
    }
}
