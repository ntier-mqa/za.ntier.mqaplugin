package za.co.ntier.wsp_atr.report.process;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.text.DecimalFormat;
import java.text.DecimalFormatSymbols;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.compiere.util.DB;

import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Finance_Train_Compare_Rep;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Report;
import za.ntier.models.MZZWSPATRSubmitted;

/**
 * Section 8 - Finance and Training Comparison
 *
 * Input : ZZ_WSP_ATR_Finance (filtered by ZZ_WSP_ATR_Submitted_ID)
 * Output: ZZ_WSP_ATR_Finance_Train_Compare_Rep (linked to ZZ_WSP_ATR_Report_ID)
 *
 * Layout:
 * - Records are grouped by input ZZ_Section (e.g. Skills Development Spend, Training Offered..., Comments...)
 * - Each row is a label (ZZ_Finance_Type) and a value (ZZ_Finance_Value)
 *
 * Value handling (template "Finance and Training Comparison" tab):
 * - Rand amounts (SDS_1_1, SDS_1_2, SDS_1_4, SDS_1_5) are summed across parent/child submissions
 *   and formatted as "R 12 571 996 920.00".
 * - Percentages (SDS_1_3, SDS_1_6, SDS_2_4) are Excel formulas whose imported value is the
 *   rounded display text, and summing them across submissions is meaningless. They are therefore
 *   recalculated from the summed amounts and formatted to two decimals with a "%" sign.
 */
public class FinanceTrainingComparisonSection8Builder extends AbstractReportSectionBuilder {

    private static final String SECTION = "8";
    private static final String TARGET_TABLE = "ZZ_WSP_ATR_Finance_Train_Compare_Rep";
    private static final String INPUT_TABLE  = "ZZ_WSP_ATR_Finance";

    private static final Set<String> RAND_SECTIONS = Set.of("SDS_1_1", "SDS_1_2", "SDS_1_4", "SDS_1_5");

    /** percentage section -> { numerator section, denominator section } */
    private static final Map<String, String[]> PERCENT_SECTIONS = Map.of(
            "SDS_1_3", new String[] { "SDS_1_2", "SDS_1_1" },
            "SDS_1_6", new String[] { "SDS_1_5", "SDS_1_4" },
            "SDS_2_4", new String[] { "SDS_2_3", "SDS_2_1" });

    @Override
    public String getName() {
        return "Finance and Training Comparison";
    }

    @Override
    public String getSectionCode() {
        return SECTION;
    }

    private static final class FinRow {
        int rowNo;
        String section;
        String financeType;
        String financeValue;
        BigDecimal numericSum; // null when the value is not purely numeric
    }

