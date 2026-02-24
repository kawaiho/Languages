SELECT              ''                                                      AS CHECKED
                  , C_L210D.ASSETS_NO || C_L210D.REVISION                   AS ROWKEY
                  , ROWNUM
                  , C_L210D.STATUS                                          AS L201_STATUS
                  , L00034.DIV_DTL_NO_NAME                                  AS STATUS_NAME
                  , TO_CHAR( C_L210D.FILE_OUT_DATE, 'YYYY/MM/DD HH24:MI' )  AS L201_FILE_OUT_DATE
                  , L00031.DIV_DTL_NO_NAME                                  AS ASSETS_SRC_NAME
                  , C_L210D.ASSETS_NO                                       AS L210_ASSETS_NO
                  , C_L210D.REVISION                                        AS L210_REVISION
                  , C_L210D.ASSETS_NAME                                     AS L210_ASSETS_NAME
                  , C_L210D.AMOUNT                                          AS L210_AMOUNT
                  , CASE C_L210D.EXPENSES_FLAG
                      WHEN 'Y' THEN '○'
                      ELSE          '×'
                      END                                                   AS EXPENSES_FLAG
                  , C_L210D.APPROVAL_NO                                     AS L210_APPROVAL_NO
                  , C_L210D.APPROVAL_BNO                                    AS L210_APPROVAL_BNO
                  , C_L206D.SUBJECT_NAME                                    AS L206_SUBJECT_NAME
                  , C_L210D.MODEL_NUMBER                                    AS L210_MODEL_NUMBER
                  , C_L210D.PLAN_BUMON_CODE                                 AS L210_PLAN_BUMON_CODE
                  , C_L210D.PLAN_BUMON_NAME                                 AS L210_PLAN_BUMON_NAME
                  , C_L210D.BUMON_CODE                                      AS L210_BUMON_CODE
                  , C_L210D.BUMON_NAME                                      AS L210_BUMON_NAME
                  , C_L210D.OFFICE_CODE                                     AS L210_OFFICE_CODE
                  , L00023.DIV_DTL_NO_NAME                                  AS OFFICE_NAME
                  , C_L210D.SUBSIDY_CODE                                    AS L210_SUBSIDY_CODE
                  , L00024.DIV_DTL_NO_NAME                                  AS SUBSIDY_NAME
                  , TO_CHAR( C_L210D.REPAY_EXPECTED_DATE, 'YYYY/MM/DD' )    AS L210_REPAY_EXPECTED_DATE
                  , TO_CHAR( C_L210D.REPAY_DATE, 'YYYY/MM/DD' )             AS L210_REPAY_DATE
                  , C_L210D.LARGE_CLASS_CODE                                AS L210_LARGE_CLASS_CODE
                  , L00027.DIV_DTL_NO_NAME                                  AS LARGE_CLASS_NAME
                  , C_L210D.MIDDLE_CLASS_CODE                               AS L210_MIDDLE_CLASS_CODE
                  , L00028.DIV_DTL_NO_NAME                                  AS MIDDLE_CLASS_NAME
                  , C_L210D.SMALL_CLASS_CODE                                AS L210_SMALL_CLASS_CODE
                  , L00029.DIV_DTL_NO_NAME                                  AS SMALL_CLASS_NAME
                  , C_L210D.ASSETS_USE_DTL_CODE                             AS L210_ASSETS_USE_DTL_CODE
                  , L00025.DIV_DTL_NO_NAME                                  AS ASSETS_USE_DTL_NAME
                  , C_L210D.ASSETS_ACCOUNT_CODE                             AS L210_ASSETS_ACCOUNT_CODE
                  , L00026.DIV_DTL_NO_NAME                                  AS ASSETS_ACCOUNT_NAME
                  , C_L210D.MAIN_VENDOR_CODE                                AS L210_MAIN_VENDOR_CODE
                  , VEN_LOC.NAME                                            AS VENDOR_NAME
                  , TO_CHAR( C_L210D.BUMON_APPR_DATE, 'YYYY/MM/DD' )        AS L210_BUMON_APPR_DATE
                  , BUMON_MEMBER.MBR_NAME                                   AS BUMON_APPR_USER_NAME
                  , KEIRI_MEMBER.MBR_NAME                                   AS KEIRI_APPR_USER_NAME
                  , C_L210D.REMARKS                                         AS L210_REMARKS
                  , C_L210D.ASSETS_NO || C_L210D.REVISION                   AS ASSETS_NO_LINK1
                  , C_L210D.ASSETS_NO || C_L210D.REVISION                   AS ASSETS_NO_LINK2
                  , C_L210D_MR.M_REVISION                                   AS M_REVISION
