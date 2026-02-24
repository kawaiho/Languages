UPDATE    C_L210D L210
SET       L210.STATUS           = :NEW_STATUS
        , L210.APPLY_DATE       = null
        , L210.APPLY_USER       = ' '
        , L210.BUMON_APPR_DATE  = null
        , L210.BUMON_APPR_USER  = ' '
        , L210.KEIRI_APPR_DATE  = null
        , L210.KEIRI_APPR_USER  = ' '
        , L210.LOCK_DATE        = TRUNC( SYSDATE )
        , L210.LOCK_TIME        = TO_CHAR( SYSDATE, 'HH24MISS' )
        , L210.UPDATE_DTM       = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
        , L210.UPDATE_PROGRAM   = :PROGRAM_ID
        , L210.UPDATE_ID        = :LOGIN_USER
WHERE     L210.CCN              = :CCN
      AND L210.ASSETS_NO        = :ASSETS_NO
      AND L210.REVISION         = :REVISION
      AND (
                L210.LOCK_DATE IS NULL
            OR  ( TO_CHAR( L210.LOCK_DATE, 'YYYY/MM/DD' ) || L210.LOCK_TIME ) <= :LOCK_DATETIME
          )