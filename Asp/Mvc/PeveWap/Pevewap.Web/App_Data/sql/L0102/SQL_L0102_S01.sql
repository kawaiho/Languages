SELECT      SUBSTR( C_L201D.BUSINESS_PLAN_NO, 1, 1 )    AS PLAN_KB
          , SUBSTR( C_L201D.BUSINESS_PLAN_NO, 2, 3 )    AS INVEST_KB
          , SUBSTR( C_L201D.BUSINESS_PLAN_NO, 5, 2 )    AS DEPARTMENT
          , SUBSTR( C_L201D.BUSINESS_PLAN_NO, 7, 3 )    AS FREE_PART
          , C_L201D.BUSINESS_PLAN_NO                    AS BUSINESS_PLAN_NO
          , C_L201D.PLAN_NAME                           AS PLAN_NAME
          , C_L201D.BUDGET                              AS BUDGET_UM
          , USE_MST_ACC_DEP.DEP_NAME                    AS BUDGET_NAME
          , C_L201D.BUDGET_TYPE                         AS BUDGET_TYPE
          , C_L201D.PROJECT_CODE                        AS PROJECT_CODE
          , C_X107D.CHARACTERS_LONG1                    AS PROJECT_NAME
          , C_L201D.BUSINESS_PLAN_TYPE                  AS BUSINESS_PLAN_TYPE
          , C_L201D.PERIOD_BEG                          AS PERIOD_BEG
          , C_L201D.PERIOD_END                          AS PERIOD_END
          , C_L201D.FIRST_KEIRI_APPR_DATE               AS FIRST_KEIRI_APPR_DATE
          , C_L201D.STATUS                              AS STATUS
          , C_L201D.FIRST_YM                            AS FIRST_YM
          , C_L201D.PURPOSE_L_CLASS                     AS PURPOSE_L_CLASS
          , C_L201D.PURPOSE_S_CLASS                     AS PURPOSE_S_CLASS
          , C_L201D.PURPOSE_OTHER                       AS PURPOSE_OTHER
          , C_L201D.FREE_NOTE1                          AS FREE_NOTE1
          , C_L201D.FREE_NOTE2                          AS FREE_NOTE2
          , C_L201D.COMP_FLAG                           AS COMP_FLAG
          , TO_CHAR( C_L201D.LOCK_DATE, 'YYYY/MM/DD' )  AS LOCK_DATE
          , C_L201D.LOCK_TIME                           AS LOCK_TIME
FROM        C_L201D
LEFT JOIN   C_X107D
  ON        C_L201D.CCN               = C_X107D.CCN
        AND C_L201D.PROJECT_CODE      = C_X107D.CODE_KEY2
        AND C_X107D.MAS_LOC           = 'ALL'
        AND C_X107D.CODE_KEY1         = 'PEVE_PROJECT'
LEFT JOIN   USE_MST_ACC_DEP
  ON        C_L201D.BUDGET            = USE_MST_ACC_DEP.DEP_CODE
        AND USE_MST_ACC_DEP.YEAR      = :year
WHERE       C_L201D.CCN               = :ccn
        AND C_L201D.BUSINESS_PLAN_NO  = :business_plan_no