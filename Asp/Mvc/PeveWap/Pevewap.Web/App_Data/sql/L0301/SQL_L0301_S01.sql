SELECT              ROWNUM
                  , ROWNUM                                  AS ROWKEY
                  , APPROVAL_NO                             AS L302_APPROVAL_NO
                  , APPROVAL_BNO                            AS L302_APPROVAL_BNO
                  , APPROVAL_TYPE                           AS L302_APPROVAL_TYPE
                  , APPROVAL_TYPE_NAME                      AS L302_APPROVAL_TYPE_NAME
                  , SUBJECT_NAME                            AS L302_SUBJECT_NAME
                  , CONTRACT_BUDGET                         AS L302_CONTRACT_BUDGET
                  , CONTRACT_BUDGET_NAME                    AS L302_CONTRACT_BUDGET_NAME
                  , ORDER_TYPE                              AS L302_ORDER_TYPE
                  , ORDER_NUM                               AS L302_ORDER_NUM
                  , ORDER_NUM                               AS ORDER_NUM_LINK_CHECKED_FLAG
                  , ORDER_NUM                               AS ORDER_NUM_LINK_DIVIDED_STATUS
                  , ITEM                                    AS L302_ITEM
                  , REVISION                                AS L302_REVISION
                  , ITEM_DESCRIPTION                        AS L302_ITEM_DESCRIPTION
                  , EXPENSES_CNT                            AS L302_EXPENSES_CNT
                  , TO_CHAR( REQD_DATE, 'YYYY/MM/DD' )      AS L302_REQD_DATE
                  , CHECKED_FLAG                            AS L302_CHECKED_FLAG
                  , CHECKED_FLAG_NAME                       AS L302_CHECKED_FLAG_NAME
                  , TO_CHAR( REC_DATE, 'YYYY/MM/DD' )       AS L302_REC_DATE
                  , DIVIDED_STATUS                          AS A120_DIVIDED_STATUS
                  , DIVIDED_STATUS_NAME                     AS A120_DIVIDED_STATUS_NAME
                  , TO_CHAR( DIVIDED_DATE, 'YYYY/MM/DD' )   AS L209_DIVIDED_DATE    
                  , ORD_AMT                                 AS L302_ORD_AMT
                  , BUY_AMT                                 AS L302_BUY_AMT
                  , DIVIDED_AMT                             AS L302_DIVIDED_AMT
                  , VCH_BASIS_FLAG                          AS L302_VCH_BASIS_FLAG
                  , VCH_BASIS_FLAG_NAME                     AS L302_VCH_BASIS_FLAG_NAME
                  , VENDOR                                  AS L302_VENDOR
                  , VENDOR_NAME                             AS L302_VENDOR_NAME
                  , RQT_NO                                  AS L302_RQT_NO
                  , RQT_FILE                                AS L302_RQT_FILE
                  , REMARKS                                 AS L302_REMARKS 
                  , ''                                      AS RQT_FILE_OPEN 
                  , '0'                                     AS DISABLED
