SELECT      C_L302D.DRAFT_BUDGET
          , C_L302D.DRAFT_BUDGET_NAME
          , C_L302D.CONTRACT_BUDGET
          , C_L302D.CONTRACT_BUDGET_NAME
          , C_L302D.APPROVAL_NO
          , C_L302D.APPROVAL_BNO
          , C_L302D.SUBJECT_NAME
          , C_L302D.ORDER_NUM
          , C_L302D.ITEM_DESCRIPTION
          , NVL( C_L302D.QTY_ORD, 0 )                                                               AS QTY_ORD
          , NVL( C_L302D.ORD_AMT, 0 )                                                               AS ORD_AMT
          , CASE C_L302D.ORDER_TYPE
              WHEN '4' THEN NVL( C_L302D.CHECKED_AMT, 0 )
              ELSE NVL( C_L302D.BUY_AMT, 0 )
              END                                                                                   AS CHECKED_AMT
          , NVL( C_L209D_SUM.DIVIDED_AMT, 0 )                                                       AS DIVIDED_AMT
          , NVL( C_L209D_SUM.DIVIDED_AMT, 0 )                                                       AS DIVIDED_AMT_SUM
          , CASE C_L302D.ORDER_TYPE
              WHEN '4' THEN NVL( C_L302D.CHECKED_AMT, 0 ) - NVL( C_L209D_SUM.DIVIDED_AMT, 0 )
              ELSE          NVL( C_L302D.BUY_AMT,     0 ) - NVL( C_L209D_SUM.DIVIDED_AMT, 0 )
              END                                                                                   AS LEFT_AMT
          , C_L302D.ASSETS_NO_LIST                                                                  AS ASSETS_NO_LIST
FROM        C_L302D
LEFT JOIN   (
              SELECT    CCN
                      , PO_NUM
                      , SUM( DIVIDED_AMT ) AS DIVIDED_AMT
              FROM      C_L209D
              GROUP BY  CCN
                      , PO_NUM
            ) C_L209D_SUM
  ON        C_L302D.CCN       = C_L209D_SUM.CCN
        AND C_L302D.ORDER_NUM = C_L209D_SUM.PO_NUM
WHERE       C_L302D.CCN       = :ccn
        AND C_L302D.ORDER_NUM = :order_num