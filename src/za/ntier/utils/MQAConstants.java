package za.ntier.utils;

import org.adempiere.exceptions.AdempiereException;
import org.compiere.model.I_AD_Process;
import org.compiere.util.DB;

public final class MQAConstants {

    private static final String WF_RUN_PROCESS_CLASSNAME = "za.co.ntier.wf.process.ZZ_WF_RunProcess";
    private static final String WF_RUN_PROCESS_VALUE = "ZZ_WF_RunProcess";
    public static final String VIEW_LEARNER_INFO = "ZZ_LearnerInfo_V";
    public static final String COL_LEARNER_INFO_V_ID = "ZZ_LearnerInfo_V_ID";

    /**
     * List of table/view names that use UUIDs for keys and require 
     * custom zoom or multi-selection handling in Info Windows.
     * Add new tables to this array as needed.
     */
    public static final String[] CUSTOM_ZOOM_TABLES = {
        "ZZ_QCTO_APPLICATION_INFO_V",
        "ZZ_AuditSchedule_v",
        "zz_Qualification_InfoWindow_v",
        "ZZCompletedAssessments_v"
    };

    /**
     * Resolves the AD_Process_ID for the standard ZZ_WF_RunProcess workflow engine.
     *
     * @param trxName the transaction name (may be null)
     * @return the AD_Process_ID
     * @throws AdempiereException if the process cannot be found
     */
    public static int getWFRunProcessId(String trxName)
    {
        int processId = DB.getSQLValue(trxName,
                "SELECT " + I_AD_Process.COLUMNNAME_AD_Process_ID
                + " FROM " + I_AD_Process.Table_Name
                + " WHERE " + I_AD_Process.COLUMNNAME_Classname + "=? AND IsActive='Y'",
                WF_RUN_PROCESS_CLASSNAME);
        if (processId <= 0)
            throw new AdempiereException("Could not find active AD_Process for " + WF_RUN_PROCESS_CLASSNAME);
        return processId;
    }

    /**
     * Resolves the AD_Process_ID for the core ZZ_WF_RunProcess by Search Key (Value),
     * avoiding ambiguity when multiple processes share ZZ_WF_RunProcess.class.
     *
     * @param trxName the transaction name (may be null)
     * @return the AD_Process_ID
     */
    public static int getWFRunProcessIdByValue(String trxName)
    {
        int processId = DB.getSQLValue(trxName,
                "SELECT " + I_AD_Process.COLUMNNAME_AD_Process_ID
                + " FROM " + I_AD_Process.Table_Name
                + " WHERE " + I_AD_Process.COLUMNNAME_Value + "=? AND IsActive='Y'",
                WF_RUN_PROCESS_VALUE);
        if (processId <= 0)
            return getWFRunProcessId(trxName);
        return processId;
    }

    private MQAConstants() {
    }
}
