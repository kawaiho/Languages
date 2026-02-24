SELECT          C_L302D.ORDER_NUM
              , C_L302D.ITEM_DESCRIPTION
              , C_L302D.ORD_AMT
              , CASE C_L302D.ORDER_TYPE
                  WHEN '4' THEN C_L302D.CHECKED_FLAG_NAME
                  ELSE C_L302D.REC_STATUS_NAME
                  END                                         AS CHECKED_FLAG_NAME
              , CASE C_L302D.ORDER_TYPE
                  WHEN '4' THEN C_L302D.CHECKED_AMT
                  ELSE C_L302D.BUY_AMT
                  END                                         AS CHECKED_AMT_SUM
              , C_L208D.CHECKED_NUM
              , C_L208D.CHECKED_LINE
              , TO_CHAR( C_L208D.CHECKED_DATE, 'yyyy/MM/dd' ) AS CHECKED_DATE 
              , C_L208D.CHECKED_AMT
              , C_L208D.REMARKS
FROM            C_L302D
LEFT JOIN       C_L208D
  ON            C_L302D.CCN           = C_L208D.CCN
            AND C_L302D.ORDER_NUM     = C_L208D.ORDER_NO
WHERE           C_L302D.CCN           = :ccn
            AND C_L302D.ORDER_NUM     = :order_num
ORDER BY        C_L208D.CHECKED_NUM
              , C_L208D.CHECKED_LINE