FROM  (
        SELECT        -- 稟議明細
                      ORD.APPROVAL_NO
                    , ORD.APPROVAL_BNO
                    , ORD.APPROVAL_TYPE
                    , ORD.APPROVAL_TYPE_NAME
                    , ORD.SUBJECT_NAME
                    , ORD.CONTRACT_BUDGET
                    , ORD.CONTRACT_BUDGET_NAME
                      -- 発注
                    , ORD.ORDER_TYPE
                    , ORD.ORDER_NUM
                    , ORD.ITEM
                    , ORD.REVISION
                    , ORD.ITEM_DESCRIPTION
                    , CASE
                        WHEN NVL( ORD.EXPENSES_CNT, 0 ) > 0 THEN '有'
                        ELSE '無'
                        END                                                                 AS EXPENSES_CNT
                    , ORD.REQD_DATE
                    -- 受入・検収
                    , CASE
                        WHEN ORD.ORDER_TYPE = '4' THEN ORD.CHECKED_FLAG
                        ELSE ORD.REC_STATUS
                        END                                                                 AS CHECKED_FLAG
                    , CASE
                        WHEN ORD.ORDER_TYPE = '4' THEN ORD.CHECKED_FLAG_NAME
                        ELSE ORD.REC_STATUS_NAME
                        END                                                                 AS CHECKED_FLAG_NAME
                    , CASE
                        WHEN NVL( ORD.VCH_BASIS_FLAG, ' ' ) = ' ' THEN ORD.REC_DATE
                        ELSE ORD.CHECKED_DATE
                        END                                                                 AS REC_DATE
                    -- 振分
                    , ORD.DIVIDED_STATUS
                    , C_A120D_32_1.DIV_DTL_NO_NAME                                          AS DIVIDED_STATUS_NAME
                    , ORD.DIVIDED_DATE
                    -- 金額
                    , NVL( ORD.ORD_AMT, 0 )                                                 AS ORD_AMT
                    , CASE
                        WHEN NVL( ORD.VCH_BASIS_FLAG, ' ' ) = ' ' THEN NVL( BUY_AMT, 0 )
                        ELSE NVL( CHECKED_AMT, 0 )
                        END                                                                 AS BUY_AMT
                    , NVL( ORD.DIVIDED_AMT, 0 ) AS DIVIDED_AMT 
                    -- 発注２
                    , ORD.VCH_BASIS_FLAG
                    , ORD.VCH_BASIS_FLAG_NAME
                    , ORD.VENDOR
                    , ORD.VENDOR_NAME
                    , ORD.RQT_NO
                    , ORD.RQT_FILE
                    , ORD.REMARKS
        FROM      (
                    SELECT    DIV.DIVIDED_DATE
                            , DIV.DIVIDED_AMT
                            , CASE
                                WHEN DIV.DIVIDED_AMT IS NULL            THEN '0'
                                WHEN DIV.DIVIDED_AMT = 0                THEN '0'
                                WHEN DIV.DIVIDED_AMT >= C_L302D.ORD_AMT THEN '1'
                                WHEN DIV.DIVIDED_AMT < C_L302D.ORD_AMT  THEN '2'
                                ELSE '9'
                                END                                                             AS DIVIDED_STATUS
                            , DIV.EXPENSES_CNT
                            , C_L302D. *
                    FROM      C_L302D
                    LEFT JOIN (
                                SELECT      C_L209D.CCN
                                          , C_L209D.PO_NUM
                                          , MAX( C_L209D.DIVIDED_DATE )                         AS DIVIDED_DATE
                                          , SUM( C_L209D.DIVIDED_AMT  )                         AS DIVIDED_AMT
                                          , SUM(
                                                  CASE C_L210D.EXPENSES_FLAG
                                                    WHEN 'Y' THEN 1
                                                    ELSE 0
                                                    END
                                                )                                               AS EXPENSES_CNT
                                FROM        C_L209D
                                LEFT JOIN   C_L210D
                                  ON        C_L209D.CCN       = C_L210D.CCN
                                        AND C_L209D.ASSETS_NO = C_L210D.ASSETS_NO
                                        AND C_L209D.REVISION  = C_L210D.REVISION
                                GROUP BY    C_L209D.CCN
                                          , C_L209D.PO_NUM
                              ) DIV
                      ON      C_L302D.CCN       = DIV.CCN
                          AND C_L302D.ORDER_NUM = DIV.PO_NUM
                  ) ORD
        LEFT JOIN C_A120D C_A120D_32_1
          ON      ORD.DIVIDED_STATUS  = C_A120D_32_1.DIV_DTL_NO
              AND C_A120D_32_1.CCN    = ORD.CCN
              AND C_A120D_32_1.DIV_NO = 'L00032'
        #WHERE#
        ORDER BY  ORD.APPROVAL_NO
                , ORD.APPROVAL_BNO
                , ORD.ORDER_NUM
      )