SELECT      C_L205D.APPROVAL_NO                             AS L205_APPROVAL_NO
          , C_L205D.APPROVAL_TYPE                           AS L205_APPROVAL_TYPE
          , C_A120D_5.DIV_DTL_NO_NAME                       AS A120_APPROVAL_TYPE_NAME
          , C_L205D.APPROVAL_NAME                           AS L205_APPROVAL_NAME
          , C_L205D.DRAFT_BUDGET                            AS L205_DRAFT_BUDGET
          , C_L205D.APPROVAL_ITEM                           AS L205_APPROVAL_ITEM
          , C_A120D_19.DIV_DTL_NO_NAME                      AS A120_APPROVAL_ITEM_NAME
          , C_L205D.APPROVED_AMT                            AS L205_APPROVED_AMT
          , C_L205D.ORDERED_AMT                             AS L205_ORDERED_AMT
          , C_L205D.CHECKED_AMT                             AS L205_CHECKED_AMT
          , TO_CHAR( C_L205D.PERIOD_BEG, 'yyyy/mm/dd' )     AS L205_PERIOD_BEG
          , TO_CHAR( C_L205D.PERIOD_END, 'yyyy/mm/dd' )     AS L205_PERIOD_END
          , C_L205D.EXTEND_FLAG                             AS L205_EXTEND_FLAG
          , C_A120D_6.DIV_DTL_NO_NAME                       AS A120_EXTEND_FLAG_NAME
          , TO_CHAR( C_L205D.DRAFTED_DATE, 'yyyy/mm/dd' )   AS L205_DRAFTED_DATE
          , TO_CHAR( C_L205D.APPROVAL_DATE, 'yyyy/mm/dd' )  AS L205_APPROVAL_DATE
          , C_L205D.BUSINESS_PLAN_NO                        AS L205_BUSINESS_PLAN_NO
          , C_L205D.REPRESENTATIVE_USER_NAME                AS L205_REPRESENTATIVE_USER_NAME
          , C_L205D.PURPOSE_L_CLASS                         AS L205_PURPOSE_L_CLASS
          , C_A120D_12.DIV_DTL_NO_NAME                      AS A120_PURPOSE_L_CLASS_NAME
          , C_L205D.PURPOSE_S_CLASS                         AS L205_PURPOSE_S_CLASS
          , C_A120D_13.DIV_DTL_NO_NAME                      AS A120_PURPOSE_S_CLASS_NAME
          , C_L205D.PURPOSE_NOTE                            AS L205_PURPOSE_NOTE
          , C_L205D.REMARKS                                 AS L205_REMARKS
          , C_L205D.COMP_FLAG                               AS L205_COMP_FLAG
          , C_A120D_3.DIV_DTL_NO_NAME                       AS A120_COMP_FLAG_NAME
          , C_L205D.APPROVAL_NO                             AS L205_APPROVED_AMT_LINK
FROM        C_L205D
LEFT JOIN   C_A120D C_A120D_5
  ON        C_A120D_5.DIV_NO        = 'L00005'
        AND C_L205D.APPROVAL_TYPE   = C_A120D_5.DIV_DTL_NO
        AND C_L205D.CCN             = C_A120D_5.CCN
LEFT JOIN   C_A120D C_A120D_6
  ON        C_A120D_6.DIV_NO        = 'L00006'
        AND C_L205D.EXTEND_FLAG     = C_A120D_6.DIV_DTL_NO
        AND C_L205D.CCN             = C_A120D_6.CCN
LEFT JOIN   C_A120D C_A120D_3
  ON        C_A120D_3.DIV_NO        = 'L00003'
        AND C_L205D.COMP_FLAG       = C_A120D_3.DIV_DTL_NO
        AND C_L205D.CCN             = C_A120D_3.CCN
LEFT JOIN   C_A120D C_A120D_12
  ON        C_A120D_12.DIV_NO       = 'L00012'
        AND C_L205D.PURPOSE_L_CLASS = C_A120D_12.DIV_DTL_NO
        AND C_L205D.CCN             = C_A120D_12.CCN
LEFT JOIN   C_A120D C_A120D_13
  ON        C_A120D_13.DIV_NO       = 'L00013'
        AND C_L205D.PURPOSE_S_CLASS = C_A120D_13.DIV_DTL_NO
        AND C_L205D.CCN             = C_A120D_13.CCN
LEFT JOIN   C_A120D C_A120D_19
  ON        C_A120D_19.DIV_NO       = 'L00019'
        AND C_L205D.APPROVAL_ITEM   = C_A120D_19.DIV_DTL_NO
        AND C_L205D.CCN             = C_A120D_19.CCN