    @Override
    public ReportBuildResult build(X_ZZ_WSP_ATR_Report report, MZZWSPATRSubmitted submitted,boolean consolidatedSubmission,
    		boolean onlySubLevyOrgs, String trxName) throws Exception {

        deleteExistingByReportAndSection(TARGET_TABLE, report.getZZ_WSP_ATR_Report_ID(), SECTION, trxName);

        int inserted = 0;

        final String sql =
              "SELECT \n"
            + "    x.row_no,\n"
            + "    x.zz_section,\n"
            + "    x.finance_type,\n"
            + "    x.non_numeric_count,\n"
            + "    x.numeric_count,\n"
            + "    x.numeric_sum,\n"
            + "    CASE \n"
            + "        WHEN x.non_numeric_count = 0 THEN TRIM(TO_CHAR(x.numeric_sum, 'FM999999999999999990.################'))\n"
            + "        ELSE x.concat_value\n"
            + "    END AS finance_value\n"
            + "FROM (\n"
            + "    SELECT \n"
            + "        COALESCE(f.Row_No, 0)::int AS row_no,\n"
            + "        COALESCE(f.ZZ_Section, '') AS zz_section,\n"
            + "        COALESCE(f.ZZ_Finance_Type, '') AS finance_type,\n"
            + "        SUM(\n"
            + "            CASE \n"
            + "                WHEN TRIM(COALESCE(f.ZZ_Finance_Value, '')) ~ '^[-+]?[0-9]+(\\.[0-9]+)?$'\n"
            + "                THEN TRIM(f.ZZ_Finance_Value)::numeric\n"
            + "                ELSE 0\n"
            + "            END\n"
            + "        ) AS numeric_sum,\n"
            + "        SUM(\n"
            + "            CASE \n"
            + "                WHEN TRIM(COALESCE(f.ZZ_Finance_Value, '')) ~ '^[-+]?[0-9]+(\\.[0-9]+)?$' THEN 1\n"
            + "                ELSE 0\n"
            + "            END\n"
            + "        ) AS numeric_count,\n"
            + "        SUM(\n"
            + "            CASE \n"
            + "                WHEN TRIM(COALESCE(f.ZZ_Finance_Value, '')) = '' THEN 0\n"
            + "                WHEN TRIM(COALESCE(f.ZZ_Finance_Value, '')) ~ '^[-+]?[0-9]+(\\.[0-9]+)?$' THEN 0\n"
            + "                ELSE 1\n"
            + "            END\n"
            + "        ) AS non_numeric_count,\n"
            + "        STRING_AGG(\n"
            + "            DISTINCT NULLIF(TRIM(COALESCE(f.ZZ_Finance_Value, '')), ''), ', '\n"
            + "        ) AS concat_value\n"
            + "    FROM " + INPUT_TABLE + " f\n"
            + "    WHERE f.ZZ_WSP_ATR_Submitted_ID IN "
            +  getParentAndChildSubmittedIdsInClause(report.getCtx(),submitted.getZZ_WSP_ATR_Submitted_ID(),consolidatedSubmission,onlySubLevyOrgs,trxName)
            + "      AND f.IsActive = 'Y'\n"
            + "    GROUP BY \n"
            + "        COALESCE(f.Row_No, 0),\n"
            + "        COALESCE(f.ZZ_Section, ''),\n"
            + "        COALESCE(f.ZZ_Finance_Type, '')\n"
            + ") x\n"
            + "ORDER BY x.row_no, x.finance_type";

        List<FinRow> rows = new ArrayList<>();
        Map<String, BigDecimal> sumsBySection = new HashMap<>();

        try (PreparedStatement pstmt = DB.prepareStatement(sql, trxName);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                FinRow r = new FinRow();
                r.rowNo = rs.getInt("row_no");
                r.section = rs.getString("zz_section");
                r.financeType = rs.getString("finance_type");
                r.financeValue = rs.getString("finance_value");
                if (rs.getInt("non_numeric_count") == 0 && rs.getInt("numeric_count") > 0) {
                    r.numericSum = rs.getBigDecimal("numeric_sum");
                    // Row_No can differ between submissions, so accumulate per section code
                    sumsBySection.merge(r.section, r.numericSum, BigDecimal::add);
                }
                rows.add(r);
            }
        }

        for (FinRow r : rows) {
            X_ZZ_WSP_ATR_Finance_Train_Compare_Rep row =
                    new X_ZZ_WSP_ATR_Finance_Train_Compare_Rep(report.getCtx(), 0, trxName);

            row.setZZ_WSP_ATR_Report_ID(report.getZZ_WSP_ATR_Report_ID());
            row.set_ValueOfColumn("ZZ_Report_Section", SECTION);

            row.setRow_No(r.rowNo);
            row.setZZ_Section(r.section);
            row.setZZ_Finance_Type(r.financeType);
            row.setZZ_Finance_Value(formatValue(r, sumsBySection));

            if (!row.save()) {
                throw new IllegalStateException("Failed inserting " + TARGET_TABLE + ": ");
            }

            inserted++;
        }

        return new ReportBuildResult(inserted);
    }

    private String formatValue(FinRow r, Map<String, BigDecimal> sumsBySection) {
        String[] pct = PERCENT_SECTIONS.get(r.section);
        if (pct != null) {
            BigDecimal numerator = sumsBySection.get(pct[0]);
            BigDecimal denominator = sumsBySection.get(pct[1]);
            if (numerator != null && denominator != null && denominator.signum() != 0) {
                return formatPercent(numerator.multiply(BigDecimal.valueOf(100))
                        .divide(denominator, 2, RoundingMode.HALF_UP));
            }
            // Cannot recalculate: show the imported value as a percentage
            return r.numericSum != null ? formatPercent(r.numericSum) : r.financeValue;
        }

        if (RAND_SECTIONS.contains(r.section) && r.numericSum != null) {
            return formatRand(r.numericSum);
        }

        return r.financeValue;
    }

    private static DecimalFormat newFormat(String pattern) {
        DecimalFormatSymbols symbols = new DecimalFormatSymbols();
        symbols.setGroupingSeparator(' ');
        symbols.setDecimalSeparator('.');
        DecimalFormat df = new DecimalFormat(pattern, symbols);
        df.setRoundingMode(RoundingMode.HALF_UP);
        return df;
    }

    private static String formatRand(BigDecimal value) {
        return "R " + newFormat("#,##0.00").format(value);
    }

    private static String formatPercent(BigDecimal value) {
        return newFormat("#,##0.00").format(value) + "%";
    }
}
