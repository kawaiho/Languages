INSERT
INTO C_L210D
(
     CCN
  , ASSETS_NO
  , REVISION
  , ASSETS_NAME
  , ASSETS_SHORT_NAME
  , AMOUNT
  , BUMON_CODE
  , BUMON_NAME
  , OFFICE_CODE
  , MODEL_NUMBER
  , REMARKS
  , SUBSIDY_CODE
  , LARGE_CLASS_CODE
  , MIDDLE_CLASS_CODE
  , SMALL_CLASS_CODE
  , ASSETS_USE_DTL_CODE
  , ASSETS_ACCOUNT_CODE
  , MAIN_VENDOR_CODE
  , STATUS
  , APPROVAL_NO
  , APPROVAL_BNO
  , EXPENSES_FLAG
  , PLAN_BUMON_CODE
  , PLAN_BUMON_NAME
  , USER_ALPHA1
  , USER_ALPHA2
  , USER_ALPHA3
  , USER_NUM1
  , USER_NUM2
  , USER_NUM3
  , USER_DATE
  , USER_TIME
  , LOCK_DATE
  , LOCK_TIME
  , INSERT_DTM
  , INSERT_PROGRAM
  , INSERT_ID
  , UPDATE_DTM
  , UPDATE_PROGRAM
  , UPDATE_ID
)
(
  SELECT            L210.CCN
                  , L210.ASSETS_NO
                  , TO_CHAR( TO_NUMBER( C_L210_MR.M_REVISION ) + 1, 'FM00' )
                  , L210.ASSETS_NAME
                  , L210.ASSETS_SHORT_NAME
                  , 0
                  , L210.BUMON_CODE
                  , L210.BUMON_NAME
                  , L210.OFFICE_CODE
                  , L210.MODEL_NUMBER
                  , L210.REMARKS
                  , L210.SUBSIDY_CODE
                  , L210.LARGE_CLASS_CODE
                  , L210.MIDDLE_CLASS_CODE
                  , L210.SMALL_CLASS_CODE
                  , L210.ASSETS_USE_DTL_CODE
                  , L210.ASSETS_ACCOUNT_CODE
                  , L210.MAIN_VENDOR_CODE
                  , :NEW_STATUS
                  , :APPROVAL_NO
                  , :APPROVAL_BNO
                  , L210.EXPENSES_FLAG
                  , L210.PLAN_BUMON_CODE
                  , L210.PLAN_BUMON_NAME
                  , L210.USER_ALPHA1
                  , L210.USER_ALPHA2
                  , L210.USER_ALPHA3
                  , L210.USER_NUM1
                  , L210.USER_NUM2
                  , L210.USER_NUM3
                  , L210.USER_DATE
                  , L210.USER_TIME
                  , TRUNC( SYSDATE )
                  , TO_CHAR( SYSDATE, 'HH24MISS' )
                  , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
                  , :PROGRAM_ID
                  , :LOGIN_USER
                  , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
                  , :PROGRAM_ID
                  , :LOGIN_USER
  FROM              C_L210D L210
  LEFT OUTER JOIN (
                    SELECT    CCN
                            , ASSETS_NO
                            , MAX( REVISION ) AS M_REVISION
                    FROM      C_L210D
                    GROUP BY  CCN
                            , ASSETS_NO 
                  ) C_L210_MR
    ON              L210.CCN        = C_L210_MR.CCN
                AND L210.ASSETS_NO  = C_L210_MR.ASSETS_NO
  WHERE             L210.CCN        = :CCN
                AND L210.ASSETS_NO  = :ASSETS_NO
                AND L210.REVISION   = :REVISION
)