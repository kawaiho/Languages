SELECT              -- ヘッダ情報（一応取得）
                    C_L302D.CONTRACT_BUDGET
                  , C_L302D.CONTRACT_BUDGET_NAME
                  , C_L302D.APPROVAL_NO
                  , C_L302D.APPROVAL_BNO
                    -- ヘッダ情報（画面に表示）
                  , TRIM( C_L302D.ORDER_NUM )                                                       AS ORDER_NUM
                  , C_L302D.ITEM
                  , C_L302D.ITEM_DESCRIPTION
                  , C_L302D.QTY_ORD
                  , C_L302D.ORD_AMT
                  , CASE C_L302D.ORDER_TYPE
                      WHEN '4' THEN NVL( C_L302D.CHECKED_AMT, 0 )
                      ELSE          NVL( C_L302D.BUY_AMT,     0 )
                      END                                                                           AS CHECKED_AMT
                  , C_L209D_GROUP.DIVIDED_AMT                                                       AS DIVIDED_AMT_SUM
                  , CASE C_L302D.ORDER_TYPE
                      WHEN '4' THEN NVL(C_L302D.CHECKED_AMT, 0) - C_L209D_GROUP.DIVIDED_AMT
                      ELSE          NVL(C_L302D.BUY_AMT,     0) - C_L209D_GROUP.DIVIDED_AMT
                      END                                                                           AS UN_DIVIDED_AMT
                  , TO_CHAR( C_L302D.CHECKED_DATE, 'YYYY/MM/DD' )                                   AS CHECKED_DATE
                  , C_L302D.VENDOR
                  , VEN_LOC.NAME                                                                    AS VENDOR_NAME
                  , C_L302D.ASSETS_NO_LIST                                                          AS ASSETS_NO_LIST
                    -- 明細情報（コード以外は画面に表示）
                  , C_L210D.ASSETS_NO
                  , C_L210D.REVISION
                  , C_L210D.ASSETS_NAME
                  , C_L210D.STATUS
                  , L00034.DIV_DTL_NO_NAME                                                          AS STATUS_NAME
                  , CASE C_L210D.EXPENSES_FLAG
                      WHEN 'Y' THEN '○'
                      ELSE          '×'
                      END                                                                           AS EXPENSES_FLAG
                  , C_L210D.MODEL_NUMBER
                  , C_L210D.LARGE_CLASS_CODE
                  , L00027.DIV_DTL_NO_NAME                                                          AS LARGE_CLASS_NAME
                  , C_L210D.MIDDLE_CLASS_CODE
                  , L00028.DIV_DTL_NO_NAME                                                          AS MIDDLE_CLASS_NAME
                  , C_L210D.SMALL_CLASS_CODE
                  , L00029.DIV_DTL_NO_NAME                                                          AS SMALL_CLASS_NAME
                  , C_L210D.ASSETS_USE_DTL_CODE
                  , L00025.DIV_DTL_NO_NAME                                                          AS ASSETS_USE_DTL_NAME
                  , C_L210D.ASSETS_ACCOUNT_CODE
                  , L00026.DIV_DTL_NO_NAME                                                          AS ASSETS_ACCOUNT_NAME
                  , C_L210D.MAIN_VENDOR_CODE
                  , VEN_LOC2.NAME                                                                   AS MAIN_VENDOR_NAME
                  , C_L209D.DIVIDED_AMT
                  , C_L209D.REMARKS
                  , C_L210D.ASSETS_NO || C_L210D.REVISION                                           AS ASSETS_NO_LINK
FROM                C_L302D
LEFT JOIN           C_L209D
  ON                C_L302D.CCN         = C_L209D.CCN
                AND C_L302D.ORDER_NUM   = C_L209D.PO_NUM
LEFT JOIN           C_L210D
  ON                C_L209D.CCN         = C_L210D.CCN
                AND C_L209D.ASSETS_NO   = C_L210D.ASSETS_NO
                AND C_L209D.REVISION    = C_L210D.REVISION
