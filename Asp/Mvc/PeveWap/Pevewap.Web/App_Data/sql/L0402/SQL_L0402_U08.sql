UPDATE    C_L210D L210
SET       L210.STATUS                = :NEW_STATUS
        , L210.FILE_OUT_DATE         = SYSDATE
        , L210.LOCK_DATE             = TRUNC( SYSDATE )
        , L210.LOCK_TIME             = TO_CHAR( SYSDATE, 'HH24MISS' )
        , L210.UPDATE_DTM            = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
        , L210.UPDATE_PROGRAM        = :PROGRAM_ID
        , L210.UPDATE_ID             = :LOGIN_USER
WHERE     L210.CCN        = :CCN
      AND L210.ASSETS_NO  = :ASSETS_NO
      AND L210.REVISION   = :REVISION
      AND (
                L210.LOCK_DATE IS NULL
            OR  ( TO_CHAR( L210.LOCK_DATE, 'YYYY/MM/DD' ) || L210.LOCK_TIME ) <= :LOCK_DATETIME
          )
      AND (
                L210.STATUS >= :STATUS_FROM
            AND L210.STATUS <= :STATUS_TO
          )
      AND L210.EXPENSES_FLAG = :EXPENSES_FLAG