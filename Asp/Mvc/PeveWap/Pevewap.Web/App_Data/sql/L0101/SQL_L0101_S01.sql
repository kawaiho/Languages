SELECT      ''                            AS CHECKED
          , L201D.BUSINESS_PLAN_NO        AS ROWKEY
          , ROWNUM
          , L201D.BUSINESS_PLAN_NO        AS L201_BUSINESS_PLAN_NO
          , CASE WHEN LENGTH( NVL( L202D.PLAN_YM, ' ' ) ) = 6
              THEN SUBSTR( L202D.PLAN_YM, 1, 4 ) || '/' || SUBSTR( L202D.PLAN_YM, 5, 2 )
              ELSE ''
            END                           AS L202_PLAN_YM
          , L201D.BUDGET                  AS L201_BUDGET
          , L201D.BUDGET_NAME             AS L201_BUDGET_NAME
          , L201D.PROJECT_CODE            AS L201_PROJECT_CODE
          , L201D.BUSINESS_PLAN_TYPE      AS L201_BUSINESS_PLAN_TYPE
          , IBM_BPT.DIV_DTL_NO_NAME       AS L201_BUSINESS_PLAN_TYPE_NAME
          , L201D.PLAN_NAME               AS L201_PLAN_NAME
          , CASE WHEN LENGTH( NVL( L201D.PERIOD_BEG, ' ' ) ) = 6
              THEN SUBSTR( L201D.PERIOD_BEG, 1, 4 ) || '/' || SUBSTR( L201D.PERIOD_BEG, 5, 2 )
              ELSE ''
            END                           AS L201_PERIOD_BEG
          , CASE WHEN LENGTH( NVL( L201D.PERIOD_END, ' ' ) ) = 6
              THEN SUBSTR( L201D.PERIOD_END, 1, 4 ) || '/' || SUBSTR( L201D.PERIOD_END, 5, 2 )
              ELSE ''
            END                           AS L201_PERIOD_END
          , L201D.STATUS                  AS L201_STATUS
          , IBM_STS.DIV_DTL_NO_NAME       AS L201_STATUS_NAME
          , CASE WHEN LENGTH( NVL( L201D.FIRST_YM, ' ' ) ) = 6
              THEN SUBSTR( L201D.FIRST_YM, 1, 4 ) || '/' || SUBSTR( L201D.FIRST_YM, 5, 2 )
              ELSE ''
            END                           AS L201_FIRST_YM
          , CASE WHEN LENGTH( NVL( L201D.CURRENT_YM, ' ' ) ) = 6
              THEN SUBSTR( L201D.CURRENT_YM, 1, 4 ) || '/' || SUBSTR( L201D.CURRENT_YM, 5, 2 )
              ELSE ''
            END                           AS L201_CURRENT_YM
          , L201D.EXTEND_FLAG
          , IBM_EXTD.DIV_DTL_NO_NAME      AS L201_EXTEND_FLAG_NAME
          , L201D.EXTRA_FLAG
          , IBM_EXTR.DIV_DTL_NO_NAME      AS L201_EXTRA_FLAG_NAME
          , L201D.BUDGET_TYPE             AS L201_BUDGET_TYPE
          , IBM_BTYP.DIV_DTL_NO_NAME      AS L201_BUDGET_TYPE_NAME
          , L201D.COMP_FLAG
          , IBM_CF.DIV_DTL_NO_NAME        AS L201_COMP_FLAG_NAME
          , L201D.PURPOSE_L_CLASS         AS L201_PURPOSE_L_CLASS
          , IBM_PLC.DIV_DTL_NO_NAME       AS L201_PURPOSE_L_CLASS_NAME
          , L201D.PURPOSE_S_CLASS         AS L201_PURPOSE_S_CLASS
          , IBM_PSC.DIV_DTL_NO_NAME       AS L201_PURPOSE_S_CLASS_NAME
          , L201D.PURPOSE_OTHER           AS L201_PURPOSE_OTHER
          , L201D.FREE_NOTE1              AS L201_FREE_NOTE1
          , L201D.FREE_NOTE2              AS L201_FREE_NOTE2
          , L202D.BUSINESS_PLAN_SUM       AS L202_BUSINESS_PLAN_SUM
          , L202D.INTERNAL_EXPENSES       AS L202_INTERNAL_EXPENSES
          , L202D.BUSINESS_PLAN_SUM       AS DISPLAY_SUM
          , L202D.PAST_PLAN_SUM           AS PAST_SUM
          , L202D.PREV_PLAN_SUM           AS PREV_SUM
          , L202D.PREV_PLAN_04M           AS PREV_04M
          , L202D.PREV_PLAN_05M           AS PREV_05M
          , L202D.PREV_PLAN_06M           AS PREV_06M
          , L202D.PREV_PLAN_07M           AS PREV_07M
          , L202D.PREV_PLAN_08M           AS PREV_08M
          , L202D.PREV_PLAN_09M           AS PREV_09M
          , L202D.PREV_PLAN_10M           AS PREV_10M
          , L202D.PREV_PLAN_11M           AS PREV_11M
          , L202D.PREV_PLAN_12M           AS PREV_12M
          , L202D.PREV_PLAN_13M           AS PREV_13M
          , L202D.PREV_PLAN_14M           AS PREV_14M
          , L202D.PREV_PLAN_15M           AS PREV_15M
          , L202D.CURR_PLAN_SUM           AS CURR_SUM
          , L202D.CURR_PLAN_04M           AS CURR_04M
          , L202D.CURR_PLAN_05M           AS CURR_05M
          , L202D.CURR_PLAN_06M           AS CURR_06M
          , L202D.CURR_PLAN_07M           AS CURR_07M
          , L202D.CURR_PLAN_08M           AS CURR_08M
          , L202D.CURR_PLAN_09M           AS CURR_09M
          , L202D.CURR_PLAN_10M           AS CURR_10M
          , L202D.CURR_PLAN_11M           AS CURR_11M
          , L202D.CURR_PLAN_12M           AS CURR_12M
          , L202D.CURR_PLAN_13M           AS CURR_13M
          , L202D.CURR_PLAN_14M           AS CURR_14M
          , L202D.CURR_PLAN_15M           AS CURR_15M
          , L202D.NEXT_PLAN_SUM           AS NEXT_SUM
          , L202D.NEXT_PLAN_04M           AS NEXT_04M
          , L202D.NEXT_PLAN_05M           AS NEXT_05M
          , L202D.NEXT_PLAN_06M           AS NEXT_06M
          , L202D.NEXT_PLAN_07M           AS NEXT_07M
          , L202D.NEXT_PLAN_08M           AS NEXT_08M
          , L202D.NEXT_PLAN_09M           AS NEXT_09M
          , L202D.NEXT_PLAN_10M           AS NEXT_10M
          , L202D.NEXT_PLAN_11M           AS NEXT_11M
          , L202D.NEXT_PLAN_12M           AS NEXT_12M
          , L202D.NEXT_PLAN_13M           AS NEXT_13M
          , L202D.NEXT_PLAN_14M           AS NEXT_14M
          , L202D.NEXT_PLAN_15M           AS NEXT_15M
          , L202D.NEX2_PLAN_SUM           AS NEX2_SUM
          , L202D.NEX2_PLAN_04M           AS NEX2_04M
          , L202D.NEX2_PLAN_05M           AS NEX2_05M
          , L202D.NEX2_PLAN_06M           AS NEX2_06M
          , L202D.NEX2_PLAN_07M           AS NEX2_07M
          , L202D.NEX2_PLAN_08M           AS NEX2_08M
          , L202D.NEX2_PLAN_09M           AS NEX2_09M
          , L202D.NEX2_PLAN_10M           AS NEX2_10M
          , L202D.NEX2_PLAN_11M           AS NEX2_11M
          , L202D.NEX2_PLAN_12M           AS NEX2_12M
          , L202D.NEX2_PLAN_13M           AS NEX2_13M
          , L202D.NEX2_PLAN_14M           AS NEX2_14M
          , L202D.NEX2_PLAN_15M           AS NEX2_15M
