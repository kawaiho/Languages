SELECT            ''                                                  AS CHECKED
                , C_L210D.ASSETS_NO || C_L210D.REVISION               AS ROWKEY
                , ROWNUM
                , 'E0'                                                AS L201_CCN
                , V_US_MEMBER_M_A.MBR_CODE                            AS L201_KEIRI_APPR_USER
                , CASE C_L210D.REVISION
                    WHEN '00' THEN  '1'
                    ELSE            '2'
                    END                                               AS REVISION_TYPE
                , CASE
                    WHEN C_L210D.FILE_OUT_DATE IS NOT NULL THEN 1
                    ELSE 0
                    END                                               AS IS_FILE_OUT
                , C_L210D.STATUS                                      AS L201_STATUS
                , C_L210D.ASSETS_NO                                   AS L201_ASSETS_NO
                , C_L210D.REVISION                                    AS L201_REVISION
                , C_L210D.BUMON_CODE                                  AS L201_BUMON_CODE
                , TO_CHAR( C_L210D.REPAY_DATE, 'YYYYMM' ) || '15'     AS REPAY_DATE_GET
                , C_L210D.SMALL_CLASS_CODE                            AS CLASS_CODE
                , C_L210D.ASSETS_USE_DTL_CODE                         AS L201_ASSETS_USE_DTL_CODE
                , C_L210D.AMOUNT                                      AS L201_AMOUNT_NEW
                , C_L210D.AMOUNT                                      AS L201_AMOUNT_ZK
                , C_L210D.AMOUNT                                      AS L201_AMOUNT_SS
                , C_L210D.AMOUNT                                      AS L201_AMOUNT_KK
                , C_L210D.AMOUNT                                      AS L201_AMOUNT_S
                , C_L210D.ASSETS_SHORT_NAME                           AS L201_ASSETS_SHORT_NAME
                , C_L210D.ASSETS_NAME                                 AS L201_ASSETS_NAME
                , C_L210D.APPROVAL_NO || C_L210D.APPROVAL_BNO         AS KEY_CODE
                , C_L210D.OFFICE_CODE                                 AS L201_OFFICE_CODE
                , C_L210D.SUBSIDY_CODE                                AS L201_SUBSIDY_CODE
                , NVL( C_W103D.AP_VENDOR, C_L210D.MAIN_VENDOR_CODE )  AS L201_MAIN_VENDOR_CODE
                , C_L210D.ASSETS_ACCOUNT_CODE                         AS L201_ASSETS_ACCOUNT_CODE
                , C_L210D.MODEL_NUMBER                                AS L201_MODEL_NUMBER
                , L00030.FREE_ALPHA8                                  AS ACCOUNT_CODE_6DIGITS
                , NULL                                                AS C001
                , NULL                                                AS C002
                , NULL                                                AS C003
                , NULL                                                AS C004
                , NULL                                                AS C005
                , NULL                                                AS C006
                , NULL                                                AS C007
                , NULL                                                AS C008
                , NULL                                                AS C009
                , NULL                                                AS C010
                , NULL                                                AS C011
                , NULL                                                AS C012
                , NULL                                                AS C013
                , NULL                                                AS C014
                , NULL                                                AS C015
                , NULL                                                AS C016
                , NULL                                                AS C017
                , NULL                                                AS C018
                , NULL                                                AS C019
                , NULL                                                AS C020
                , NULL                                                AS C021
                , NULL                                                AS C022
                , NULL                                                AS C023
                , NULL                                                AS C024
                , NULL                                                AS C025
                , NULL                                                AS C026
                , NULL                                                AS C027
                , NULL                                                AS C028
                , NULL                                                AS C029
                , NULL                                                AS C030
                , NULL                                                AS C031
                , NULL                                                AS C032
                , NULL                                                AS C033
                , NULL                                                AS C034
                , NULL                                                AS C035
                , NULL                                                AS C036
                , NULL                                                AS C037
                , NULL                                                AS C038
                , NULL                                                AS C039
                , NULL                                                AS C040
                , NULL                                                AS C041
                , NULL                                                AS C042
                , NULL                                                AS C043
                , '1'                                                 AS C044
                , NULL                                                AS C046
                , NULL                                                AS C047
                , NULL                                                AS C048
                , NULL                                                AS C049
                , NULL                                                AS C050
                , NULL                                                AS C051
                , NULL                                                AS C052
                , NULL                                                AS C053
                , NULL                                                AS C054
                , NULL                                                AS C055
                , NULL                                                AS C056
                , NULL                                                AS C057
                , NULL                                                AS C058
                , NULL                                                AS C059
                , NULL                                                AS C060
                , NULL                                                AS C061
                , NULL                                                AS C062
                , NULL                                                AS C063
                , NULL                                                AS C064
FROM              C_L210D
LEFT OUTER JOIN (
                  SELECT        C_L210D.CCN
                              , C_L210D.ASSETS_NO
                              , C_L210D.REVISION
                              , MAX( C_A120D.FREE_ALPHA8 ) AS FREE_ALPHA8
                  FROM          C_L210D
                  INNER JOIN    C_A120D
                    ON          C_L210D.CCN                               =   C_A120D.CCN
                            AND :div_no                                   =   C_A120D.DIV_NO
                            AND C_L210D.ASSETS_ACCOUNT_CODE               =   C_A120D.FREE_ALPHA7
                            AND TO_CHAR( C_L210D.REPAY_DATE, 'YYYYMMDD' ) >=  C_A120D.FREE_ALPHA1
                            AND TO_CHAR( C_L210D.REPAY_DATE, 'YYYYMMDD' ) <=  C_A120D.FREE_ALPHA2
                  GROUP BY      C_L210D.CCN
                              , C_L210D.ASSETS_NO
                              , C_L210D.REVISION
                              , C_L210D.ASSETS_ACCOUNT_CODE
                ) L00030
  ON              C_L210D.CCN                 = L00030.CCN
              AND C_L210D.ASSETS_NO           = L00030.ASSETS_NO
              AND C_L210D.REVISION            = L00030.REVISION
LEFT OUTER JOIN (
                  SELECT    MBR_UID
                          , MAX( MBR_CODE ) AS MBR_CODE
                  FROM      V_US_MEMBER_M_A
                  GROUP BY  MBR_UID
                ) V_US_MEMBER_M_A
  ON              C_L210D.KEIRI_APPR_USER = V_US_MEMBER_M_A.MBR_UID
LEFT JOIN         C_W103D
  ON              C_W103D.VENDOR            =   C_L210D.MAIN_VENDOR_CODE
              AND C_W103D.EFFECT_FROM_DATE  <=  TO_CHAR( C_L210D.REPAY_DATE,'YYYYMMDD' )
              AND C_W103D.EFFECT_TO_DATE    >=  TO_CHAR( C_L210D.REPAY_DATE,'YYYYMMDD' )