LEFT JOIN (
            SELECT    C_L302D.CCN
                    , C_L302D.ORDER_NUM
                    , DIV.DIVIDED_DATE
                    , NVL(DIV.DIVIDED_AMT, 0)                                                       AS DIVIDED_AMT
                    , CASE
                        WHEN DIV.DIVIDED_AMT IS NULL            THEN  '0'
                        WHEN DIV.DIVIDED_AMT = 0                THEN  '0'
                        WHEN DIV.DIVIDED_AMT = C_L302D.ORD_AMT  THEN  '1'
                        WHEN DIV.DIVIDED_AMT < C_L302D.ORD_AMT  THEN  '2'
                        ELSE                                          '9'
                        END                                                                         AS DIVIDED_STATUS
            FROM      C_L302D
            LEFT JOIN (
                        SELECT    C_L209D.CCN
                                , C_L209D.PO_NUM
                                , MAX( C_L209D.DIVIDED_DATE )                                       AS DIVIDED_DATE
                                , SUM( C_L209D.DIVIDED_AMT  )                                       AS DIVIDED_AMT
                        FROM      C_L209D
                        GROUP BY  C_L209D.CCN
                                , C_L209D.PO_NUM
                      ) DIV
              ON        C_L302D.CCN       = DIV.CCN
                    AND C_L302D.ORDER_NUM = DIV.PO_NUM
          ) C_L209D_GROUP
  ON                C_L302D.CCN           = C_L209D_GROUP.CCN
                AND C_L302D.ORDER_NUM     = C_L209D_GROUP.ORDER_NUM
-- ステータス
LEFT OUTER JOIN     C_A120D L00034
  ON                L00034.CCN            = C_L210D.CCN
                AND L00034.DIV_NO         = :div_no1
                AND L00034.DIV_DTL_NO     = C_L210D.STATUS
-- 用途種類大分類コード
LEFT OUTER JOIN     C_A120D L00027
  ON                L00027.CCN            = C_L210D.CCN
                AND L00027.DIV_NO         = :div_no27
                AND L00027.DIV_DTL_NO     = C_L210D.LARGE_CLASS_CODE
-- 用途種類中分類コード
LEFT OUTER JOIN     C_A120D L00028
  ON                L00028.CCN            = C_L210D.CCN
                AND L00028.DIV_NO         = :div_no28
                AND L00028.DIV_DTL_NO     = C_L210D.MIDDLE_CLASS_CODE
-- 用途種類小分類コード
LEFT OUTER JOIN     C_A120D L00029
  ON                L00029.CCN            = C_L210D.CCN
                AND L00029.DIV_NO         = :div_no29
                AND L00029.DIV_DTL_NO     = C_L210D.SMALL_CLASS_CODE
-- 用途内訳コード
LEFT OUTER JOIN     C_A120D L00025
  ON                L00025.CCN            = C_L210D.CCN
                AND L00025.DIV_NO         = :div_no25
                AND L00025.DIV_DTL_NO     = C_L210D.ASSETS_USE_DTL_CODE
-- 固定資産勘定科目コード
LEFT OUTER JOIN     C_A120D L00026
  ON                L00026.CCN            = C_L210D.CCN
                AND L00026.DIV_NO         = :div_no26
                AND L00026.DIV_DTL_NO     = C_L210D.ASSETS_ACCOUNT_CODE
-- 仕入先コード
LEFT OUTER JOIN     VEN_LOC
  ON                VEN_LOC.VENDOR        = C_L302D.VENDOR
                AND VEN_LOC.VEN_LOC       = ' '
-- 仕入先コード
LEFT OUTER JOIN     VEN_LOC VEN_LOC2
  ON                VEN_LOC2.VENDOR       = C_L210D.MAIN_VENDOR_CODE
                AND VEN_LOC2.VEN_LOC      = ' '
WHERE               C_L302D.CCN = :ccn
                    #WHERE#
ORDER BY            C_L302D.ORDER_NUM
                  , C_L210D.ASSETS_NO
                  , C_L210D.REVISION