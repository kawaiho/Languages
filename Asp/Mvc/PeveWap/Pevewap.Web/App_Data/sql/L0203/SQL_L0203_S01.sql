SELECT              TO_CHAR( ROWNUM - 1 )             AS ROWKEY
                  , ROWNUM
                  , 0                                 AS ROW_STATUS
                  , APPROVAL_NO
                  , BUSINESS_PLAN_NO
                  , APPROVAL_NAME
                  , PERIOD_BEG
                  , PERIOD_END
                  , DRAFT_BUDGET
                  , DRAFT_BUDGET_NAME
                  , APPROVAL_TYPE
                  , APPROVAL_TYPE_NAME
                  , APPROVED_AMT
                  , ORDERED_AMT
                  , L206_APPROVAL_BNO
                  , L206_SUBJECT_NAME
                  , L206_CONTRACT_BUDGET
                  , L206_CONTRACT_BUDGET_NAME
                  , L206_RUNNING_PLAN_DATE
                  , L206_APPROVED_AMT
                  , L206_ORDERED_AMT
                  , L206_CHECKED_AMT
                  , L206_CURR_ORDERED_SUM
                  , L206_ORDERED_AMT_DISPLAY
FROM  (
        SELECT      C_L205D.APPROVAL_NO
                  , C_L205D.BUSINESS_PLAN_NO
                  , C_L205D.APPROVAL_NAME
                  , C_L205D.PERIOD_BEG
                  , C_L205D.PERIOD_END
                  , C_L205D.DRAFT_BUDGET
                  , C_L205D.DRAFT_BUDGET_NAME
                  , C_L205D.APPROVAL_TYPE
                  , C_A120D_1.DIV_DTL_NO_NAME                                                       AS APPROVAL_TYPE_NAME
                  , NVL( C_L205D.APPROVED_AMT, 0 )                                                  AS APPROVED_AMT
                  , NVL( C_L205D.ORDERED_AMT, 0 )                                                   AS ORDERED_AMT
                  , C_L206D.APPROVAL_BNO                                                            AS L206_APPROVAL_BNO
                  , TRIM( C_L206D.SUBJECT_NAME )                                                    AS L206_SUBJECT_NAME
                  , TRIM( C_L206D.CONTRACT_BUDGET )                                                 AS L206_CONTRACT_BUDGET
                  , C_L206D.CONTRACT_BUDGET_NAME                                                    AS L206_CONTRACT_BUDGET_NAME
                  , TO_CHAR( C_L206D.RUNNING_PLAN_DATE,  'YYYY/MM/DD' )                             AS L206_RUNNING_PLAN_DATE
                  , NVL( C_L206D.APPROVED_AMT,  0 )                                                 AS L206_APPROVED_AMT
                  , NVL( C_L206D.ORDERED_AMT,  0 )                                                  AS L206_ORDERED_AMT
                  , TRIM( TO_CHAR( NVL( C_L206D.CHECKED_AMT, 0 ), '999G999G999G999' ) )             AS L206_CHECKED_AMT
                  , NVL( C_L206D.CURR_ORDERED_SUM,  0 )                                             AS L206_CURR_ORDERED_SUM
                  , TRIM( TO_CHAR( NVL( C_L206D.ORDERED_AMT, 0 ), '999G999G999G999' ) )
                      || '('
                      || TRIM( TO_CHAR( NVL( C_L206D.CURR_ORDERED_SUM, 0 ), '999G999G999G999' ) )
                      || ')'                                                                        AS L206_ORDERED_AMT_DISPLAY
                  , C_L206D.CONTRACT_BUDGET                                                         AS BTN_BUDGET_SEARCH
        FROM        C_L205D
        INNER JOIN  C_L206D
          ON        C_L205D.CCN           = C_L206D.CCN
                AND C_L205D.APPROVAL_NO   = C_L206D.APPROVAL_NO
        LEFT JOIN   C_A120D C_A120D_1
          ON        C_L205D.APPROVAL_TYPE = C_A120D_1.DIV_DTL_NO
                AND C_A120D_1.CCN         = C_L205D.CCN
                AND C_A120D_1.DIV_NO      = :divL5
        WHERE       C_L205D.CCN           = :ccn
                AND C_L206D.APPROVAL_NO   = :approvalNo
        ORDER BY    C_L206D.APPROVAL_BNO
      )