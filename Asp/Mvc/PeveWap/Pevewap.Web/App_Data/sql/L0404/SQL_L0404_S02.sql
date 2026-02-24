SELECT          NULL                                    AS CONTRACT_BUDGET
              , NULL                                    AS CONTRACT_BUDGET_NAME
              , NULL                                    AS APPROVAL_NO
              , NULL                                    AS APPROVAL_BNO
              , NULL                                    AS ORDER_NUM
              , NULL                                    AS ITEM
              , NULL                                    AS ITEM_DESCRIPTION
              , NULL                                    AS QTY_ORD
              , NULL                                    AS ORD_AMT
              , NULL                                    AS CHECKED_AMT
              , NULL                                    AS DIVIDED_AMT_SUM
              , NULL                                    AS UN_DIVIDED_AMT
              , NULL                                    AS CHECKED_DATE
              , NULL                                    AS VENDOR
              , NULL                                    AS VENDOR_NAME
              , NULL                                    AS ASSETS_NO_LIST
              , C_L210D.ASSETS_NO
              , C_L210D.REVISION
              , C_L210D.ASSETS_NAME
              , C_L210D.STATUS
              , L00034.DIV_DTL_NO_NAME                  AS STATUS_NAME
              , CASE C_L210D.EXPENSES_FLAG
                  WHEN 'Y' THEN '○'
                  ELSE          '×'
                  END                                   AS EXPENSES_FLAG
              , C_L210D.MODEL_NUMBER
              , C_L210D.LARGE_CLASS_CODE
              , L00027.DIV_DTL_NO_NAME                  AS LARGE_CLASS_NAME
              , C_L210D.MIDDLE_CLASS_CODE
              , L00028.DIV_DTL_NO_NAME                  AS MIDDLE_CLASS_NAME
              , C_L210D.SMALL_CLASS_CODE
              , L00029.DIV_DTL_NO_NAME                  AS SMALL_CLASS_NAME
              , C_L210D.ASSETS_USE_DTL_CODE
              , L00025.DIV_DTL_NO_NAME                  AS ASSETS_USE_DTL_NAME
              , C_L210D.ASSETS_ACCOUNT_CODE
              , L00026.DIV_DTL_NO_NAME                  AS ASSETS_ACCOUNT_NAME
              , C_L210D.MAIN_VENDOR_CODE
              , VEN_LOC2.NAME                           AS MAIN_VENDOR_NAME
              , NULL                                    AS DIVIDED_AMT
              , NULL                                    AS REMARKS
              , C_L210D.ASSETS_NO || C_L210D.REVISION   AS ASSETS_NO_LINK
FROM            C_L210D
-- ステータス
LEFT OUTER JOIN C_A120D L00034
  ON            L00034.CCN        = C_L210D.CCN
            AND L00034.DIV_NO     = :div_no1
            AND L00034.DIV_DTL_NO = C_L210D.STATUS
-- 用途種類大分類コード
LEFT OUTER JOIN C_A120D L00027
  ON            L00027.CCN        = C_L210D.CCN
            AND L00027.DIV_NO     = :div_no27
            AND L00027.DIV_DTL_NO = C_L210D.LARGE_CLASS_CODE
-- 用途種類中分類コード
LEFT OUTER JOIN C_A120D L00028
  ON            L00028.CCN        = C_L210D.CCN
            AND L00028.DIV_NO     = :div_no28
            AND L00028.DIV_DTL_NO = C_L210D.MIDDLE_CLASS_CODE
-- 用途種類小分類コード
LEFT OUTER JOIN C_A120D L00029
  ON            L00029.CCN        = C_L210D.CCN
            AND L00029.DIV_NO     = :div_no29
            AND L00029.DIV_DTL_NO = C_L210D.SMALL_CLASS_CODE
-- 用途内訳コード
LEFT OUTER JOIN C_A120D L00025
  ON            L00025.CCN        = C_L210D.CCN
            AND L00025.DIV_NO     = :div_no25
            AND L00025.DIV_DTL_NO = C_L210D.ASSETS_USE_DTL_CODE
-- 固定資産勘定科目コード
LEFT OUTER JOIN C_A120D L00026
ON              L00026.CCN        = C_L210D.CCN
            AND L00026.DIV_NO     = :div_no26
            AND L00026.DIV_DTL_NO = C_L210D.ASSETS_ACCOUNT_CODE
-- 仕入先コード
LEFT OUTER JOIN VEN_LOC VEN_LOC2
ON              VEN_LOC2.VENDOR   = C_L210D.MAIN_VENDOR_CODE
            AND VEN_LOC2.VEN_LOC  = ' '
WHERE           C_L210D.CCN       = :ccn
            AND C_L210D.AMOUNT    = 0
            AND C_L210D.STATUS    = :status
            #WHERE#
ORDER BY    C_L210D.ASSETS_NO
          , C_L210D.REVISION