FROM        C_L201D L201D
INNER JOIN  C_L202D L202D
  ON        L201D.CCN                = L202D.CCN
        AND L201D.BUSINESS_PLAN_NO   = L202D.BUSINESS_PLAN_NO
LEFT JOIN   C_A120D IBM_BPT
  ON        L201D.CCN                = IBM_BPT.CCN
        AND 'L00002'                 = IBM_BPT.DIV_NO
        AND L201D.BUSINESS_PLAN_TYPE = IBM_BPT.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_STS
  ON        L201D.CCN                = IBM_STS.CCN
        AND 'L00001'                 = IBM_STS.DIV_NO
        AND L201D.STATUS             = IBM_STS.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_EXTD
  ON        L201D.CCN                = IBM_EXTD.CCN
        AND 'L00006'                 = IBM_EXTD.DIV_NO
        AND L201D.EXTEND_FLAG        = IBM_EXTD.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_EXTR
  ON        L201D.CCN                = IBM_EXTR.CCN
        AND 'L00011'                 = IBM_EXTR.DIV_NO
        AND L201D.EXTRA_FLAG         = IBM_EXTR.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_BTYP
  ON        L201D.CCN                = IBM_BTYP.CCN
        AND 'L00005'                 = IBM_BTYP.DIV_NO
        AND L201D.BUDGET_TYPE        = IBM_BTYP.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_CF
  ON        L201D.CCN                = IBM_CF.CCN
        AND 'L00003'                 = IBM_CF.DIV_NO
        AND L201D.COMP_FLAG          = IBM_CF.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_PLC
  ON        L201D.CCN                = IBM_PLC.CCN
        AND 'L00012'                 = IBM_PLC.DIV_NO
        AND L201D.PURPOSE_L_CLASS    = IBM_PLC.DIV_DTL_NO
LEFT JOIN   C_A120D IBM_PSC
  ON        L201D.CCN                = IBM_PSC.CCN
        AND 'L00013'                 = IBM_PSC.DIV_NO
        AND L201D.PURPOSE_S_CLASS    = IBM_PSC.DIV_DTL_NO