FROM              C_L210D
-- 固定資産ステータス
LEFT OUTER JOIN   C_A120D L00034
  ON              L00034.CCN            = C_L210D.CCN
              AND L00034.DIV_NO         = 'L00034'
              AND L00034.DIV_DTL_NO     = C_L210D.STATUS
-- 稟議決済番号
LEFT OUTER JOIN   C_L206D
  ON              C_L206D.CCN           = C_L210D.CCN
              AND C_L206D.APPROVAL_NO   = C_L210D.APPROVAL_NO
              AND C_L206D.APPROVAL_BNO  = C_L210D.APPROVAL_BNO
-- 事務所
LEFT OUTER JOIN   C_A120D L00023
  ON              L00023.CCN            = C_L210D.CCN
              AND L00023.DIV_NO         = 'L00023'
              AND L00023.DIV_DTL_NO     = C_L210D.OFFICE_CODE
-- 補助金区分コード
LEFT OUTER JOIN   C_A120D L00024
  ON              L00024.CCN            = C_L210D.CCN
              AND L00024.DIV_NO         = 'L00024'
              AND L00024.DIV_DTL_NO     = C_L210D.SUBSIDY_CODE
-- 用途種類大分類コード
LEFT OUTER JOIN   C_A120D L00027
  ON              L00027.CCN            = C_L210D.CCN
              AND L00027.DIV_NO         = 'L00027'
              AND L00027.DIV_DTL_NO     = C_L210D.LARGE_CLASS_CODE
-- 用途種類中分類コード
LEFT OUTER JOIN   C_A120D L00028
  ON              L00028.CCN            = C_L210D.CCN
              AND L00028.DIV_NO         = 'L00028'
              AND L00028.DIV_DTL_NO     = C_L210D.MIDDLE_CLASS_CODE
-- 用途種類小分類コード
LEFT OUTER JOIN   C_A120D L00029
  ON              L00029.CCN            = C_L210D.CCN
              AND L00029.DIV_NO         = 'L00029'
              AND L00029.DIV_DTL_NO     = C_L210D.SMALL_CLASS_CODE
-- 用途内訳コード
LEFT OUTER JOIN   C_A120D L00025
  ON              L00025.CCN            = C_L210D.CCN
              AND L00025.DIV_NO         = 'L00025'
              AND L00025.DIV_DTL_NO     = C_L210D.ASSETS_USE_DTL_CODE
-- 固定資産勘定科目コード
LEFT OUTER JOIN   C_A120D L00026
  ON              L00026.CCN            = C_L210D.CCN
              AND L00026.DIV_NO         = 'L00026'
              AND L00026.DIV_DTL_NO     = C_L210D.ASSETS_ACCOUNT_CODE
-- 代表取引先コード
LEFT OUTER JOIN   VEN_LOC
  ON              VEN_LOC.VENDOR        = C_L210D.MAIN_VENDOR_CODE
              AND VEN_LOC.VEN_LOC       = ' '
-- 固定資産番号別最新版数
LEFT OUTER JOIN (
                  SELECT    CCN
                          , ASSETS_NO
                          , MAX( REVISION ) AS M_REVISION
                  FROM      C_L210D
                  GROUP BY  CCN
                          , ASSETS_NO 
                ) C_L210D_MR
  ON              C_L210D.CCN       = C_L210D_MR.CCN
              AND C_L210D.ASSETS_NO = C_L210D_MR.ASSETS_NO
-- 個人マスタ( 部門承認者 )
LEFT OUTER JOIN   V_US_MEMBER_M_A BUMON_MEMBER
  ON              C_L210D.BUMON_APPR_USER = BUMON_MEMBER.MBR_UID
-- 個人マスタ( 経理承認者 )
LEFT OUTER JOIN   V_US_MEMBER_M_A KEIRI_MEMBER
  ON              C_L210D.KEIRI_APPR_USER = KEIRI_MEMBER.MBR_UID
-- 固定資産作成元
LEFT OUTER JOIN   C_A120D L00031
  ON              L00031.CCN        = C_L210D.CCN
              AND L00031.DIV_NO     = 'L00031'
              AND L00031.DIV_DTL_NO = ( CASE WHEN C_L210D.INSERT_ID = 'BAT' THEN '2' ELSE '1' END )